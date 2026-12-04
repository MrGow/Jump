/// oScrapChiefController — Create

// ====================================================
// CAMERA
// ====================================================

cam = view_camera[0];

view_w = 640;
view_h = 360;

camera_set_view_size(cam, view_w, view_h);


// ====================================================
// REFERENCES
// ====================================================

platform = instance_find(
    oScrapChiefElevator,
    0
);

activation_trigger = instance_find(
    oScrapChiefElevatorStartTrigger,
    0
);

elevator_death_zone = noone;


// ====================================================
// CONFIGURATION
// ====================================================

travel_distance = 11650;

startup_seconds = 1;
intro_seconds = 5;

phase1_seconds = 35;
overheat1_seconds = 8;
phase1_overheat_prep_seconds = 33;
phase1_overheat_retry_seconds = 1.0;
phase1_overheat_started = false;
phase1_overheat_retry_timer = 0;

phase2_seconds = 40;
overheat2_seconds = 8;

phase3_seconds = 55;
phase3_original_travel_seconds = 40;
overheat3_seconds = 8;

gnash_seconds = 38;
dock_seconds = 12;

// Victory presentation (independent of travel duration).
// Cinematic introduction (logical GUI pixels).
intro_bar_height = 24;
intro_bar_in_seconds = 0.6;
intro_bar_out_seconds = 0.6;
intro_bar_progress = 0;
intro_cinematic_complete = false;

victory_pause_seconds = 3.0;
victory_acceleration_seconds = 1.5;
victory_camera_delay_seconds = 3.0;
victory_elapsed_frames = 0;


// ====================================================
// MOVEMENT SPEED
// ====================================================

moving_seconds =
    intro_seconds +
    phase1_seconds +
    phase2_seconds +
    phase3_original_travel_seconds +
    dock_seconds;

base_speed =
    travel_distance /
    max(1, moving_seconds * room_speed);

normal_base_speed = base_speed;
phase3_base_speed = normal_base_speed * phase3_original_travel_seconds / phase3_seconds;


// ====================================================
// STATE
// ====================================================

elevator_state = 0;

sequence_active = false;
sequence_complete = false;

boss_active = false;

state_timer = 0;
total_timer = 0;

platform_move_x = 0;

current_speed = 0;
target_speed = 0;


// ====================================================
// POSITION
// ====================================================

start_platform_x = 0;
start_platform_y = 0;

end_platform_x = 0;


// ====================================================
// CAMERA OVERRIDE
// ====================================================

camera_override_active = false;

camera_x = 0;
camera_y = 0;

camera_platform_offset_x = 0;


// ====================================================
// SMOOTH CAMERA TRANSITIONS
//
// 0 = normal elevator camera
// 1 = entering elevator camera
// 2 = returning to player camera
// ====================================================

camera_enter_seconds = 0.5;
camera_exit_seconds = 0.8;

camera_transition_mode = 0;

camera_transition_frame = 0;
camera_transition_frames = 1;

camera_transition_start_x = 0;
camera_transition_start_y = 0;


// ====================================================
// DEATH ZONE
// ====================================================

death_zone_gap_y = 24;

death_zone_start_x = 0;
death_zone_start_y = 0;


// ====================================================
// STARTUP JOLTS
// ====================================================

startup_jolt_strength = 3;
startup_jolt_frames = 10;

engage_jolt_strength = 2;
engage_jolt_frames = 6;


// ====================================================
// DEBUG
// ====================================================

debug_elevator = true;


// ====================================================
// STATE NAMES
// ====================================================

state_names = [
    "WAITING",
    "STARTUP",
    "INTRO",
    "PHASE 1",
    "OVERHEAT 1",
    "PHASE 2",
    "OVERHEAT 2",
    "PHASE 3",
    "OVERHEAT 3",
    "FINAL GNASHING",
    "VICTORY / DOCKING",
    "COMPLETE"
];


// ====================================================
// PHASE 1 — DEMOLITION CONFIGURATION
// ====================================================

phase1_slam_times = [
    0,
    5,
    10,
    16
];

phase1_slam_balls = [
    0,
    0,
    1,
    1
];

slam_targeting_seconds = 1;
slam_targeting_timeout = 3;


// ====================================================
// SHARED CARRIAGE FORMATION
// ====================================================

formation_offset_x = 0;
formation_target_x = 0;

formation_speed = 0;

formation_max_speed = 6;

formation_acceleration = 0.25;
formation_deceleration = 0.35;

formation_active = false;

formation_target_tolerance = 3;


// ====================================================
// PHASE 1 — DEMOLITION STATE
//
// 0 = Waiting
// 1 = Targeting
// 2 = Slamming
// 3 = Returning to formation
// 4 = Complete
// ====================================================

phase1_attack_state = 0;

phase1_attack_index = 0;
phase1_attack_timer = 0;

phase1_attacking_ball = noone;

phase1_demolition_complete = false;


// ====================================================
// PHASE 1 — SPITTING CONFIGURATION
// ====================================================

phase1_spit_count = 6;

phase1_spit_interval_seconds = 2.0;

phase1_spit_start_seconds = 21;

phase1_spit_cutoff_seconds = 33;


// ====================================================
// PHASE 1 — SPITTING STATE
// ====================================================

phase1_spit_index = 0;

phase1_spit_timer = 0;

phase1_spitting_complete = false;


// ====================================================
// STAGE DURATION HELPER
// ====================================================

get_state_frames = function(_state)
{
    var seconds = 0;

    switch (_state)
    {
        case 1: seconds = startup_seconds; break;
        case 2: seconds = intro_seconds; break;
        case 3: seconds = phase1_seconds; break;
        case 4: seconds = overheat1_seconds; break;
        case 5: seconds = phase2_seconds; break;
        case 6: seconds = overheat2_seconds; break;
        case 7: seconds = phase3_seconds; break;
        case 8: seconds = overheat3_seconds; break;
        case 9: seconds = gnash_seconds; break;
        case 10: seconds = dock_seconds; break;
    }

    return max(
        1,
        round(seconds * room_speed)
    );
};


// ====================================================
// SET STATE
// ====================================================

set_state = function(_new_state)
{
    elevator_state = _new_state;

    // Preserve the original travel distance and all other phase speeds.
    base_speed = (_new_state == 7) ? phase3_base_speed : normal_base_speed;

    state_timer = get_state_frames(_new_state);

    if (_new_state == 10)
    {
        victory_elapsed_frames = 0;
        platform_move_x = 0;
        current_speed = 0;
        target_speed = 0;
    }

    if (debug_elevator)
    {
        show_debug_message(
            "SCRAP CHIEF: " +
            state_names[_new_state]
        );
    }
};


// ====================================================
// RESET PHASE 1 DEMOLITION
// ====================================================

reset_phase1_attacks = function()
{
    phase1_overheat_started = false;
    phase1_overheat_retry_timer = 0;
    phase1_attack_state = 0;

    phase1_attack_index = 0;
    phase1_attack_timer = 0;

    phase1_attacking_ball = noone;

    phase1_demolition_complete = false;

    formation_offset_x = 0;
    formation_target_x = 0;

    formation_speed = 0;

    formation_active = false;
};


// ====================================================
// RESET PHASE 1 SPITTING
// ====================================================

reset_phase1_spitting = function()
{
    phase1_spit_index = 0;

    phase1_spit_timer = 0;

    phase1_spitting_complete = false;
};


// ====================================================
// FIND DEMOLITION BALL
// ====================================================

find_demolition_ball = function(_ball_id)
{
    var count = instance_number(
        oScrapChiefDemolitionBall
    );

    for (var i = 0; i < count; i++)
    {
        var b = instance_find(
            oScrapChiefDemolitionBall,
            i
        );

        if (b.ball_id == _ball_id)
        {
            return b;
        }
    }

    return noone;
};


// ====================================================
// CHECK CARRIAGE READINESS
// ====================================================

carriages_ready = function()
{
    var count = instance_number(
        oScrapChiefRailCarriage
    );

    if (count < 3)
    {
        return false;
    }

    for (var i = 0; i < count; i++)
    {
        var c = instance_find(
            oScrapChiefRailCarriage,
            i
        );

        if (
            !c.entrance_complete ||
            !c.visible
        )
        {
            return false;
        }
    }

    return true;
};


// ====================================================
// UPDATE SHARED FORMATION
// ====================================================

update_formation = function()
{
    var distance_x =
        formation_target_x -
        formation_offset_x;

    var braking_speed = sqrt(
        2 *
        formation_deceleration *
        abs(distance_x)
    );

    var speed_limit = formation_max_speed;

    if ((elevator_state == 5 || (elevator_state == 6 && phase2_retry)) &&
        phase2_cycle > 0 && phase2_spread > 0)
    {
        speed_limit = phase2_cycle == 1 ? phase2_sweep_speed : phase2_combined_sweep_speed;
    }

    var desired_speed =
        sign(distance_x) *
        min(
            speed_limit,
            braking_speed
        );

    var speed_change =
        formation_acceleration;

    if (
        abs(desired_speed) <
        abs(formation_speed) ||

        desired_speed *
        formation_speed < 0
    )
    {
        speed_change =
            formation_deceleration;
    }

    formation_speed += clamp(
        desired_speed - formation_speed,
        -speed_change,
        speed_change
    );

    if (
        abs(distance_x) <= 0.1 ||

        (
            sign(formation_speed) ==
            sign(distance_x) &&

            abs(formation_speed) >=
            abs(distance_x)
        )
    )
    {
        formation_offset_x =
            formation_target_x;

        formation_speed = 0;
    }
    else
    {
        formation_offset_x +=
            formation_speed;
    }
};


// ====================================================
// GET DEMOLITION SLAM TARGET
// ====================================================

get_slam_target = function(_ball)
{
    if (!instance_exists(_ball))
    {
        return formation_offset_x;
    }

    if (!instance_exists(_ball.carriage))
    {
        return formation_offset_x;
    }

    if (!instance_exists(platform))
    {
        return formation_offset_x;
    }

    var p = instance_find(
        oPlayer,
        0
    );

    if (p == noone)
    {
        return formation_offset_x;
    }

    var player_centre_x =
        (p.bbox_left + p.bbox_right) * 0.5;

    var elevator_centre_x =
        (platform.bbox_left +
         platform.bbox_right) * 0.5;

    player_centre_x = clamp(
        player_centre_x,

        platform.bbox_left +
        platform.surface_inset_left,

        platform.bbox_right -
        platform.surface_inset_right
    );

    return
        player_centre_x -
        elevator_centre_x -
        _ball.carriage.elevator_offset_x;
};


// ====================================================
// UPDATE PHASE 1 DEMOLITION ATTACKS
// ====================================================

update_phase1_attacks = function()
{
    var phase_elapsed =
        (
            get_state_frames(3) -
            state_timer
        ) / room_speed;

    switch (phase1_attack_state)
    {
        // ========================================
        // STATE 0 — WAITING FOR NEXT SLAM
        // ========================================

        case 0:
        {
            if (
                phase1_attack_index >=
                array_length(phase1_slam_times)
            )
            {
                phase1_attack_state = 3;

                formation_target_x = 0;

                break;
            }

            if (
                phase_elapsed <
                phase1_slam_times[
                    phase1_attack_index
                ]
            )
            {
                break;
            }


            // ------------------------------------
            // Wait for Chief's intro roar.
            // ------------------------------------

            var chief = instance_find(
                oScrapChief,
                0
            );

            if (chief == noone)
            {
                break;
            }

            if (!chief.intro_roar_complete)
            {
                break;
            }

            if (!carriages_ready())
            {
                break;
            }


            // ------------------------------------
            // Select demolition ball.
            // ------------------------------------

            phase1_attacking_ball =
                find_demolition_ball(
                    phase1_slam_balls[
                        phase1_attack_index
                    ]
                );

            if (
                !instance_exists(
                    phase1_attacking_ball
                )
            )
            {
                break;
            }

            if (
                !phase1_attacking_ball.active ||
                !phase1_attacking_ball.visible ||
                !phase1_attacking_ball.chain_attached
            )
            {
                break;
            }


            // ------------------------------------
            // Begin targeting.
            // ------------------------------------

            formation_active = true;

            phase1_attack_timer = 0;

            phase1_attack_state = 1;

            show_debug_message(
                "SCRAP CHIEF: Targeting with ball " +
                string(
                    phase1_attacking_ball.ball_id
                )
            );

            break;
        }


        // ========================================
        // STATE 1 — TARGETING PLAYER
        // ========================================

        case 1:
        {
            if (
                !instance_exists(
                    phase1_attacking_ball
                )
            )
            {
                phase1_attack_state = 0;

                break;
            }

            phase1_attack_timer++;

            formation_target_x =
                get_slam_target(
                    phase1_attacking_ball
                );

            var minimum_frames = round(
                slam_targeting_seconds *
                room_speed
            );

            var maximum_frames = round(
                slam_targeting_timeout *
                room_speed
            );

            var target_reached =
                abs(
                    formation_target_x -
                    formation_offset_x
                ) <= formation_target_tolerance;


            // ------------------------------------
            // Lock position and begin slam.
            // ------------------------------------

            if (
                (
                    phase1_attack_timer >=
                    minimum_frames &&

                    target_reached
                ) ||

                phase1_attack_timer >=
                maximum_frames
            )
            {
                formation_target_x =
                    formation_offset_x;

                formation_speed = 0;

                if (
                    phase1_attacking_ball.begin_slam()
                )
                {
                    phase1_attack_state = 2;

                    phase1_attack_timer = 0;

                    show_debug_message(
                        "SCRAP CHIEF: Slam " +
                        string(
                            phase1_attack_index + 1
                        ) +
                        " started."
                    );
                }
            }

            break;
        }


        // ========================================
        // STATE 2 — WAIT FOR SLAM COMPLETION
        // ========================================

        case 2:
        {
            if (
                !instance_exists(
                    phase1_attacking_ball
                )
            )
            {
                phase1_attack_state = 0;

                break;
            }

            if (
                phase1_attacking_ball.slam_complete
            )
            {
                show_debug_message(
                    "SCRAP CHIEF: Slam " +
                    string(
                        phase1_attack_index + 1
                    ) +
                    " complete."
                );

                phase1_attack_index++;

                phase1_attacking_ball = noone;

                phase1_attack_timer = 0;

                if (
                    phase1_attack_index >=
                    array_length(phase1_slam_times)
                )
                {
                    formation_target_x = 0;

                    phase1_attack_state = 3;
                }
                else
                {
                    phase1_attack_state = 0;
                }
            }

            break;
        }


        // ========================================
        // STATE 3 — RETURN TO NORMAL FORMATION
        // ========================================

        case 3:
        {
            formation_target_x = 0;

            if (
                abs(formation_offset_x) <= 0.1 &&
                abs(formation_speed) <= 0.1
            )
            {
                formation_offset_x = 0;

                formation_speed = 0;

                phase1_demolition_complete = true;

                phase1_attack_state = 4;

                show_debug_message(
                    "SCRAP CHIEF: Phase 1 demolition complete."
                );
            }

            break;
        }


        // ========================================
        // STATE 4 — DEMOLITION COMPLETE
        // ========================================

        case 4:
        {
            formation_target_x = 0;

            break;
        }
    }
};


// ====================================================
// UPDATE PHASE 1 SPITTING
// ====================================================

update_phase1_spitting = function()
{
    if (phase1_spitting_complete)
    {
        return;
    }

    if (!phase1_demolition_complete)
    {
        return;
    }

    var chief = instance_find(
        oScrapChief,
        0
    );

    if (chief == noone)
    {
        return;
    }


    // --------------------------------------------
    // Phase timing
    // --------------------------------------------

    var phase_elapsed =
        (
            get_state_frames(3) -
            state_timer
        ) / room_speed;


    // --------------------------------------------
    // Stop scheduling new attacks before overheat.
    // --------------------------------------------

    if (
        phase_elapsed >=
        phase1_spit_cutoff_seconds
    )
    {
        if (!chief.spit_active)
        {
            phase1_spitting_complete = true;
        }

        return;
    }


    // --------------------------------------------
    // Wait for intended start time.
    // --------------------------------------------

    if (
        phase_elapsed <
        phase1_spit_start_seconds
    )
    {
        return;
    }


    // --------------------------------------------
    // Attack interval
    // --------------------------------------------

    if (phase1_spit_timer > 0)
    {
        phase1_spit_timer--;
    }


    // --------------------------------------------
    // All attacks completed
    // --------------------------------------------

    if (
        phase1_spit_index >=
        phase1_spit_count
    )
    {
        if (!chief.spit_active)
        {
            phase1_spitting_complete = true;

            show_debug_message(
                "SCRAP CHIEF: Phase 1 spitting complete."
            );
        }

        return;
    }


    // --------------------------------------------
    // Wait for previous animation and interval.
    // --------------------------------------------

    if (
        chief.spit_active ||
        phase1_spit_timer > 0
    )
    {
        return;
    }


    // --------------------------------------------
    // Begin targeted spit
    // --------------------------------------------

    if (chief.begin_spit_attack(0))
    {
        phase1_spit_index++;

        phase1_spit_timer = max(
            1,
            round(
                phase1_spit_interval_seconds *
                room_speed
            )
        );

        show_debug_message(
            "SCRAP CHIEF: Spit " +
            string(phase1_spit_index) +
            " / " +
            string(phase1_spit_count)
        );
    }
};


// ====================================================
// START ELEVATOR
// ====================================================

start_elevator = function()
{
    if (sequence_active)
    {
        return;
    }

    if (!instance_exists(platform))
    {
        platform = instance_find(
            oScrapChiefElevator,
            0
        );
    }

    if (!instance_exists(platform))
    {
        return;
    }


    // --------------------------------------------
    // Starting position
    // --------------------------------------------

    start_platform_x = platform.x;
    start_platform_y = platform.y;

    end_platform_x =
        start_platform_x + travel_distance;


    // --------------------------------------------
    // Capture actual current camera position
    // --------------------------------------------

    camera_x = camera_get_view_x(cam);
    camera_y = camera_get_view_y(cam);
    camera_base_y = camera_y;


    // --------------------------------------------
    // Centre elevator horizontally
    // --------------------------------------------

    var platform_centre_x =
        (platform.bbox_left +
         platform.bbox_right) * 0.5;

    camera_platform_offset_x =
        platform.x -
        platform_centre_x +
        view_w * 0.5;


    // --------------------------------------------
    // Begin smooth camera entry
    // --------------------------------------------

    camera_transition_mode = 1;

    camera_transition_frame = 0;

    camera_transition_frames = max(
        1,
        round(camera_enter_seconds * room_speed)
    );

    camera_transition_start_x = camera_x;
    camera_transition_start_y = camera_y;


    // --------------------------------------------
    // Activate sequence
    // --------------------------------------------

    intro_bar_progress = 0;
    intro_cinematic_complete = false;

    sequence_active = true;
    sequence_complete = false;

    total_timer = 0;

    current_speed = 0;
    target_speed = 0;

    platform_move_x = 0;

    camera_override_active = true;

    set_state(1);


    // --------------------------------------------
    // Initial machinery jolt
    // --------------------------------------------

    platform.jolt_strength =
        startup_jolt_strength;

    platform.jolt_timer =
        startup_jolt_frames;


    // --------------------------------------------
    // Death zone
    // --------------------------------------------

    elevator_death_zone = noone;

	for (var i = 0; i < instance_number(oDeathZone); i++)
	{
		var dz = instance_find(oDeathZone, i);

		if (dz.zone_name == "scrap_chief_elevator")
		{
			elevator_death_zone = dz;
			break;
		}
	}

    if (instance_exists(elevator_death_zone))
    {
        death_zone_start_x =
            elevator_death_zone.x;

        death_zone_start_y =
            elevator_death_zone.y;

        elevator_death_zone.follow_target =
            platform;

        elevator_death_zone.follow_active =
            true;

        elevator_death_zone.follow_x =
            true;

        elevator_death_zone.follow_offset_x =
            elevator_death_zone.x - platform.x;

        elevator_death_zone.follow_gap_y =
            death_zone_gap_y;
    }


    // --------------------------------------------
    // Mark activation trigger used
    // --------------------------------------------

    if (instance_exists(activation_trigger))
    {
        activation_trigger.activated = true;
    }
};


// ====================================================
// RESET ELEVATOR
// ====================================================

reset_elevator = function()
{
    intro_bar_progress = 0;
    intro_cinematic_complete = false;

    sequence_active = false;
    sequence_complete = false;

    boss_active = false;

    elevator_state = 0;
    base_speed = normal_base_speed;
    victory_elapsed_frames = 0;

    state_timer = 0;
    total_timer = 0;

    platform_move_x = 0;
	
	hp = max_hp;

    current_speed = 0;
    target_speed = 0;

    camera_override_active = false;

    reset_camera_zoom();


    // --------------------------------------------
    // Reset all Phase 1 attacks
    // --------------------------------------------

    reset_phase1_attacks();

    reset_phase1_spitting();
    reset_phase2();
    reset_phase3();
    if (final_started)
    {
        for (var i = 0; i < array_length(final_cars); i++)
        {
            if (instance_exists(final_cars[i])) final_cars[i].elevator_offset_x = final_offsets[i];
        }
    }
    final_started = false;
    final_overheat = false;


    // --------------------------------------------
    // Remove remaining spit projectiles
    // --------------------------------------------

    with (oScrapChiefSpitProjectile)
    {
        instance_destroy();
    }


    // --------------------------------------------
    // Cancel camera transition
    // --------------------------------------------

    camera_transition_mode = 0;
    camera_transition_frame = 0;


    // --------------------------------------------
    // Reset platform
    // --------------------------------------------

    if (instance_exists(platform))
    {
        platform.x = platform.start_x;
        platform.y = platform.start_y;

        platform.prev_x = platform.x;
        platform.prev_y = platform.y;

        platform.dx = 0;
        platform.dy = 0;

        platform.surface_y = platform.bbox_top;

        platform.visual_shake_x = 0;
        platform.visual_shake_y = 0;

        platform.engine_shake_timer = 0;

        platform.jolt_timer = 0;
        platform.jolt_strength = 0;

        if (
            platform.elevator_loop_instance !=
            noone
        )
        {
            audio_stop_sound(
                platform.elevator_loop_instance
            );

            platform.elevator_loop_instance =
                noone;
        }
    }


    // --------------------------------------------
    // Reset death zone
    // --------------------------------------------

    if (instance_exists(elevator_death_zone))
    {
        elevator_death_zone.follow_active =
            false;

        elevator_death_zone.follow_target =
            noone;

        elevator_death_zone.x =
            death_zone_start_x;

        elevator_death_zone.y =
            death_zone_start_y;

        elevator_death_zone.update_rect();
    }


    // --------------------------------------------
    // Reset elevator activation trigger
    // --------------------------------------------

    if (!instance_exists(activation_trigger))
    {
        activation_trigger = instance_find(
            oScrapChiefElevatorStartTrigger,
            0
        );
    }

    if (instance_exists(activation_trigger))
    {
        activation_trigger.activated = false;
    }


    // --------------------------------------------
    // Reset boss activation trigger
    // --------------------------------------------

    with (oScrapChiefBossStartTrigger)
    {
        activated = false;
    }


    // --------------------------------------------
    // Reset rail carriages
    // --------------------------------------------

    with (oScrapChiefRailCarriage)
    {
        reset_carriage();
    }


    // --------------------------------------------
    // Reset demolition balls
    // --------------------------------------------

    with (oScrapChiefDemolitionBall)
    {
        reset_ball();
    }

    // Reset Chief independently of his detached chain.
    with (oScrapChief)
    {
        reset_chief();
        death_animation_complete = false;
        death_offset_x = 0;
        death_offset_y = 0;
    }


    // --------------------------------------------
    // Synchronise normal camera
    // --------------------------------------------

    var normal_camera = instance_find(
        oCamera,
        0
    );

    if (normal_camera != noone)
    {
        normal_camera.arena_lock_active = false;
        normal_camera.arena_was_locked = false;
        normal_camera.arena_release_frames = 0;

        normal_camera.cam_logic_x =
            camera_get_view_x(cam);

        normal_camera.cam_logic_y =
            camera_get_view_y(cam);
    }
};

// ====================================================
// BOSS HEALTH
// ====================================================

max_hp = 4;
hp = max_hp;


// ====================================================
// BOSS HEALTH BAR SETTINGS
// ====================================================

boss_bar_width = 240;
boss_bar_height = 12;
boss_bar_margin = 16;

boss_bar_on_right = true;

boss_bar_show_name = true;

// ====================================================
// BOSS CAMERA ZOOM — CONFIGURATION
// ====================================================

camera_normal_width = 640;
camera_normal_height = 360;
camera_boss_zoom = 1.15;
camera_zoom_out_seconds = 2.0;
camera_zoom_in_seconds = 2.5;
camera_zoom_vertical_bias = 0.5;

// ====================================================
// BOSS CAMERA ZOOM — STATE
// ====================================================

camera_zoom_progress = 0;
camera_zoom_current = 1.0;
camera_base_y = 0;

// ====================================================
// RESET CAMERA ZOOM
// ====================================================

reset_camera_zoom = function()
{
    camera_zoom_progress = 0;
    camera_zoom_current = 1.0;

    view_w = camera_normal_width;
    view_h = camera_normal_height;

    camera_set_view_size(cam, view_w, view_h);
};

// ====================================================
// PHASE 2 — DEMOLITION SWEEPS
// ====================================================
phase2_extra_spacing = 12;
phase2_sweep_speed = 1.1;
// First sweep choreography (seconds from Phase 2 start).
phase2_first_left_time = 7;
phase2_first_right_time = 12;
phase2_first_centre_time = 14.7;
phase2_first_sway_pixels = 10;
// Space between the ledge and the trailing ball at each extreme.
phase2_first_left_edge_gap = 112;
phase2_first_right_edge_gap = 56;
phase2_first_sway_seconds = 0.9;
phase2_first_start_x = 0;
phase2_first_started = false;
    phase2_second_started = false;
    phase2_second_start_x = 0;
phase2_combined_sweep_speed = 1.2;
phase2_edge_barrier_inset = 24;
phase2_edge_position_speed = 3.0;

// Staged inward yanks between scrap barrages (pixels per ball).
phase2_barrier_yank_distance = 48;
phase2_barrier_close_speed = 2.4;
phase2_barrier_min_gap = 160;
phase2_release_warning_seconds = 1.0;
phase2_spacing_speed = 1.5;
phase2_sweep_margin = -24;
phase2_drag_lag = 12;
phase2_drop_speed = 14;
phase2_drop_gravity = 2.5;
phase2_drag_extra_chain = 24;
phase2_spread = 0;
phase2_sweep_direction = 1;
phase2_cycle = 0;
phase2_barrage_index = 0;
phase2_overheat_started = false;
phase2_retry = false;
phase2_retry_frame = 0;
phase2_original_offsets = [];
phase2_carriages = [];
phase2_barrage_times = [23, 26.5, 30, 33.5];

reset_phase2 = function()
{
    for (var i = 0; i < array_length(phase2_carriages); i++)
    {
        var c = phase2_carriages[i];
        if (instance_exists(c)) c.elevator_offset_x = phase2_original_offsets[i];
    }
    phase2_carriages = [];
    phase2_original_offsets = [];
    phase2_spread = 0;
    phase2_cycle = 0;
    phase2_barrage_index = 0;
    phase2_overheat_started = false;
    phase2_retry = false;
    phase2_retry_frame = 0;
    phase2_sweep_direction = 1;
    phase2_first_started = false;
    phase2_second_started = false;
    phase2_second_start_x = 0;
    phase2_first_start_x = 0;
};

phase2_capture = function()
{
    if (array_length(phase2_carriages) > 0) return true;
    if (!carriages_ready()) return false;
    for (var i = 0; i < instance_number(oScrapChiefRailCarriage); i++)
    {
        var c = instance_find(oScrapChiefRailCarriage, i);
        array_push(phase2_carriages, c);
        array_push(phase2_original_offsets, c.elevator_offset_x);
    }
    return true;
};

phase2_set_spread = function(_target)
{
    phase2_spread += clamp(_target - phase2_spread, -phase2_spacing_speed, phase2_spacing_speed);
    var centre = 0;
    for (var i = 0; i < array_length(phase2_carriages); i++)
    {
        if (phase2_carriages[i].payload_type == 1) centre = phase2_original_offsets[i];
    }
    for (var i = 0; i < array_length(phase2_carriages); i++)
    {
        var c = phase2_carriages[i];
        c.elevator_offset_x = phase2_original_offsets[i] + sign(phase2_original_offsets[i] - centre) * phase2_spread;
    }
};

phase2_bounds = function()
{
    var centre = (platform.bbox_left + platform.bbox_right) * 0.5;
    var lo = -100000;
    var hi = 100000;
    for (var i = 0; i < 2; i++)
    {
        var b = find_demolition_ball(i);
        if (!instance_exists(b) || !instance_exists(b.carriage)) continue;
        var off = b.carriage.elevator_offset_x;
        lo = max(lo, platform.bbox_left + platform.surface_inset_left - centre - off + b.ball_attach_offset_x + phase2_sweep_margin);
        hi = min(hi, platform.bbox_right - platform.surface_inset_right - centre - off - (b.ball_width - b.ball_attach_offset_x) - phase2_sweep_margin);
    }
    if (lo > hi) return [(lo + hi) * 0.5, (lo + hi) * 0.5];
    return [lo, hi];
};

// First sweep only: allow the leading ball beyond the ledge.
phase2_first_bounds = function(_normal_bounds)
{
    var centre = (platform.bbox_left + platform.bbox_right) * 0.5;
    var left_ball = noone;
    var right_ball = noone;
    for (var i = 0; i < 2; i++)
    {
        var b = find_demolition_ball(i);
        if (!instance_exists(b) || !instance_exists(b.carriage)) return _normal_bounds;
        if (left_ball == noone || b.carriage.elevator_offset_x < left_ball.carriage.elevator_offset_x) left_ball = b;
        if (right_ball == noone || b.carriage.elevator_offset_x > right_ball.carriage.elevator_offset_x) right_ball = b;
    }
    var left_edge = platform.bbox_left + platform.surface_inset_left;
    var right_edge = platform.bbox_right - platform.surface_inset_right;
    // Leftward sweep: inner edge of the RIGHT ball approaches left ledge.
    var lo = left_edge + phase2_first_left_edge_gap - centre
        - right_ball.carriage.elevator_offset_x + right_ball.ball_attach_offset_x;
    // Rightward sweep: inner edge of the LEFT ball approaches right ledge.
    var hi = right_edge - phase2_first_right_edge_gap - centre
        - left_ball.carriage.elevator_offset_x
        - (left_ball.ball_width - left_ball.ball_attach_offset_x);
    return [min(lo, _normal_bounds[0]), max(hi, _normal_bounds[1])];
};

phase2_drop = function()
{
    for (var i = 0; i < 2; i++)
    {
        var b = find_demolition_ball(i);
        if (!instance_exists(b)) return false;
        if (!b.active || !b.visible || !b.chain_attached || b.slam_state != 0 || !instance_exists(b.chain)) return false;
    }
    for (var i = 0; i < 2; i++)
    {
        var b = find_demolition_ball(i);
        b.begin_slam();
        b.phase2_drag = true;
        b.begin_slam_descent();
        b.chain.extend_speed = phase2_drop_speed;
        b.chain.payload_gravity = phase2_drop_gravity;
        b.chain.set_chain_length(b.chain.target_length + phase2_drag_extra_chain);
    }
    return true;
};


phase2_retract = function()
{
    for (var i = 0; i < 2; i++)
    {
        var b = find_demolition_ball(i);
        if (!instance_exists(b)) continue;
        b.phase2_drag = false;
        if (instance_exists(b.carriage)) b.carriage.set_release_warning(false);
        if (b.slam_state != 0 && b.slam_state != 4) b.begin_slam_retraction();
    }
};

phase2_balls_ready = function()
{
    for (var i = 0; i < 2; i++)
    {
        var b = find_demolition_ball(i);
        if (!instance_exists(b) || !b.slam_complete) return false;
    }
    return true;
};

update_phase2 = function(_t, _chief)
{
    if (!phase2_capture()) return;
    formation_active = true;
    // Warn before the scheduled drops without delaying the attack.
    var warning_cycle = 0;
    if (_t >= 3 - phase2_release_warning_seconds && _t < 15) warning_cycle = 1;
    if (_t >= 21 - phase2_release_warning_seconds && _t < 35) warning_cycle = 2;
    if (warning_cycle != 0 && phase2_cycle != warning_cycle)
    {
        for (var wi = 0; wi < 2; wi++)
        {
            var wb = find_demolition_ball(wi);
            if (instance_exists(wb) && instance_exists(wb.carriage) && wb.slam_state == 0)
                wb.carriage.set_release_warning(true);
        }
    }
    // Retry repeats the first sweep only, on a stationary elevator.
    // Second half: fixed edge barriers and spaced scrap barrages.
    if (_t >= 18 && !phase2_retry)
    {
        formation_target_x = 0;
        var edge_hold = _t < 35;
        var centre = (platform.bbox_left + platform.bbox_right) * 0.5;
        var left_ball = find_demolition_ball(0);
        var right_ball = find_demolition_ball(1);
        if (instance_exists(left_ball) && instance_exists(right_ball) &&
            instance_exists(left_ball.carriage) && instance_exists(right_ball.carriage))
        {
            if (left_ball.carriage.elevator_offset_x > right_ball.carriage.elevator_offset_x)
            {
                var swap_ball = left_ball;
                left_ball = right_ball;
                right_ball = swap_ball;
            }
            // ====================================================
            // YANK INWARD AFTER EACH COMPLETED BARRAGE
            // ====================================================
            var closing_active = edge_hold && phase2_cycle == 2 &&
                left_ball.slam_state == 3 && right_ball.slam_state == 3;
            var close_amount = 0;
            if (closing_active && instance_exists(_chief))
            {
                // The index counts STARTED barrages, not completed ones.
                // Hold the current width until the spit animation finishes.
                var completed = phase2_barrage_index - (_chief.spit_active ? 1 : 0);
                var stages = clamp(completed, 0, max(0, array_length(phase2_barrage_times) - 1));
                var initial_gap = platform.bbox_right - platform.surface_inset_right
                    - platform.bbox_left - platform.surface_inset_left
                    - 2 * phase2_edge_barrier_inset;
                var max_close = max(0, (initial_gap - phase2_barrier_min_gap) * 0.5);
                close_amount = min(stages * phase2_barrier_yank_distance, max_close);
            }
			

// ====================================================
// POSITION CARRIAGES
// ====================================================

var ready = true;

for (var i = 0; i < array_length(phase2_carriages); i++)
{
    var car = phase2_carriages[i];
    var target = phase2_original_offsets[i];

    var move_speed =
        phase2_edge_position_speed;

    if (edge_hold)
    {
        if (car == left_ball.carriage)
        {
            target =
                platform.bbox_left +
                platform.surface_inset_left -
                centre +
                left_ball.ball_attach_offset_x -
                left_ball.ball_width +
                phase2_edge_barrier_inset +
                close_amount;

            if (closing_active)
            {
                move_speed =
                    phase2_barrier_close_speed;
            }
        }
        else if (car == right_ball.carriage)
        {
            target =
                platform.bbox_right -
                platform.surface_inset_right -
                centre +
                right_ball.ball_attach_offset_x -
                phase2_edge_barrier_inset -
                close_amount;

            if (closing_active)
            {
                move_speed =
                    phase2_barrier_close_speed;
            }
        }
    }

    car.elevator_offset_x += clamp(
        target - car.elevator_offset_x,
        -move_speed,
        move_speed
    );

    if (abs(target - car.elevator_offset_x) > 0.1)
    {
        ready = false;
    }
}
            phase2_spread = edge_hold || !ready ? phase2_extra_spacing : 0;
            if (_t >= 21 && edge_hold && ready && phase2_cycle != 2)
            {
                if (phase2_drop()) phase2_cycle = 2;
            }
            if (_t >= 22 && edge_hold && phase2_cycle == 2 &&
                left_ball.slam_state == 3 && right_ball.slam_state == 3 && instance_exists(_chief))
            {
                if (phase2_barrage_index < array_length(phase2_barrage_times))
                {
                    if (_t >= phase2_barrage_times[phase2_barrage_index])
                    {
                        // Do not launch the next barrage while the barriers are still yanking.
                        var barriers_settled = ready &&
                            abs((left_ball.x + left_ball.ball_attach_offset_x) - left_ball.carriage.attachment_x) <= 5 &&
                            abs((right_ball.x + right_ball.ball_attach_offset_x) - right_ball.carriage.attachment_x) <= 5;
                        if (!_chief.spit_active && barriers_settled)
                        {
                            _chief.barrage_count = 4;
                            _chief.barrage_pattern = phase2_barrage_index;
                            if (_chief.begin_spit_attack(1)) phase2_barrage_index++;
                        }
                    }
                }
            }
        }
        if (!edge_hold) phase2_retract();
        if (_t >= 38 && !phase2_overheat_started && instance_exists(_chief))
        {
            if (phase2_balls_ready() && abs(formation_offset_x) <= 0.1 && phase2_spread <= 0.1 && !_chief.spit_active)
                if (_chief.begin_overheat()) phase2_overheat_started = true;
        }
        return;
    }
    var t = phase2_retry ? min(_t, 17.99) : _t;
    var targeting = (t < 3 || (t >= 18 && t < 21));
    var dragging = (t >= 3 && t < 15) || (t >= 21 && t < 35);
    var spread = targeting || dragging;
    phase2_set_spread(spread ? phase2_extra_spacing : 0);
    var bounds = phase2_bounds();
    if (targeting)
    {
        // Both sweeps prepare at the elevator centre, not the player.
        formation_target_x = 0;
    }
    else if (dragging)
    {
        var cycle = t < 15 ? 1 : 2;
        if (phase2_cycle != cycle)
        {
            if (phase2_drop())
            {
                phase2_cycle = cycle;
                if (cycle == 2) phase2_second_started = false;
                phase2_sweep_direction = formation_offset_x > (bounds[0] + bounds[1]) * 0.5 ? -1 : 1;
            }
        }
        if (phase2_cycle == cycle && t >= (cycle == 1 ? 4 : 22))
        {
                bounds = phase2_first_bounds(bounds);
                // Capture the formation after the simultaneous drop.
                if (cycle == 1 && !phase2_first_started)
                {
                    phase2_first_started = true;
                    phase2_first_start_x = formation_offset_x;
                }

                if (cycle == 2 && !phase2_second_started)
                {
                    phase2_second_started = true;
                    phase2_second_start_x = formation_offset_x;
                }
                var sweep_t = t - (cycle == 2 ? 18 : 0);
                // One deliberate left -> right -> centre traversal.
                // A small oscillation is superimposed on each leg.
                var leg_start;
                var leg_end;
                var leg_from;
                var leg_to;
                var middle = clamp(0, bounds[0], bounds[1]);

                if (sweep_t < phase2_first_left_time)
                {
                    leg_start = 4;
                    leg_end = phase2_first_left_time;
                    leg_from = cycle == 1 ? phase2_first_start_x : phase2_second_start_x;
                    leg_to = bounds[0];
                }
                else if (sweep_t < phase2_first_right_time)
                {
                    leg_start = phase2_first_left_time;
                    leg_end = phase2_first_right_time;
                    leg_from = bounds[0];
                    leg_to = bounds[1];
                }
                else
                {
                    leg_start = phase2_first_right_time;
                    leg_end = phase2_first_centre_time;
                    leg_from = bounds[1];
                    leg_to = middle;
                }

                // Slight look-ahead compensates for carriage acceleration.
                var u = clamp((sweep_t - leg_start + 0.20) / max(0.01, leg_end - leg_start), 0, 1);
                var sway = sin((sweep_t - leg_start) * 2 * pi / max(0.01, phase2_first_sway_seconds))
                    * phase2_first_sway_pixels * sin(pi * u);
                formation_target_x = clamp(lerp(leg_from, leg_to, u) + sway, bounds[0], bounds[1]);
        }
    }
    else
    {
        phase2_retract();
        formation_target_x = 0;
    }
    if (t >= 22 && t < 35 && instance_exists(_chief))
    {
        if (phase2_barrage_index < array_length(phase2_barrage_times))
        {
            if (t >= phase2_barrage_times[phase2_barrage_index] && _chief.begin_spit_attack(1)) phase2_barrage_index++;
        }
    }
    if (t >= 38 && !phase2_overheat_started && instance_exists(_chief))
    {
        if (phase2_balls_ready() && abs(formation_offset_x) <= 0.1 && phase2_spread <= 0.1 && !_chief.spit_active)
        {
            if (_chief.begin_overheat()) phase2_overheat_started = true;
        }
    }
};



// ====================================================
// PHASE 3 — MASS DEMOLITION
// ====================================================
phase3_entry_speed = 2;
phase3_exit_speed = 2.3;
phase3_return_speed = 2.8;
phase3_return_seconds = 50;
phase3_right_warning_time = 8;
phase3_first_warning_time = 15;
phase3_second_warning_time = 22;
phase3_alternate_warning_time = 29;
phase3_flicker_time = 36;
phase3_travel_light_time = 39;
phase3_lock_time = 44;
phase3_overheat_prep_time = 53;
phase3_edge_extra = 24;
phase3_lane_overlap = -14;
phase3_second_max_distance = 3;
phase3_final_warning_seconds = 3.0;
phase3_started = false;
phase3_returning = false;
phase3_original_cars = [];
phase3_original_offsets = [];
phase3_extra_cars = [];
phase3_extra_balls = [];
phase3_lane_cars = [];
phase3_lane_targets = [];
phase3_departure_targets = [];

phase3_destroy_extras = function()
{
    for (var i = 0; i < array_length(phase3_extra_cars); i++)
    {
        var car = phase3_extra_cars[i];
        if (instance_exists(car))
        {
            if (instance_exists(car.chain))
            {
                with (car.chain) instance_destroy();
            }
            with (car) instance_destroy();
        }
    }
    for (var i = 0; i < array_length(phase3_extra_balls); i++)
    {
        var ball = phase3_extra_balls[i];
        if (instance_exists(ball)) with (ball) instance_destroy();
    }
    phase3_extra_cars = [];
    phase3_extra_balls = [];
};

reset_phase3 = function()
{
    phase3_destroy_extras();
    for (var i = 0; i < array_length(phase3_original_cars); i++)
    {
        var car = phase3_original_cars[i];
        if (instance_exists(car))
        {
            car.elevator_offset_x = phase3_original_offsets[i];
            car.phase3_straight = false;
            car.set_release_warning(false);
        }
    }
    phase3_original_cars = [];
    phase3_original_offsets = [];
    phase3_lane_cars = [];
    phase3_lane_targets = [];
    phase3_departure_targets = [];
    phase3_started = false;
    phase3_returning = false;
    phase3_wave = 0;
    phase3_safe = -1;
    phase3_previous_safe = -1;
    phase3_light_tick = -1;
    phase3_next_hop = phase3_travel_light_time;
    phase3_direction = 1;
    phase3_overheat_started = false;
    phase3_retry = false;
    phase3_retry_frame = 0;
};

phase3_begin = function(_chief)
{
    var left_ball = find_demolition_ball(0);
    var right_ball = find_demolition_ball(1);
    if (!instance_exists(left_ball) || !instance_exists(right_ball) || !instance_exists(_chief)) return false;
    if (!instance_exists(left_ball.carriage) || !instance_exists(right_ball.carriage) || !instance_exists(_chief.carriage)) return false;
    if (!left_ball.slam_complete || !right_ball.slam_complete) return false;
    if (left_ball.carriage.elevator_offset_x > right_ball.carriage.elevator_offset_x)
    {
        var swap = left_ball;
        left_ball = right_ball;
        right_ball = swap;
    }
    var template = left_ball.carriage;

	// Match the original demolition ball's drawing
	// order to the additional Phase 3 assemblies.

	left_ball.depth = template.depth - 10;

	if (instance_exists(template.chain))
	{
		template.chain.depth = template.depth - 5;
	}
    var centre = (platform.bbox_left + platform.bbox_right) * 0.5;
    var edge_l = platform.bbox_left - phase3_edge_extra;
    var edge_r = platform.bbox_right + phase3_edge_extra;
    var mask_w = left_ball.bbox_right - left_ball.bbox_left + 1;
    var mask_centre_offset = (left_ball.bbox_left + left_ball.bbox_right) * 0.5 - left_ball.x - left_ball.ball_attach_offset_x;
    var span = edge_r - edge_l + 1;
    var pitch = max(1, mask_w - phase3_lane_overlap);
    var count = max(2, ceil((span - mask_w) / pitch) + 1);
    edge_l -= ((count - 1) * pitch + mask_w - span) * 0.5;
    if (pitch <= 0 || 2 * pitch - mask_w < 32)
    {
        show_debug_message("SCRAP CHIEF: Phase 3 spacing needs adjustment. Safe lane too narrow.");
        return false;
    }
    phase3_original_cars = [template, right_ball.carriage, _chief.carriage];
    for (var i = 0; i < 3; i++)
    {
        var car = phase3_original_cars[i];
        array_push(phase3_original_offsets, car.elevator_offset_x);
        car.set_release_warning(false);
    }
    formation_active = true;
    formation_offset_x = 0;
    formation_target_x = 0;
    formation_speed = 0;
    // Existing left ball becomes the rightmost lane; incoming balls never cross it.
    var offscreen_left = min(camera_get_view_x(cam) - centre - mask_w - 64, edge_l - centre - mask_w);
    for (var i = 0; i < count; i++)
    {
        var lane = edge_l + (mask_w - 1) * 0.5 + pitch * i - centre - mask_centre_offset;
        var car = template;
        if (i < count - 1)
        {
            var off = offscreen_left - (count - 2 - i) * max(pitch, sprite_get_width(spriteScrapChiefRailCarriage));
            var new_id = 100 + i;
            var ball = instance_create_depth(centre + off, template.y, left_ball.depth, oScrapChiefDemolitionBall, {
                ball_id: new_id, ball_gravity: left_ball.ball_gravity, ball_mass: left_ball.ball_mass,
                ball_bounce: left_ball.ball_bounce, ground_friction: left_ball.ground_friction, ground_inset_y: left_ball.ground_inset_y
            });
            car = instance_create_depth(centre + off - template.chain_offset_x, template.y, template.depth, oScrapChiefRailCarriage, {
                carriage_id: new_id, payload_type: 0, elevator_offset_x: off,
                starting_chain_length: template.starting_chain_length,
                chain_retract_speed: template.chain_retract_speed, chain_extend_speed: template.chain_extend_speed
            });
            array_push(phase3_extra_balls, ball);
            array_push(phase3_extra_cars, car);
            car.controller = id;
            ball.controller = id;
            car.activated = true;
            car.entrance_complete = true;
            car.visible = true;
            car.carriage_state = 3;
            car.create_attached_chain();

            // Keep the ball and chain in front of the carriage.
            ball.depth = car.depth - 10;
            if (instance_exists(car.chain))
            {
                car.chain.depth = car.depth - 5;
            }

            ball.active = true;
            ball.dangerous = false;
        }
        car.phase3_straight = true;
        car.set_release_warning(false);
        array_push(phase3_lane_cars, car);
        array_push(phase3_lane_targets, lane);
    }
    var offscreen_right = camera_get_view_x(cam) + view_w - centre + _chief.chief_width + 128;
    phase3_departure_targets = [offscreen_right + max(0, phase3_original_offsets[1] - phase3_original_offsets[2]), offscreen_right + max(0, phase3_original_offsets[2] - phase3_original_offsets[1])];
    phase3_started = true;
    show_debug_message("SCRAP CHIEF: Phase 3 lanes=" + string(count) + " pitch=" + string(pitch) + " safe width=" + string(2*pitch-mask_w));
    return true;
};

phase3_move_formation = function(_t, _chief)
{
    if (!phase3_started)
    {
        if (!phase3_begin(_chief)) return;
    }
    if (_t >= phase3_return_seconds)
    {
        phase3_returning = true;
        // Move extras left and restore original assemblies.
        var centre = (platform.bbox_left + platform.bbox_right) * 0.5;
        var gone = true;
        for (var i = 0; i < array_length(phase3_extra_cars); i++)
        {
            var car = phase3_extra_cars[i];
            if (!instance_exists(car)) continue;
            car.elevator_offset_x -= phase3_return_speed;
            if (car.x + sprite_get_width(spriteScrapChiefRailCarriage) + 128 >= camera_get_view_x(cam)) gone = false;
        }
        if (gone) phase3_destroy_extras();
        for (var i = 0; i < 3; i++)
        {
            var car = phase3_original_cars[i];
            if (!instance_exists(car)) continue;
            var target = phase3_original_offsets[i];
            car.elevator_offset_x += clamp(target - car.elevator_offset_x, -phase3_return_speed, phase3_return_speed);
            if (abs(target - car.elevator_offset_x) < 0.1) car.phase3_straight = false;
        }
        return;
    }
    for (var i = 0; i < 2; i++)
    {
        var car = phase3_original_cars[i+1];
        var target = phase3_departure_targets[i];
        car.elevator_offset_x += clamp(target - car.elevator_offset_x, -phase3_exit_speed, phase3_exit_speed);
    }
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
    {
        var car = phase3_lane_cars[i];
        var target = phase3_lane_targets[i];
        car.elevator_offset_x += clamp(target - car.elevator_offset_x, -phase3_entry_speed, phase3_entry_speed);
    }
};

// ====================================================
// PHASE 3 — ATTACK STATE
// ====================================================
phase3_wave = 0;
phase3_safe = -1;
phase3_previous_safe = -1;
phase3_light_tick = -1;
phase3_next_hop = phase3_travel_light_time;
phase3_direction = 1;
phase3_overheat_started = false;
phase3_retry = false;
phase3_retry_frame = 0;

phase3_lanes_ready = function()
{
    if (!phase3_started || phase3_returning) return false;
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
    {
        var car = phase3_lane_cars[i];
        if (!instance_exists(car) || !instance_exists(car.chain)) return false;
        var b = car.chain.payload;
        if (!instance_exists(b) || !b.active || !b.visible || !b.slam_complete) return false;
        if (abs(car.elevator_offset_x - phase3_lane_targets[i]) > 0.1) return false;
    }
    return true;
};

phase3_safe_candidates = function()
{
    var result = [];
    var l = platform.bbox_left + platform.surface_inset_left;
    var r = platform.bbox_right - platform.surface_inset_right;
    var n = array_length(phase3_lane_cars);
    for (var i = 0; i < n; i++)
    {
        var car = phase3_lane_cars[i];
        var b = car.chain.payload;
        var lo = l;
        var hi = r;
        if (i > 0) lo = max(lo, phase3_lane_cars[i-1].chain.payload.bbox_right + 1);
        if (i < n-1) hi = min(hi, phase3_lane_cars[i+1].chain.payload.bbox_left - 1);
        if (hi - lo >= 32 && b.bbox_bottom <= platform.surface_y - 46)
            array_push(result, i);
    }
    return result;
};

phase3_pick_safe = function()
{
    var choices = phase3_safe_candidates();
    var valid = [];
    for (var i = 0; i < array_length(choices); i++)
    {
        var lane = choices[i];
        if (lane <= 0 || lane >= array_length(phase3_lane_cars) - 1) continue;
        if (lane == phase3_previous_safe) continue;
        if (phase3_wave == 2 && abs(lane - phase3_previous_safe) > phase3_second_max_distance) continue;
        array_push(valid, lane);
    }
    if (array_length(valid) == 0) return -1;
    return valid[irandom(array_length(valid)-1)];
};

phase3_show_safe = function(_safe)
{
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
        if (instance_exists(phase3_lane_cars[i])) phase3_lane_cars[i].set_release_warning(i != _safe);
};

// Pattern 0: right half. Pattern 1: alternating, starting at the left.
// Lane array is ordered left to right. Warning true = falling (green).
phase3_pattern_falls = function(_lane, _pattern)
{
    if (_pattern == 0) return _lane >= ceil(array_length(phase3_lane_cars) * 0.5);
    return (_lane mod 2) == 0;
};

phase3_show_pattern = function(_pattern)
{
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
        if (instance_exists(phase3_lane_cars[i]))
            phase3_lane_cars[i].set_release_warning(phase3_pattern_falls(i, _pattern));
};

phase3_drop_pattern = function(_pattern)
{
    if (!phase3_lanes_ready()) return false;
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
    {
        if (!phase3_pattern_falls(i, _pattern)) continue;
        var b = phase3_lane_cars[i].chain.payload;
        b.begin_slam();
        b.begin_slam_descent();
    }
    return true;
};

phase3_drop = function()
{
    if (phase3_safe < 0 || !phase3_lanes_ready()) return false;
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
    {
        if (i == phase3_safe) continue;
        var b = phase3_lane_cars[i].chain.payload;
        b.begin_slam();
        b.begin_slam_descent();
    }
    phase3_previous_safe = phase3_safe;
    return true;
};

phase3_clear_lights = function()
{
    for (var i = 0; i < array_length(phase3_lane_cars); i++)
    {
        var car = phase3_lane_cars[i];
        if (instance_exists(car)) car.set_release_warning(false);
    }
};

phase3_return_ready = function()
{
    if (!phase3_returning || array_length(phase3_extra_cars) > 0) return false;
    for (var i = 0; i < array_length(phase3_original_cars); i++)
    {
        var car = phase3_original_cars[i];
        if (!instance_exists(car)) return false;
        if (abs(car.elevator_offset_x - phase3_original_offsets[i]) > 0.1) return false;
        if (abs(car.x - car.get_elevator_target()) > 2) return false;
    }
    return true;
};

update_phase3 = function(_t, _chief)
{
    // Stationary retry uses the first three slam patterns.
    var leaving = phase3_retry ? (phase3_wave == 4) : (_t >= phase3_return_seconds && phase3_wave == 6);
    if (leaving && !phase3_returning && !phase3_lanes_ready()) leaving = false;
    phase3_move_formation(leaving || phase3_returning ? phase3_return_seconds : min(_t, phase3_return_seconds - 0.01), _chief);
    if (!phase3_started) return;
    if (phase3_returning)
    {
        if ((phase3_retry || _t >= phase3_overheat_prep_time) && phase3_return_ready() && !phase3_overheat_started && instance_exists(_chief))
            if (_chief.begin_overheat()) phase3_overheat_started = true;
        return;
    }
    if (!phase3_lanes_ready()) return;
    // Opening pattern is shared by the main phase and retry.
    if (phase3_wave == 0 && _t >= phase3_right_warning_time)
    {
        phase3_show_pattern(0);
        phase3_warning_until = _t + 3;
        phase3_wave = 8;
    }
    else if (phase3_wave == 8 && _t >= phase3_warning_until)
    {
        if (phase3_drop_pattern(0)) phase3_wave = 9;
    }
    else if (phase3_wave == 9 && _t >= phase3_first_warning_time)
    {
        phase3_safe = phase3_pick_safe();
        if (phase3_safe < 0) return;
        phase3_show_safe(phase3_safe);
        phase3_wave = 1;
        phase3_warning_until = _t + 3;
    }
    else if (phase3_wave == 1 && _t >= phase3_warning_until)
    {
        if (phase3_drop()) phase3_wave = 2;
    }
    else if (phase3_wave == 2 && _t >= phase3_second_warning_time)
    {
        phase3_safe = phase3_pick_safe();
        if (phase3_safe < 0) return;
        phase3_show_safe(phase3_safe);
        phase3_wave = 3;
        phase3_warning_until = _t + 2.5;
    }
    else if (phase3_wave == 3 && _t >= phase3_warning_until)
    {
        if (phase3_drop()) phase3_wave = 4;
    }
    else if (phase3_wave == 4 && !phase3_retry && _t >= phase3_alternate_warning_time)
    {
        phase3_show_pattern(1);
        phase3_warning_until = _t + 3;
        phase3_wave = 10;
    }
    else if (phase3_wave == 10 && _t >= phase3_warning_until)
    {
        if (phase3_drop_pattern(1)) phase3_wave = 11;
    }
    else if (phase3_wave == 11 && _t >= phase3_flicker_time)
    {
        if (_t < phase3_travel_light_time)
        {
            var tick = floor((_t - phase3_flicker_time) * 12 / (1 + (_t - phase3_flicker_time) * 0.65));
            if (tick != phase3_light_tick)
            {
                phase3_light_tick = tick;
                for (var i = 0; i < array_length(phase3_lane_cars); i++)
                    phase3_lane_cars[i].set_release_warning(irandom(1) == 1);
            }
        }
        else
        {
            phase3_safe = phase3_pick_safe();
            if (phase3_safe < 0) return;
            phase3_direction = choose(-1, 1);
            phase3_next_hop = _t + 0.18;
            phase3_show_safe(phase3_safe);
            phase3_wave = 5;
        }
    }
    else if (phase3_wave == 5)
    {
        if (_t < phase3_lock_time && _t >= phase3_next_hop)
        {
            var choices = phase3_safe_candidates();
            var pos = -1;
            for (var i = 0; i < array_length(choices); i++) if (choices[i] == phase3_safe) pos = i;
            if (pos < 0) return;
            if (pos + phase3_direction < 0 || pos + phase3_direction >= array_length(choices)) phase3_direction *= -1;
            var next = clamp(pos + phase3_direction, 0, array_length(choices)-1);
            phase3_safe = choices[next];
            phase3_show_safe(phase3_safe);
            phase3_next_hop = _t + lerp(0.18, 0.65, clamp((_t-phase3_travel_light_time)/max(0.01, phase3_lock_time-phase3_travel_light_time),0,1));
        }
        if (_t >= phase3_lock_time)
        {
            // Lock the nearest valid interior lane, then give a full warning.
            var choices = phase3_safe_candidates();
            var last_lane = array_length(phase3_lane_cars) - 1;
            var nearest_lane = -1;
            var nearest_distance = 100000;
            for (var i = 0; i < array_length(choices); i++)
            {
                var lane = choices[i];
                if (lane <= 0 || lane >= last_lane || lane == phase3_previous_safe) continue;
                var lane_distance = abs(lane - phase3_safe);
                if (lane_distance < nearest_distance)
                {
                    nearest_lane = lane;
                    nearest_distance = lane_distance;
                }
            }
            if (nearest_lane < 0) return;
            phase3_safe = nearest_lane;
            phase3_show_safe(phase3_safe);
            phase3_warning_until = _t + phase3_final_warning_seconds;
            phase3_wave = 7;
        }
    }
    else if (phase3_wave == 7 && _t >= phase3_warning_until)
    {
        if (phase3_drop()) phase3_wave = 6;
    }
};

// FINAL PHASE — continuous gnashing pursuit
final_cars = [];
final_offsets = [];
final_started = false;
final_overheat = false;
final_stage = 0;
final_timer = 0;
final_home_length = 0;
final_home_offset = 0;
final_depart_speed = 6;
final_track_speed = 2.4;
final_anticipation = 2;
final_swing_seconds = 10;
final_dive_warning = 0.65;
final_pursuit_seconds = 4;
final_second_swing_seconds = 9;
final_swing_accel = 0.32;
final_swing_speed = 5.5;
final_swing_reach = 105;
final_extra_reach = 150;
final_drop_gravity = 0.85;
final_drop_speed = 12;
final_hop_speed = 3.8;
final_hop_up = 6.5;
final_hop_gravity = 0.85;
final_hop_pause = 0.42;
final_retract_speed = 7;
final_refuge = 48;
final_mouth_half_w = 24;
final_mouth_half_h = 20;
final_ball_lethal = true;
final_ball_gravity = 0.65;
final_dir = -1;
final_motion_frame = 0;
final_vx = 0;
final_vy = 0;
final_pause = 0;
final_pull_speed = 0;
final_retracted = false;
final_target_x = 0;
final_animation_speed = 1;
final_finish_grace_seconds = 5;
final_finish_wait = 0;
// Final rampage tuning (seconds and pixels).
final_rest_seconds = 3;
final_big_hops = 6;
final_jump_route = [1, 0, -1, -0.5, 0.5, 0];
final_jump_start = 0;
final_jump_frame = 0;
final_jump_frames = 1;
final_jump_height = 135;
final_depart_sides = [];
final_big_height = 135;
final_big_pause = 0.55;
final_big_gravity = 0.48;
final_hops_done = 0;
final_hop_target = 0;
final_stage_frame = 0;
final_enter = function(_stage, _seconds)
{
    final_stage = _stage;
    final_stage_frame = 0;
    final_timer = round(_seconds * room_speed);
};

update_final = function(_chief)
{
    if (!instance_exists(_chief)) return;
    if (!instance_exists(_chief.chain) || !instance_exists(_chief.carriage)) return;
    var car = _chief.carriage;
    var ch = _chief.chain;
    var centre = (platform.bbox_left + platform.bbox_right) * 0.5;
    if (!final_started)
    {
        final_cars = [];
        final_offsets = [];
        final_depart_sides = [];
        with (oScrapChiefRailCarriage)
        {
            array_push(other.final_cars, id);
            array_push(other.final_offsets, elevator_offset_x);
            array_push(other.final_depart_sides, sign(attachment_x - centre));
        }
        final_started = true;
        final_overheat = false;
        final_stage = 0;
        final_dir = -1;
        final_vx = 0; final_vy = 0;
        final_pause = 0; final_pull_speed = 0;
        final_retracted = false;
        final_target_x = centre;
        final_animation_speed = 0.8;
        final_finish_wait = 0;
        final_motion_frame = 0;
        final_enter(2, final_dive_warning);
        car.set_release_warning(true);
        _chief.grounded = false;
        final_hops_done = 0;
        final_vx = 0.65;
        final_home_length = ch.target_length;
        final_home_offset = car.elevator_offset_x;
        formation_offset_x = 0;
        formation_target_x = 0;
        formation_speed = 0;
        formation_active = false;
        with (oScrapChiefDemolitionBall)
        {
            dangerous = false;
        }
        _chief.chief_state = 13;
        _chief.set_chief_animation(spriteScrapChiefFinalPhaseLoop);
    }
    // Move complete assemblies outward. Hide only after all parts clear view.
    // Keep original instances for the existing checkpoint reset.
    var view_l = camera_get_view_x(view_camera[0]);
    var view_r = view_l + camera_get_view_width(view_camera[0]);
    for (var i = 0; i < array_length(final_cars); i++)
    {
        var rail = final_cars[i];
        if (!instance_exists(rail) || rail.payload_type != 0 || !rail.visible) continue;
        var side = final_depart_sides[i];
        if (side == 0) side = rail.carriage_id == 0 ? -1 : 1;
        rail.elevator_offset_x += side * final_depart_speed;
        rail.set_release_warning(false);
        var clear = side < 0 ? rail.attachment_x < view_l - 400 : rail.attachment_x > view_r + 400;
        if (clear)
        {
            rail.visible = false;
            if (instance_exists(rail.chain))
            {
                var ball = rail.chain.payload;
                if (instance_exists(ball)) { ball.visible = false; ball.active = false; ball.dangerous = false; }
            }
        }
    }
    if (final_overheat)
    {
        if (_chief.overheat_complete && !_chief.overheat_active)
        {
            if (_chief.overheat_hit_success) set_state(10);
            else
            {
                // Replay the same final choreography, keeping the original
                // carriage offsets for checkpoint reset and balls offscreen.
                final_overheat = false;
                final_dir = -1;
                final_vx = 0.65;
                final_vy = 0;
                final_pause = 0;
                final_pull_speed = 0;
                final_retracted = false;
                final_target_x = centre;
                final_animation_speed = 0.8;
                final_finish_wait = 0;
                final_motion_frame = 0;
                final_hops_done = 0;
                final_jump_frame = 0;
                final_enter(2, final_dive_warning);
                car.set_release_warning(true);
                _chief.grounded = false;
                _chief.chief_state = 13;
                _chief.set_chief_animation(spriteScrapChiefFinalPhaseLoop);
            }
        }
        return;
    }
    var player = instance_find(oPlayer, 0);
    var px = centre;
    if (instance_exists(player)) px = (player.bbox_left + player.bbox_right) * 0.5;
    final_stage_frame++;
    final_timer = max(0, final_timer - 1);
    var t = final_stage_frame / room_speed;
    switch (final_stage)
    {
        case 2: // Warning, then central drop.
            final_animation_speed = 0.6;
            if (final_timer <= 0 && _chief.grounded)
            {
                final_dir = px < centre ? -1 : 1;
                final_hops_done = 0;
                final_pause = round(0.35*room_speed);
                final_enter(3, 4);
            }
            break;
        case 3: // Part 3: committed short hops.
            if (final_hops_done >= 3 || (final_timer <= 0 && _chief.grounded))
            {
                final_pull_speed = 0;
                final_retracted = false;
                car.set_release_warning(false);
                final_enter(4, 0);
            }
            break;
        case 4: // Leash pulls him back.
            if (final_retracted)
            {
                final_vy = 0;
                car.set_release_warning(true);
                final_enter(8, 0.35);
            }
            break;
        case 8:
            if (final_timer <= 0 && _chief.grounded)
            {
                final_hops_done = 0;
                final_pause = round(final_big_pause*room_speed);
                final_jump_frame = 0;
                final_enter(9, 0);
            }
            break;
        case 9: // Part 5: large cross-arena pounces.
            if (final_hops_done >= final_big_hops && _chief.grounded)
                final_enter(10, 1.0);
            break;
        case 10: // Grounded failure; use existing impact/vulnerability.
            final_animation_speed = max(0, 0.6*(1-t));
            if (final_timer <= 0)
            {
                ch.target_length = final_home_length;
                _chief.chief_state = 5;
                if (_chief.begin_overheat())
                {
                    ch.target_length = ch.chain_length;
                    _chief.chief_state = 8;
                    _chief.overheat_impact();
                    final_overheat = true;
                }
                else _chief.chief_state = 13;
            }
            break;
    }
};
