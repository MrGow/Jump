/// oFallingScrap — Draw

// ====================================================
// SAVE DRAW SETTINGS
// ====================================================

var _old_colour = draw_get_colour();
var _old_alpha = draw_get_alpha();


// ====================================================
// TURBULENT AIR TRAIL — CONFIGURATION
// ====================================================

var _wake_length = 40;
var _wake_width = 0.80;

var _wake_turbulence = 2.5;
var _wake_spread = 3;

var _wake_flow_speed = 0.075;
var _wake_alpha = 1.0;

var _wake_lanes = 3;

var _centre_streaks = 3;
var _outer_streaks = 2;

var _outer_alpha = 0.65;

var _streak_length_min = 7;
var _streak_length_max = 14;


// ====================================================
// TURBULENT AIR TRAIL
// ====================================================

if (
    air_trail_enabled &&
    enabled &&
    array_length(air_trail_points) >= 3
)
{
    var _p = air_trail_points[0];

    var _speed = point_distance(
        0, 0,
        hsp, fall_speed
    );

    if (_speed > air_trail_speed_min)
    {
        // --------------------------------------------
        // Movement direction
        // --------------------------------------------

        var _ux = hsp / _speed;
        var _uy = fall_speed / _speed;

        var _nx = -_uy;
        var _ny = _ux;

        var _speed_t = clamp(
            (_speed - air_trail_speed_min) /
            max(
                0.01,
                air_trail_speed_full -
                air_trail_speed_min
            ),
            0,
            1
        );


        // --------------------------------------------
        // Sprite dimensions
        // --------------------------------------------

        var _radius = max(
            sprite_get_width(sprite_index) *
            abs(image_xscale),

            sprite_get_height(sprite_index) *
            abs(image_yscale)
        ) * 0.5;

        var _width =
            _radius * _wake_width;

        var _length =
            _wake_length *
            air_trail_length *
            lerp(0.5, 1, _speed_t);


        // --------------------------------------------
        // Animation phase
        // --------------------------------------------

        var _phase =
            (room_speed * 4 - life_timer) *
            _wake_flow_speed;

        var _build = clamp(
            array_length(air_trail_points) / 6,
            0,
            1
        );


        // --------------------------------------------
        // Independent air lanes
        // --------------------------------------------

        for (
            var lane = 0;
            lane < _wake_lanes;
            lane++
        )
        {
            var _lane_t =
                lane / max(1, _wake_lanes - 1);

            var _lane_side =
                _lane_t * 2 - 1;

            var _lane_offset =
                _lane_side * _width;

            var _is_centre =
                (lane == 1);


            // ----------------------------------------
            // Fewer streaks on the outside lanes
            // ----------------------------------------

            var _lane_streaks =
                _is_centre
                ? _centre_streaks
                : _outer_streaks;


            // ----------------------------------------
            // Individual streaks
            // ----------------------------------------

            for (
                var i = 0;
                i < _lane_streaks;
                i++
            )
            {
                var _seed =
                    lane * 1.73 +
                    i * 2.39;

                var _variation =
                    0.5 + 0.5 * sin(_seed * 3.7);


                // ------------------------------------
                // Varied flow speeds
                // ------------------------------------

                var _flow =
                    _phase *
                    (0.85 + _variation * 0.30) +
                    i / _lane_streaks +
                    lane * 0.137;

                _flow -= floor(_flow);


                // ------------------------------------
                // Fade in and out
                // ------------------------------------

                var _fade =
                    power(1 - _flow, 0.65);

                var _appear = clamp(
                    _flow / 0.07,
                    0,
                    1
                );

                var _alpha =
                    _wake_alpha *
                    air_trail_alpha *
                    _speed_t *
                    _fade *
                    _appear *
                    _build;

                _alpha *=
                    lerp(0.75, 1, _variation);


                // ------------------------------------
                // Subtler outer streaks
                // ------------------------------------

                if (!_is_centre)
                {
                    _alpha *= _outer_alpha;
                }

                if (_alpha < 0.025)
                {
                    continue;
                }


                // ------------------------------------
                // Irregular streak length
                // ------------------------------------

                var _len = lerp(
                    _streak_length_min,
                    _streak_length_max,
                    _variation
                );

                _len *=
                    lerp(1, 0.65, _flow);


                // ------------------------------------
                // Turbulence
                // ------------------------------------

                var _wobble =
                    sin(
                        _flow * pi * 2 +
                        _seed
                    ) *
                    _wake_turbulence;

                var _spread =
                    _lane_side *
                    _wake_spread *
                    _flow;

                var _offset =
                    _lane_offset +
                    _wobble +
                    _spread;


                // ------------------------------------
                // Position behind scrap
                // ------------------------------------

                var _distance =
                    3 + _flow * _length;

                var _ax =
                    _p.world_x -
                    _ux * _distance +
                    _nx * _offset;

                var _ay =
                    _p.world_y -
                    _uy * _distance +
                    _ny * _offset;


                // ------------------------------------
                // Individual streak curvature
                // ------------------------------------

                var _bend =
                    sin(_seed * 2.1) * 2.5 +
                    _lane_side * 1.5;

                var _x0 = round(_ax);
                var _y0 = round(_ay);

                var _x1 = round(
                    _ax -
                    _ux * _len * 0.40 +
                    _nx * _bend * 0.20
                );

                var _y1 = round(
                    _ay -
                    _uy * _len * 0.40 +
                    _ny * _bend * 0.20
                );

                var _x2 = round(
                    _ax -
                    _ux * _len * 0.75 +
                    _nx * _bend * 0.60
                );

                var _y2 = round(
                    _ay -
                    _uy * _len * 0.75 +
                    _ny * _bend * 0.60
                );

                var _x3 = round(
                    _ax -
                    _ux * _len +
                    _nx * _bend
                );

                var _y3 = round(
                    _ay -
                    _uy * _len +
                    _ny * _bend
                );


                // ------------------------------------
                // Bright leading segment
                // ------------------------------------

                draw_set_colour(
                    air_trail_colour
                );

                draw_set_alpha(_alpha);

                draw_line(
                    _x0, _y0,
                    _x1, _y1
                );


                // ------------------------------------
                // Fading middle segment
                // ------------------------------------

                draw_set_alpha(
                    _alpha * 0.85
                );

                draw_line(
                    _x1, _y1,
                    _x2, _y2
                );


                // ------------------------------------
                // Tapered tail segment
                // ------------------------------------

                draw_set_alpha(
                    _alpha * 0.55
                );

                draw_line(
                    _x2, _y2,
                    _x3, _y3
                );
            }
        }
    }
}


// ====================================================
// DRAW SCRAP
// ====================================================

draw_set_colour(c_white);
draw_set_alpha(1);

draw_self();


// ====================================================
// RESTORE DRAW SETTINGS
// ====================================================

draw_set_colour(_old_colour);
draw_set_alpha(_old_alpha);