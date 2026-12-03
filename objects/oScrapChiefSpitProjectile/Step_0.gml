/// oScrapChiefSpitProjectile — Step

// ====================================================
// FREEZE
// ====================================================

if (scr_game_frozen())
{
    exit;
}


// ====================================================
// INITIALIZATION SAFETY
// ====================================================

if (!initialized)
{
    exit;
}


// ====================================================
// CONTROLLER SAFETY
// ====================================================

if (!instance_exists(controller))
{
    instance_destroy();
    exit;
}

if (
    !controller.boss_active ||
    controller.sequence_complete
)
{
    instance_destroy();
    exit;
}

if (!instance_exists(platform))
{
    instance_destroy();
    exit;
}


// ====================================================
// SPAWN POP ANIMATION
//
// Rapid expansion followed by a small settle.
// Visual only — collision remains unchanged.
// ====================================================

var pop_total_frames =
    pop_expand_frames +
    pop_settle_frames;

if (pop_timer < pop_total_frames)
{
    pop_timer++;

    if (pop_timer <= pop_expand_frames)
    {
        // ----------------------------------------
        // Rapid expansion with ease-out
        // ----------------------------------------

        var t = clamp(
            pop_timer / max(1, pop_expand_frames),
            0,
            1
        );

        var eased =
			t * t * (3 - 2 * t);

        pop_scale = lerp(
            pop_start_scale,
            pop_peak_scale,
            eased
        );
    }
    else
    {
        // ----------------------------------------
        // Settle back to normal size
        // ----------------------------------------

        var t = clamp(
            (pop_timer - pop_expand_frames) /
            max(1, pop_settle_frames),
            0,
            1
        );

        var eased =
            t * t * (3 - 2 * t);

        pop_scale = lerp(
            pop_peak_scale,
            1.0,
            eased
        );
    }
}
else
{
    pop_scale = 1.0;
}


// ====================================================
// PREVIOUS POSITION
// ====================================================

prev_x = x;
prev_y = y;


// ====================================================
// OFFSCREEN DESPAWN CONFIGURATION
// ====================================================

if (!variable_instance_exists(id, "offscreen_timer"))
{
    offscreen_timer = 0;
}

if (!variable_instance_exists(id, "offscreen_despawn_seconds"))
{
    offscreen_despawn_seconds = 3.0;
}


// ====================================================
// MOVEMENT
//
// Inherit elevator movement, then apply the
// projectile's independent ballistic movement.
// ====================================================

x += platform.dx;

velocity_y += gravity_amount;

x += velocity_x;
y += velocity_y;

// ====================================================
// ROTATION
// ====================================================

image_angle += rotation_speed;

// ====================================================
// AIR TRAIL — RECORD MOVEMENT HISTORY
//
// Store horizontal positions relative to the elevator
// so its movement does not distort the trail.
// ====================================================

if (air_trail_enabled)
{
    var _trail_speed = point_distance(
        0,
        0,
        velocity_x,
        velocity_y
    );

    // Calculate the sprite's visual centre,
// accounting for origin, rotation and spawn scale.

var _offset_x =
    (sprite_get_width(sprite_index) * 0.5 -
    sprite_get_xoffset(sprite_index)) *
    image_xscale * pop_scale;

var _offset_y =
    (sprite_get_height(sprite_index) * 0.5 -
    sprite_get_yoffset(sprite_index)) *
    image_yscale * pop_scale;

var _cos = dcos(image_angle);
var _sin = dsin(image_angle);

var _centre_x =
    x + _offset_x * _cos + _offset_y * _sin;

var _centre_y =
    y - _offset_x * _sin + _offset_y * _cos;

array_insert(
    air_trail_points,
    0,
    {
        local_x: _centre_x - platform.x,
        world_y: _centre_y,

        hsp: velocity_x,
        vsp: velocity_y,

        speed: _trail_speed,

        strength: clamp(pop_scale, 0, 1)
    }
);

    while (
        array_length(air_trail_points) >
        max(3, air_trail_max_points)
    )
    {
        array_delete(
            air_trail_points,
            array_length(air_trail_points) - 1,
            1
        );
    }
}
else
{
    air_trail_points = [];
}



// ====================================================
// OFFSCREEN DESPAWN
//
// Allow scrap to fall through the elevator.
// Only begin the despawn timer once the entire
// projectile has passed below the camera.
// ====================================================

var cam = view_camera[0];

var camera_bottom =
    camera_get_view_y(cam) +
    camera_get_view_height(cam);

if (
    velocity_y > 0 &&
    bbox_top > camera_bottom + 32
)
{
    offscreen_timer++;

    if (
        offscreen_timer >=
        round(offscreen_despawn_seconds * room_speed)
    )
    {
        instance_destroy();
        exit;
    }
}
else
{
    offscreen_timer = 0;
}