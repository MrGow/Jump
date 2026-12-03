/// oMetalScrapeSpark — Step

// ====================================================
// FREEZE
// ====================================================

if (scr_game_frozen())
{
    exit;
}


// ====================================================
// INITIAL VELOCITY
// ====================================================

// The player assigns the horizontal velocity after
// the Create event. Boost it once on the first Step.

if (spark_first_step)
{
    spark_first_step = false;

    spark_vx *= random_range(1.25, 1.65);
}


// ====================================================
// CONTACT FLASH
// ====================================================

if (spark_contact_timer > 0)
{
    spark_contact_timer--;

    if (instance_exists(spark_contact_player))
    {
        spark_contact_x =
            spark_contact_player.x +
            spark_contact_offset_x;

        spark_contact_y =
            spark_contact_player.y +
            spark_contact_offset_y;
    }
    else
    {
        spark_contact_timer = 0;
    }
}


// ====================================================
// MOVEMENT
// ====================================================

var _previous_x = x;
var _previous_y = y;

x += spark_vx;
y += spark_vy;


// ====================================================
// HEAVY SPARK — PLAYER RICOCHET
//
// Purely visual.
// Does not modify the player in any way.
// ====================================================

if (
    heavy_scrape &&
    spark_player_collision &&
    !spark_has_bounced &&
    !spark_secondary
)
{
    var _player = instance_find(oPlayer, 0);

    if (instance_exists(_player))
    {
        if (_player.visible)
        {
            // ----------------------------------------
            // Player collision bounds
            // ----------------------------------------

            var _left = _player.bbox_left;
            var _right = _player.bbox_right;

            var _top = _player.bbox_top;
            var _bottom = _player.bbox_bottom;


            // ----------------------------------------
            // Sample the spark's movement path
            // ----------------------------------------

            var _travel = point_distance(
                _previous_x,
                _previous_y,
                x,
                y
            );

            var _samples = max(
                1,
                ceil(_travel)
            );

            var _hit = false;

            var _hit_x = x;
            var _hit_y = y;

            for (var i = 0; i <= _samples; i++)
            {
                var _fraction = i / _samples;

                var _sample_x = lerp(
                    _previous_x,
                    x,
                    _fraction
                );

                var _sample_y = lerp(
                    _previous_y,
                    y,
                    _fraction
                );

                if (
                    _sample_x >= _left &&
                    _sample_x <= _right &&
                    _sample_y >= _top &&
                    _sample_y <= _bottom
                )
                {
                    _hit = true;

                    _hit_x = _sample_x;
                    _hit_y = _sample_y;

                    break;
                }
            }


            // ========================================
            // SPARK CONTACT
            // ========================================

            if (_hit)
			{
				spark_has_bounced = true;

    // Render ricocheting sparks in front of JumpBot.
    depth = _player.depth - 10;


                // ------------------------------------
                // Determine nearest collision surface
                // ------------------------------------

                var _dist_left =
                    abs(_hit_x - _left);

                var _dist_right =
                    abs(_hit_x - _right);

                var _dist_top =
                    abs(_hit_y - _top);

                var _dist_bottom =
                    abs(_hit_y - _bottom);

                var _nearest = min(
                    _dist_left,
                    _dist_right,
                    _dist_top,
                    _dist_bottom
                );

                var _normal_x = 0;
                var _normal_y = 0;


                // ------------------------------------
                // Left side
                // ------------------------------------

                if (_nearest == _dist_left)
                {
                    _normal_x = -1;

                    _hit_x = _left;

                    x = _left - 2;
                    y = _hit_y;
                }


                // ------------------------------------
                // Right side
                // ------------------------------------

                else if (_nearest == _dist_right)
                {
                    _normal_x = 1;

                    _hit_x = _right;

                    x = _right + 2;
                    y = _hit_y;
                }


                // ------------------------------------
                // Top of head
                // ------------------------------------

                else if (_nearest == _dist_top)
                {
                    _normal_y = -1;

                    _hit_y = _top;

                    x = _hit_x;
                    y = _top - 2;
                }


                // ------------------------------------
                // Underside
                // ------------------------------------

                else
                {
                    _normal_y = 1;

                    _hit_y = _bottom;

                    x = _hit_x;
                    y = _bottom + 2;
                }


                // ------------------------------------
                // Reflect velocity
                // ------------------------------------

                var _dot =
                    spark_vx * _normal_x +
                    spark_vy * _normal_y;

                if (_dot < 0)
                {
                    spark_vx -=
                        2 * _dot * _normal_x;

                    spark_vy -=
                        2 * _dot * _normal_y;
                }


                // ------------------------------------
                // Reduce speed and vary direction
                // ------------------------------------

                var _bounce_speed = max(
                    spark_bounce_min_speed,

                    point_distance(
                        0,
                        0,
                        spark_vx,
                        spark_vy
                    ) * spark_bounce_strength
                );

                var _bounce_direction =
                    point_direction(
                        0,
                        0,
                        spark_vx,
                        spark_vy
                    );

                _bounce_direction += random_range(
                    -spark_bounce_variation,
                    spark_bounce_variation
                );

                spark_vx = lengthdir_x(
                    _bounce_speed,
                    _bounce_direction
                );

                spark_vy = lengthdir_y(
                    _bounce_speed,
                    _bounce_direction
                );


                // ------------------------------------
                // Ensure the spark travels away
                // from the player's surface
                // ------------------------------------

                var _outward =
                    spark_vx * _normal_x +
                    spark_vy * _normal_y;

                if (_outward < 0.35)
                {
                    var _correction =
                        0.35 - _outward;

                    spark_vx +=
                        _normal_x * _correction;

                    spark_vy +=
                        _normal_y * _correction;
                }


                // ------------------------------------
                // Extend remaining lifetime slightly
                // so the ricochet remains visible
                // ------------------------------------

                spark_life = max(
                    spark_life,
                    spark_bounce_life
                );

                spark_life_max = max(
                    spark_life_max,
                    spark_life
                );


                // ====================================
                // CONTACT FLASH
                // ====================================

                spark_contact_timer =
                    spark_contact_flash_frames;

                spark_contact_x = _hit_x;
                spark_contact_y = _hit_y;

                spark_contact_player = _player;

                spark_contact_offset_x =
                    _hit_x - _player.x;

                spark_contact_offset_y =
                    _hit_y - _player.y;


                // ====================================
                // SECONDARY MINIATURE SPARKS
                // ====================================

                if (random(1) < spark_secondary_chance)
                {
                    var _count = irandom_range(
                        spark_secondary_min,
                        spark_secondary_max
                    );

                    var _normal_direction =
                        point_direction(
                            0,
                            0,
                            _normal_x,
                            _normal_y
                        );

                    for (var j = 0; j < _count; j++)
                    {
                        var _child_direction =
                            _normal_direction +
                            random_range(-65, 65);

                        var _child_speed =
                            random_range(0.7, 2.2);

                        var _child =
                            instance_create_depth(
                                _hit_x + _normal_x * 2,
                                _hit_y + _normal_y * 2,
                                depth,
                                oMetalScrapeSpark
                            );

                        _child.heavy_scrape = true;

                        _child.spark_secondary = true;

                        _child.spark_has_bounced = true;

                        _child.spark_player_collision =
                            false;

                        _child.spark_first_step = false;

                        _child.spark_vx = lengthdir_x(
                            _child_speed,
                            _child_direction
                        );

                        _child.spark_vy = lengthdir_y(
                            _child_speed,
                            _child_direction
                        );

                        _child.spark_gravity = 0.10;

                        _child.spark_size =
                            irandom_range(1, 2);

                        _child.spark_life =
                            irandom_range(5, 10);

                        _child.spark_life_max =
                            _child.spark_life;

                        _child.spark_colour =
                            choose(
                                c_white,

                                make_colour_rgb(
                                    195, 225, 255
                                ),

                                make_colour_rgb(
                                    150, 195, 255
                                )
                            );
                    }
                }
            }
        }
    }
}


// ====================================================
// IMPACT SPARK — ELEVATOR FLOOR BOUNCES
// ====================================================

if (impact_spark && instance_exists(spark_impact_platform))
{
    var _floor = spark_impact_platform;
    var _floor_y = _floor.surface_y - 1;
    var _floor_l = _floor.bbox_left + _floor.surface_inset_left;
    var _floor_r = _floor.bbox_right - _floor.surface_inset_right;

    if (spark_vy > 0 && _previous_y <= _floor_y && y >= _floor_y)
    {
        var _cross = clamp((_floor_y - _previous_y) / max(0.001, y - _previous_y), 0, 1);
        var _cross_x = lerp(_previous_x, x, _cross);

        if (_cross_x >= _floor_l && _cross_x <= _floor_r)
        {
            if (spark_floor_bounces <= 0 || spark_vy < 0.8)
            {
                instance_destroy();
                exit;
            }

            x = _cross_x;
            y = _floor_y - 1;
            spark_vy = -spark_vy * 0.42;
            spark_vx = _floor.dx + (spark_vx - _floor.dx) * 0.75;
            spark_floor_bounces--;
        }
    }
}


// ====================================================
// DECELERATION AND GRAVITY
// ====================================================

// Gentle horizontal deceleration.
if (impact_spark && instance_exists(spark_impact_platform))
{
    var _floor_dx = spark_impact_platform.dx;
    spark_vx = _floor_dx + (spark_vx - _floor_dx) * 0.985;
}
else
{
    spark_vx *= 0.94;
}

// Very slight gravity.
spark_vy += spark_gravity;


// ====================================================
// LIFETIME
// ====================================================

spark_life--;

if (spark_life <= 0)
{
    instance_destroy();
}