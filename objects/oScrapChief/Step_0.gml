/// oScrapChief — Step

// ====================================================
// FREEZE
// ====================================================

if (scr_game_frozen())
{
    exit;
}


// ====================================================
// EYE FLASH
// ====================================================

if (eye_flash_timer > 0)
{
    eye_flash_timer--;
}


// ====================================================
// DEATH — KEEP BODY ON ELEVATOR WITHOUT A CHAIN
// ====================================================
if (chief_state == 14)
{
    active = false;
    dangerous = false;
    visible = true;
    if (instance_exists(controller) && instance_exists(controller.platform))
    {
        var p = controller.platform;
        x = p.x + death_offset_x;
        y = p.y + death_offset_y;
    }
    if (!death_animation_complete)
    {
        death_animation_complete = advance_chief_animation(death_animation_speed, false);
    }
    exit;
}

// ====================================================
// ATTACHMENT SAFETY
// ====================================================

if (!instance_exists(carriage) || !instance_exists(chain))
{
    active = false;
    visible = false;
    chain_attached = false;

    exit;
}

visible = carriage.visible;
active = visible;

if (!visible)
{
    exit;
}


// ====================================================
// LETHAL OVERHEAT DROP
//
// Reuse the existing eye hitbox during the fall
// and ground impact animations.
//
// Once vulnerable, the normal eye hit logic takes over.
// ====================================================

if (chief_state == 8 || chief_state == 9)
{
    var p = instance_find(oPlayer, 0);

    if (instance_exists(p))
    {
        if (p.state != "dead")
        {
            var eye_x = get_eye_x();
            var eye_y = get_eye_y();

            var eye_hit =
                p.bbox_right >= eye_x - eye_half_w &&
                p.bbox_left <= eye_x + eye_half_w &&
                p.bbox_bottom >= eye_y - eye_half_h &&
                p.bbox_top <= eye_y + eye_half_h;

            if (eye_hit)
            {
                with (p)
                {
                    scr_player_died(
                        undefined,
                        false,
                        undefined,
                        undefined,
                        "crush",
                        false
                    );
                }

                exit;
            }
        }
    }
}


// ====================================================
// DEBUG ATTACK CONTROLS
// ====================================================

if (
    spit_test_enabled &&
    keyboard_check_pressed(ord("O"))
)
{
    begin_spit_attack(0);
}

if (
    overheat_test_enabled &&
    keyboard_check_pressed(ord("I"))
)
{
    if (overheat_vulnerable)
    {
        begin_overheat_recovery(true);
    }
    else
    {
        begin_overheat();
    }
}


// ====================================================
// CHIEF STATE MACHINE
// ====================================================

switch (chief_state)
{
    // ================================================
    // 0 — ENTRANCE IDLE
    // ================================================

    case 0:

        advance_chief_animation(
            idle_animation_speed,
            true
        );

        if (carriage.entrance_complete)
        {
            begin_intro_roar();
        }

        break;


    // ================================================
    // 1 — ROAR ANTICIPATION
    // ================================================

    case 1:

        advance_chief_animation(
            idle_animation_speed,
            true
        );

        if (intro_roar_timer > 0)
        {
            intro_roar_timer--;
        }

        if (intro_roar_timer <= 0)
        {
            begin_roar_start();
        }

        break;


    // ================================================
    // 2 — ROAR START
    // ================================================

    case 2:

        if (
            advance_chief_animation(
                roar_animation_speed,
                false
            )
        )
        {
            begin_roar_loop();
        }

        break;


        // ================================================
		// 3 — ROAR LOOP
		// ================================================

		case 3:

			// Sustained screen shake throughout the roar.
			global.shake_mag = roar_shake_strength;

			global.shake_time = max(
				global.shake_time,
				roar_shake_frames
			);

			advance_chief_animation(
				roar_animation_speed,
				true
			);

			var _fx_advance = get_animation_advance(
				roar_fx_sprite,
				roar_fx_animation_speed
			);

			var _fx_count = max(
				1,
				sprite_get_number(roar_fx_sprite)
			);

			roar_fx_frame += _fx_advance;

			roar_fx_frame =
				roar_fx_frame mod _fx_count;

			intro_roar_timer--;

			if (intro_roar_timer <= 0)
			{
				begin_roar_end();
			}

			break;


    // ================================================
    // 4 — ROAR END
    // ================================================

    case 4:

        if (
            advance_chief_animation(
                roar_animation_speed,
                false
            )
        )
        {
            finish_intro_roar();
        }

        break;


    // ================================================
    // 5 — COMBAT IDLE
    // ================================================

    case 5:

        advance_chief_animation(
            idle_animation_speed,
            true
        );

        if (!intro_roar_complete)
        {
            if (intro_roar_timer > 0)
            {
                intro_roar_timer--;
            }

            if (intro_roar_timer <= 0)
            {
                intro_roar_complete = true;
            }
        }

        break;


    // ================================================
    // 6 — SPIT ATTACK
    // ================================================

    case 6:

        var _spit_finished =
            advance_chief_animation(
                spit_animation_speed,
                false
            );

        var _release_frame = clamp(
            floor(spit_release_frame),
            0,
            sprite_get_number(spriteScrapChiefSpit) - 1
        );


        // --------------------------------------------
        // BARRAGE SPIT
        // --------------------------------------------

        if (spit_mode == 1)
        {
            if (barrage_timer > 0)
            {
                barrage_timer--;
            }

            if (
                animation_frame >= _release_frame &&
                barrage_released < barrage_count &&
                barrage_timer <= 0
            )
            {
                release_barrage_piece();
            }

            if (
                _spit_finished &&
                barrage_released >= barrage_count
            )
            {
                finish_spit_attack();
            }
        }


        // --------------------------------------------
        // STANDARD AIMED SPIT
        // --------------------------------------------

        else
        {
            if (
                !spit_released &&
                animation_frame >= _release_frame
            )
            {
                release_spit_projectile();
            }

            if (_spit_finished)
            {
                finish_spit_attack();
            }
        }

        break;


    // ================================================
    // 7 — OVERHEAT PREPARATION
    //
    // Complete the animation, then wait for the
    // elevator to stop before dropping.
    //
    // Applies to Phases 1, 2 and 3.
    // ================================================

    case 7:

        var _overheat_finished =
            advance_chief_animation(
                overheat_animation_speed,
                false
            );

        if (_overheat_finished)
        {
            var _allow_drop = true;

            if (instance_exists(controller))
            {
                // ------------------------------------
                // PHASE 1 OVERHEAT
                // ------------------------------------

                var _phase1 =
                    controller.phase1_overheat_started &&
                    (
                        controller.elevator_state == 3 ||
                        controller.elevator_state == 4
                    );


                // ------------------------------------
                // PHASE 2 OVERHEAT
                // ------------------------------------

                var _phase2 =
                    controller.phase2_overheat_started &&
                    (
                        controller.elevator_state == 5 ||
                        controller.elevator_state == 6
                    );


                // ------------------------------------
                // PHASE 3 OVERHEAT
                // ------------------------------------

                var _phase3 =
                    controller.phase3_overheat_started &&
                    (
                        controller.elevator_state == 7 ||
                        controller.elevator_state == 8
                    );


                // ------------------------------------
                // WAIT FOR ELEVATOR TO STOP
                // ------------------------------------

                if (_phase1 || _phase2 || _phase3)
                {
                    _allow_drop = false;

                    if (
                        (
                            controller.elevator_state == 4 ||
                            controller.elevator_state == 6 ||
                            controller.elevator_state == 8
                        ) &&
                        instance_exists(controller.platform)
                    )
                    {
                        _allow_drop =
                            abs(controller.platform.dx) <= 0.001 &&
                            abs(controller.platform_move_x) <= 0.001;
                    }
                }
            }


            // ----------------------------------------
            // RELEASE CHIEF
            // ----------------------------------------

            if (_allow_drop)
            {
                begin_overheat_drop();
            }
        }

        break;


    // ================================================
    // 8 — OVERHEAT FALLING
    // ================================================

    case 8:

        image_index =
            sprite_get_number(sprite_index) - 1;

        break;


    // ================================================
    // 9 — OVERHEAT GROUND IMPACT
    // ================================================

    case 9:

        if (
            advance_chief_animation(
                overheat_animation_speed,
                false
            )
        )
        {
            begin_overheat_vulnerability();
        }

        break;


    // ================================================
    // 10 — OVERHEAT VULNERABILITY
    // ================================================

    case 10:

        advance_chief_animation(
            overheat_animation_speed,
            true
        );

        if (check_eye_hit())
        {
            break;
        }

        // First eye hit is a discovery/tutorial window: no timeout.
        if (instance_exists(controller) && controller.elevator_state == 4)
        {
            break;
        }

        if (overheat_timer > 0)
        {
            overheat_timer--;
        }

        if (overheat_timer <= 0)
        {
            begin_overheat_recovery(false);
        }

        break;


    // ================================================
    // 11 — OVERHEAT RECOVERY
    // ================================================

    case 11:

        if (
            advance_chief_animation(
                overheat_animation_speed,
                false
            )
        )
        {
            begin_overheat_retraction();
        }

        break;


    // ================================================
    // 12 — OVERHEAT RETRACTION
    // ================================================

    case 12:

        image_index =
            sprite_get_number(sprite_index) - 1;

        if (
            abs(
                chain.chain_length -
                overheat_original_length
            ) <= 0.1 &&
            !grounded
        )
        {
            finish_overheat();
        }

        break;


    // ================================================
    // 13 — FINAL PHASE GNASHING
    //
    // Continuously play the final phase animation
    // during anticipation, tracking, lunging,
    // ground contact and retraction.
    //
    // Movement is handled by the controller.
    // ================================================

    case 13:

        advance_chief_animation(
            instance_exists(controller) ? controller.final_animation_speed : 1.0,
            true
        );

        break;
}