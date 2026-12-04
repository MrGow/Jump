/// oScrapChiefController — Step

// ====================================================
// FREEZE
// ====================================================

if (scr_game_frozen())
{
    platform_move_x = 0;
    exit;
}


// ====================================================
// PLATFORM SAFETY
// ====================================================

if (!instance_exists(platform))
{
    platform = instance_find(oScrapChiefElevator, 0);
}

if (!instance_exists(platform))
{
    platform_move_x = 0;
    exit;
}


// ====================================================
// WAITING
// ====================================================

if (elevator_state == 0)
{
    platform_move_x = 0;

    reset_phase1_attacks();
    reset_phase1_spitting();
    reset_phase2();
    reset_phase3();

    exit;
}


// ====================================================
// SEQUENCE COMPLETE
// ====================================================

if (elevator_state == 11)
{
    platform_move_x = 0;
    exit;
}


// ====================================================
// TIMERS
// ====================================================

total_timer++;

// Victory has its own clock; docking ends by distance, not a deadline.
if (elevator_state == 10)
{
    victory_elapsed_frames++;

    var pause_frames = max(0, round(victory_pause_seconds * room_speed));
    var accel_frames = max(1, round(victory_acceleration_seconds * room_speed));
    var moving_frames = victory_elapsed_frames - pause_frames;

    if (moving_frames <= 0)
    {
        platform_move_x = 0;
        current_speed = 0;
        target_speed = 0;
        exit;
    }

    if (moving_frames == 1)
    {
        platform.jolt_strength = engage_jolt_strength;
        platform.jolt_timer = engage_jolt_frames;
    }

    var u = clamp(moving_frames / accel_frames, 0, 1);
    target_speed = base_speed;
    current_speed = base_speed * u * u * (3 - 2 * u);

    var remaining = max(0, end_platform_x - platform.x);
    platform_move_x = min(current_speed, remaining);
    state_timer = ceil(remaining / max(0.001, base_speed));

    if (remaining <= 0.001)
    {
        platform_move_x = 0;
        current_speed = 0;
        target_speed = 0;
        sequence_complete = true;
        set_state(11);
    }
    exit;
}

state_timer = max(0, state_timer - 1);


// ====================================================
// ELEVATOR MOVEMENT
// ====================================================

var should_move =
    elevator_state == 2 ||
    elevator_state == 3 ||
    elevator_state == 5 ||
    elevator_state == 7;

if (should_move)
{
    target_speed = base_speed;
    current_speed = base_speed;

    var remaining = end_platform_x - platform.x;

    platform_move_x = min(
        current_speed,
        max(0, remaining)
    );
}
else
{
    target_speed = 0;
    current_speed = 0;
    platform_move_x = 0;
}


// ====================================================
// STARTUP JOLT
// ====================================================

if (elevator_state == 1 && state_timer <= 0)
{
    platform.jolt_strength = engage_jolt_strength;
    platform.jolt_timer = engage_jolt_frames;
}


// ====================================================
// FIND SCRAP CHIEF
// ====================================================

var chief = instance_find(oScrapChief, 0);


// ====================================================
// CINEMATIC INTRODUCTION
// ====================================================

if (!intro_cinematic_complete)
{
    if (instance_exists(chief) && chief.intro_roar_complete)
    {
        var frames = max(1, round(intro_bar_out_seconds * room_speed));
        intro_bar_progress = max(0, intro_bar_progress - 1 / frames);
        if (intro_bar_progress <= 0.000001)
        {
            intro_bar_progress = 0;
            intro_cinematic_complete = true;
        }
    }
    else
    {
        var frames = max(1, round(intro_bar_in_seconds * room_speed));
        intro_bar_progress = min(1, intro_bar_progress + 1 / frames);
    }
}


// ====================================================
// PHASE 1
// ====================================================

if (elevator_state == 3 && boss_active)
{
    if (intro_cinematic_complete)
    {
        update_phase1_attacks();
        update_phase1_spitting();
    }

    var phase_elapsed =
        (get_state_frames(3) - state_timer) /
        room_speed;

    if (
        phase_elapsed >= phase1_overheat_prep_seconds &&
        phase1_demolition_complete &&
        phase1_spitting_complete &&
        !phase1_overheat_started &&
        instance_exists(chief)
    )
    {
        if (chief.begin_overheat())
        {
            phase1_overheat_started = true;

            show_debug_message(
                "SCRAP CHIEF: Phase 1 overheat preparation."
            );
        }
    }
}


// ====================================================
// PHASE 2
// ====================================================

if (elevator_state == 5 && boss_active)
{
    update_phase2(
        (get_state_frames(5) - state_timer) /
        room_speed,
        chief
    );
}


// ====================================================
// PHASE 2 — STATIONARY RETRY
// ====================================================

if (elevator_state == 6 && phase2_retry)
{
    phase2_retry_frame++;

    update_phase2(
        phase2_retry_frame / room_speed,
        chief
    );

    if (phase2_retry_frame >= 18 * room_speed &&
        phase2_balls_ready() && abs(formation_offset_x) <= 0.1 &&
        abs(formation_speed) <= 0.1 && phase2_spread <= 0.1)
    {
        phase2_retry = false;
    }
}


// ====================================================
// PHASE 3 — MASS DEMOLITION
// ====================================================

if (elevator_state == 7 && boss_active)
{
    phase3_stop_frame = 0;

    update_phase3(
        (get_state_frames(7) - state_timer) /
        room_speed,
        chief
    );
}


// ====================================================
// PHASE 3 — STATIONARY RETRY
// ====================================================

if (elevator_state == 8 && phase3_retry)
{
    phase3_retry_frame++;

    update_phase3(
        phase3_retry_frame / room_speed,
        chief
    );
}


// ====================================================
// SHARED CARRIAGE FORMATION
// ====================================================

if (elevator_state == 9)
{
    update_final(chief);
    exit;
}

if (formation_active)
{
    update_formation();
}


// ====================================================
// OVERHEAT 1
// ====================================================

if (elevator_state == 4)
{
    if (!boss_active || !instance_exists(chief))
    {
        exit;
    }

    if (phase1_overheat_started)
    {
        if (
            chief.overheat_complete &&
            !chief.overheat_active
        )
        {
            if (chief.overheat_hit_success)
            {
                show_debug_message(
                    "SCRAP CHIEF: Eye hit confirmed. Starting Phase 2."
                );

                set_state(5);
            }
            else
            {
                phase1_overheat_started = false;

                phase1_overheat_retry_timer = max(
                    1,
                    round(
                        phase1_overheat_retry_seconds *
                        room_speed
                    )
                );

                show_debug_message(
                    "SCRAP CHIEF: Eye missed. Retrying overheat."
                );
            }
        }

        exit;
    }

    if (instance_exists(phase1_attacking_ball))
    {
        if (!phase1_attacking_ball.slam_complete)
        {
            exit;
        }
    }

    if (
        abs(formation_offset_x) > 0.1 ||
        abs(formation_speed) > 0.1
    )
    {
        exit;
    }

    if (chief.spit_active)
    {
        exit;
    }

    if (phase1_overheat_retry_timer > 0)
    {
        phase1_overheat_retry_timer--;
        exit;
    }

    if (chief.begin_overheat())
    {
        phase1_overheat_started = true;
    }

    exit;
}


// ====================================================
// OVERHEAT 2
// ====================================================

if (elevator_state == 6)
{
    if (
        !boss_active ||
        !instance_exists(chief) ||
        phase2_retry
    )
    {
        exit;
    }

    if (phase2_overheat_started)
    {
        if (
            chief.overheat_complete &&
            !chief.overheat_active
        )
        {
            if (chief.overheat_hit_success)
            {
                reset_phase2();
                reset_phase3();

                set_state(7);

                show_debug_message(
                    "SCRAP CHIEF: Phase 2 eye hit. Starting Phase 3."
                );
            }
            else
            {
                phase2_overheat_started = false;

                phase2_retry = true;
                phase2_retry_frame = 0;

                phase2_cycle = 0;
                phase2_barrage_index = 0;
                phase2_first_started = false;
                phase2_first_start_x = 0;
                phase2_second_started = false;
                phase2_second_start_x = 0;
            }
        }

        exit;
    }

    phase2_retract();
    phase2_set_spread(0);

    formation_target_x = 0;

    if (
        phase2_balls_ready() &&
        abs(formation_offset_x) <= 0.1 &&
        abs(formation_speed) <= 0.1 &&
        phase2_spread <= 0.1 &&
        !chief.spit_active
    )
    {
        if (chief.begin_overheat())
        {
            phase2_overheat_started = true;
        }
    }

    exit;
}


// ====================================================
// OVERHEAT 3
// ====================================================

if (elevator_state == 8)
{
    if (!boss_active || !instance_exists(chief))
    {
        exit;
    }


    // --------------------------------------------
    // Wait for Phase 3 to finish.
    //
    // If the formation is running slightly late,
    // allow it to finish with the elevator stopped.
    // --------------------------------------------

    if (!phase3_overheat_started)
    {
        if (!phase3_retry)
        {
            phase3_stop_frame++;

            update_phase3(
                phase3_seconds +
                phase3_stop_frame / room_speed,
                chief
            );
        }

        exit;
    }


    // --------------------------------------------
    // Wait for the overheat cycle to finish.
    // --------------------------------------------

    if (
        chief.overheat_complete &&
        !chief.overheat_active
    )
    {
        if (chief.overheat_hit_success)
        {
            reset_phase3();

            show_debug_message(
                "SCRAP CHIEF: Phase 3 eye hit. Starting final phase."
            );

            set_state(9);
        }
        else
        {
            reset_phase3();

            phase3_retry = true;
            phase3_retry_frame = 0;

            show_debug_message(
                "SCRAP CHIEF: Eye missed. Retrying mass demolition."
            );
        }
    }

    exit;
}


// ====================================================
// TIMED STATE TRANSITIONS
// ====================================================

if (state_timer <= 0)
{
    if (elevator_state < 10)
    {
        // ========================================
        // PHASE 1 CLEANUP
        // ========================================

        if (elevator_state == 3)
        {
            formation_target_x = 0;

            if (!phase1_demolition_complete)
            {
                show_debug_message(
                    "SCRAP CHIEF: WARNING - Phase 1 ended before demolition routine completed."
                );
            }

            if (instance_exists(phase1_attacking_ball))
            {
                if (
                    phase1_attacking_ball.slam_state != 0 &&
                    phase1_attacking_ball.slam_state != 4
                )
                {
                    phase1_attacking_ball.begin_slam_retraction();
                }
            }

            if (!phase1_spitting_complete)
            {
                show_debug_message(
                    "SCRAP CHIEF: WARNING - Phase 1 ended before spitting routine completed."
                );
            }
        }


        // ========================================
        // PHASE 2 CLEANUP
        // ========================================

        if (elevator_state == 5)
        {
            phase2_retract();

            formation_target_x = 0;
        }


        // ========================================
        // ADVANCE STATE
        // ========================================

        set_state(elevator_state + 1);
    }


}
