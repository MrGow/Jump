/// oScrapChiefDemolitionBall — Draw

if (!visible)
{
    exit;
}


// ====================================================
// SAVE DRAW STATE
// ====================================================

var previous_colour = draw_get_color();
var previous_alpha = draw_get_alpha();


// ====================================================
// DESCENDING AIR STREAKS
//
// Procedural segmented pixel lines.
// Matches JumpBot's existing jump trail aesthetic.
// ====================================================

if (
    air_descent_enabled &&
    slam_state == 2 &&
    !grounded &&
    air_descent_strength > 0.05
)
{
    var cx = x + ball_width * 0.5;
    var cy = y + ball_height * 0.5;

    var strength = air_descent_strength;

    draw_set_color(air_descent_colour);

    for (var side = -1; side <= 1; side += 2)
    {
        for (var i = 0; i < air_descent_streaks; i++)
        {
            // Stagger the streaks on either side.
            var seed =
                i * 0.217 +
                (side == 1 ? 0.13 : 0);

            var flow =
                frac(air_descent_phase + seed);

            var variation =
                0.75 + 0.25 * ((i mod 3) / 2);

            var spread =
                ball_width * 0.5 +
                3 +
                (i mod 3) * 5;

            var ax =
                cx +
                side * spread;

            var ay =
                cy +
                ball_height * 0.35 -
                flow * ball_height * 0.95;

            var len =
                air_descent_length *
                lerp(0.35, 1, strength) *
                variation;

            var fade =
                sin(flow * pi);

            var a =
                air_descent_alpha *
                strength *
                fade *
                variation;

            // Air curves slightly outwards as it
            // travels up the sides of the ball.

            var x0 = round(ax);
            var y0 = round(ay);

            var x1 = round(
                ax + side * 2
            );

            var y1 = round(
                ay - len * 0.44
            );

            var x2 = round(
                ax + side * 4
            );

            var y2 = round(
                ay - len * 0.78
            );

            var x3 = round(
                ax + side * 5
            );

            var y3 = round(
                ay - len
            );

            draw_set_alpha(a);

            draw_line(
                x0, y0,
                x1, y1
            );

            draw_set_alpha(a * 0.85);

            draw_line(
                x1, y1,
                x2, y2
            );

            // Occasional gaps in the faint tips.
            if (i mod 3 != 0)
            {
                draw_set_alpha(a * 0.50);

                draw_line(
                    x2, y2,
                    x3, y3
                );
            }
        }
    }
}


// ====================================================
// DRAW DEMOLITION BALL
// ====================================================

draw_set_color(c_white);
draw_set_alpha(1);

draw_sprite_ext(
    sprite_index,
    image_index,

    round(x),
    round(y),

    1,
    1,
    0,
    c_white,
    1
);


// ====================================================
// IMPACT AIR BURST
//
// Air shoots out from underneath the ball,
// slows down, curls upwards and fades.
// ====================================================

draw_set_color(air_impact_colour);

for (
    var ai = 0;
    ai < array_length(air_impact_particles);
    ai++
)
{
    var ap = air_impact_particles[ai];

    if (!instance_exists(ap.platform))
    {
        continue;
    }

    var p = ap.platform;

    var t = clamp(
        ap.life / max(1, ap.max_life),
        0,
        1
    );

    var side = sign(ap.vx);

    var ax =
        p.x +
        ap.local_x +
        p.visual_shake_x;

    var ay =
        p.y +
        ap.local_y +
        p.visual_shake_y;

    var len =
        ap.length *
        lerp(0.35, 1, t);

    var a =
        air_impact_alpha *
        ap.opacity *
        t;

    // Leading tip of the air streak.
    var x0 = round(ax);
    var y0 = round(ay);

    // Main horizontal body.
    var x1 = round(
        ax - side * len * 0.44
    );

    var y1 = round(
        ay + 1
    );

    // Slight curvature towards the surface.
    var x2 = round(
        ax - side * len * 0.78
    );

    var y2 = round(
        ay + 2
    );

    var x3 = round(
        ax - side * len
    );

    var y3 = round(
        ay + 2
    );

    draw_set_alpha(a);

    draw_line(
        x0, y0,
        x1, y1
    );

    draw_set_alpha(a * 0.85);

    draw_line(
        x1, y1,
        x2, y2
    );

    if (!ap.tip_gap)
    {
        draw_set_alpha(a * 0.50);

        draw_line(
            x2, y2,
            x3, y3
        );
    }
}


// ====================================================
// RESTORE BEFORE DEBUG
// ====================================================

draw_set_alpha(1);
draw_set_color(c_white);


// ====================================================
// DEBUG
// ====================================================

if (debug_draw)
{
    draw_set_color(c_yellow);

    draw_rectangle(
        x,
        y,
        x + ball_width - 1,
        y + ball_height - 1,
        true
    );


    // --------------------------------------------
    // Chain attachment point
    // --------------------------------------------

    draw_set_color(c_lime);

    draw_circle(
        chain_attach_x,
        chain_attach_y,
        3,
        false
    );


    // --------------------------------------------
    // Ball information
    // --------------------------------------------

    draw_set_color(c_white);

    draw_text(
        x,
        y + ball_height + 4,

        "BALL " + string(ball_id)
    );

    draw_text(
        x,
        y + ball_height + 16,

        chain_attached ?
        "ATTACHED" :
        "DETACHED"
    );
}


// ====================================================
// RESTORE DRAW STATE
// ====================================================

draw_set_color(previous_colour);
draw_set_alpha(previous_alpha);