/// oScrapChiefSpitProjectile — Draw

// ====================================================
// SAVE DRAW SETTINGS
// ====================================================

var _old_colour = draw_get_colour();
var _old_alpha = draw_get_alpha();


// ====================================================
// AIR TRAIL
// ====================================================

if (
    air_trail_enabled &&
    initialized &&
    instance_exists(platform) &&
    array_length(air_trail_points) >= 3
)
{
    var _air_count =
        array_length(air_trail_points);

    var _platform_x = platform.x;


    // --------------------------------------------
    // Three staggered air lanes
    // --------------------------------------------

    for (var lane = 0; lane < 3; lane++)
    {
        var _lane_offset =
            (lane - 1) *
            air_trail_lane_spacing;

        var _lane_start = lane;

        var _lane_stride =
            (lane == 1) ? 3 : 4;


        for (
            var i = _lane_start;
            i < _air_count - 2;
            i += _lane_stride
        )
        {
            var p = air_trail_points[i];
            var q = air_trail_points[i + 2];


            // ------------------------------------
            // Historical movement direction
            // ------------------------------------

            var _dx =
                p.local_x - q.local_x;

            var _dy =
                p.world_y - q.world_y;

            var _distance = point_distance(
                0,
                0,
                _dx,
                _dy
            );

            if (
                _distance < 0.8 ||
                _distance > 75
            )
            {
                continue;
            }


            // ------------------------------------
            // Direction and perpendicular vectors
            // ------------------------------------

            var _ux = _dx / _distance;
            var _uy = _dy / _distance;

            var _nx = -_uy;
            var _ny = _ux;


            // ------------------------------------
            // Speed-dependent intensity
            // ------------------------------------

            var _speed_t = clamp(
                (
                    p.speed -
                    air_trail_speed_min
                ) /
                max(
                    0.01,
                    air_trail_speed_full -
                    air_trail_speed_min
                ),
                0,
                1
            );


            // ------------------------------------
            // Reduce intensity near the apex
            // ------------------------------------

            var _vertical_t = clamp(
                abs(p.vsp) / 3.5,
                0,
                1
            );

            var _apex_t = lerp(
                air_trail_apex_factor,
                1,
                _vertical_t
            );

            var _motion_t =
                _speed_t * _apex_t;

            if (_motion_t < 0.055)
            {
                continue;
            }


            // ------------------------------------
            // Historical fade
            // ------------------------------------

            var _age_t = 1 -
                i / max(1, _air_count - 1);

            var _lane_weight =
                (lane == 1)
                ? 1
                : ((lane == 0) ? 0.70 : 0.52);

            var _alpha =
                air_trail_alpha *
                _age_t *
                _motion_t *
                _lane_weight *
                p.strength;

            if (_alpha < 0.025)
            {
                continue;
            }


            // ------------------------------------
            // Streak length and variation
            // ------------------------------------

            var _variation =
                0.84 +
                0.16 * ((i + lane * 2) mod 3);

            var _lane_length =
                (lane == 1)
                ? 18
                : ((lane == 0) ? 13 : 10);

            var _length =
                _lane_length *
                air_trail_length *
                (0.38 + 0.62 * _speed_t) *
                _variation;


            // ------------------------------------
            // Reconstruct world position
            // ------------------------------------

            var _px =
                _platform_x + p.local_x;

            var _py =
                p.world_y;


            // ------------------------------------
            // Position streak behind projectile
            // ------------------------------------

            var _ax =
                _px -
                _ux * (5 + lane * 2) +
                _nx * _lane_offset;

            var _ay =
                _py -
                _uy * (5 + lane * 2) +
                _ny * _lane_offset;


            // ------------------------------------
            // Slightly curved, segmented streak
            // ------------------------------------

            var _x0 = round(_ax);
            var _y0 = round(_ay);

            var _x1 = round(
                _ax -
                _ux * _length * 0.44 +
                _nx * 0.8
            );

            var _y1 = round(
                _ay -
                _uy * _length * 0.44 +
                _ny * 0.8
            );

            var _x2 = round(
                _ax -
                _ux * _length * 0.78 +
                _nx * 1.6
            );

            var _y2 = round(
                _ay -
                _uy * _length * 0.78 +
                _ny * 1.6
            );

            var _x3 = round(
                _ax -
                _ux * _length +
                _nx * 2.1
            );

            var _y3 = round(
                _ay -
                _uy * _length +
                _ny * 2.1
            );


            // ------------------------------------
            // Bright leading segment
            // ------------------------------------

            draw_set_colour(
                air_trail_colour
            );

            draw_set_alpha(_alpha);

            draw_line(
                _x0,
                _y0,
                _x1,
                _y1
            );


            // ------------------------------------
            // Fading middle segment
            // ------------------------------------

            draw_set_alpha(
                _alpha * 0.85
            );

            draw_line(
                _x1,
                _y1,
                _x2,
                _y2
            );


            // ------------------------------------
            // Intermittent tapered tail
            // ------------------------------------

            if (((i + lane) mod 3) != 0)
            {
                draw_set_alpha(
                    _alpha * 0.55
                );

                draw_line(
                    _x2,
                    _y2,
                    _x3,
                    _y3
                );
            }
        }
    }
}


// ====================================================
// DRAW PROJECTILE
//
// Apply the spawn pop visually without modifying
// the object's actual image scale or collision mask.
// ====================================================

draw_set_colour(c_white);
draw_set_alpha(1);

draw_sprite_ext(
    sprite_index,
    image_index,
    x,
    y,
    image_xscale * pop_scale,
    image_yscale * pop_scale,
    image_angle,
    image_blend,
    image_alpha
);


// ====================================================
// RESTORE DRAW SETTINGS
// ====================================================

draw_set_colour(_old_colour);
draw_set_alpha(_old_alpha);