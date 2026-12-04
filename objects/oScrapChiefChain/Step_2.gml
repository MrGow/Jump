/// oScrapChiefChain — End Step

// ====================================================
// SAFETY
// ====================================================

if (!initialized)
{
    exit;
}

// Detached chain: free hanging Verlet rope, no payload or collision.
if (variable_instance_exists(id, "death_hanging") && death_hanging)
{
    if (!instance_exists(carriage)) { instance_destroy(); exit; }
    if (scr_game_frozen()) exit;
    var ax = carriage.attachment_x;
    var ay = carriage.attachment_y;
    var rest = chain_length / max(1, segment_count);
    for (var j = 1; j <= segment_count; j++)
    {
        var px = point_x[j];
        var py = point_y[j];
        point_x[j] += (px - previous_x[j]) * 0.97;
        point_y[j] += (py - previous_y[j]) * 0.97 + 0.30;
        previous_x[j] = px;
        previous_y[j] = py;
    }
    for (var k = 0; k < 24; k++)
    {
        point_x[0] = ax;
        point_y[0] = ay;
        for (var j = 0; j < segment_count; j++)
        {
            var vx = point_x[j+1] - point_x[j];
            var vy = point_y[j+1] - point_y[j];
            var d = max(0.001, sqrt(vx*vx + vy*vy));
            var correction = (d-rest)/d;
            var weight = j == 0 ? 0 : 0.5;
            point_x[j] += vx*correction*weight;
            point_y[j] += vy*correction*weight;
            point_x[j+1] -= vx*correction*(1-weight);
            point_y[j+1] -= vy*correction*(1-weight);
        }
    }
    exit;
}

if (
    !instance_exists(carriage) ||
    !instance_exists(payload)
)
{
    instance_destroy();
    exit;
}


// ====================================================
// VISIBILITY
// ====================================================

payload.visible = carriage.visible;

if (!carriage.visible)
{
    exit;
}


// ====================================================
// FREEZE
// ====================================================

if (scr_game_frozen())
{
    payload.dx = 0;
    payload.dy = 0;

    exit;
}


// FINAL PHASE — five-part restrained rampage.
if (payload.object_index == oScrapChief && payload.chief_state == 13)
{
    var ctrl = carriage.controller;
    if (!instance_exists(ctrl) || !instance_exists(ctrl.platform)) exit;
    var p = ctrl.platform;
    var ax = carriage.attachment_x, ay = carriage.attachment_y;
    var fy = p.surface_y - payload.overheat_ground_offset_y + payload.ball_attach_offset_y;
    var ex = point_x[segment_count], ey = point_y[segment_count];
    var ox = ex, oy = ey;
    var old_ground = payload.grounded;
    var stage = ctrl.final_stage;
    var t = ctrl.final_stage_frame / room_speed;
    var home = ctrl.final_home_length;
    var shift = abs(payload.spit_mouth_offset_x-payload.ball_attach_offset_x);
    var margin = ctrl.final_refuge + ctrl.final_mouth_half_w + shift;
    var centre = (p.bbox_left+p.bbox_right)*0.5;
    var reach = max(0,min(ctrl.final_extra_reach,(p.bbox_right-p.bbox_left)*0.5-margin));
    var lo = centre-reach, hi = centre+reach;
    var player = instance_find(oPlayer,0);
    var px = instance_exists(player) ? (player.bbox_left+player.bbox_right)*0.5 : centre;
    ctrl.final_motion_frame++;
    var grounded_now = false;
    if (stage == 0 || stage == 1)
    {
        // Tangential gravity and momentum pumping, not player tracking.
        var angle_now = arctan2(ex-ax,max(0.001,ey-ay));
        var tangent = ctrl.final_vx*cos(angle_now)-ctrl.final_vy*sin(angle_now);
        var progress = clamp(t/ctrl.final_swing_seconds,0,1);
        var cap = min(degtorad(lerp(20,75,progress)),arcsin(clamp(reach/max(1,home),0,1)));
        var drive = stage == 0 ? sign(tangent)*0.10*(1-clamp(abs(angle_now)/max(0.01,cap),0,1)) : 0;
        if (stage == 0 && abs(tangent)<0.05 && abs(angle_now)<0.02) drive=0.15;
        tangent = (tangent - sin(angle_now)*0.35 + drive)*(stage==1 ? 0.92 : 0.998);
        var next_angle = angle_now+tangent/max(1,home);
        if (stage==0 && abs(next_angle)>cap && abs(next_angle)>abs(angle_now)) { next_angle=sign(next_angle)*cap; tangent=0; }
        chain_length=home;
        ex=ax+sin(next_angle)*home; ey=ay+cos(next_angle)*home;
        if (stage==0 && abs(tangent)>0.15) ctrl.final_dir=sign(tangent);
        ctrl.final_animation_speed=stage==1 ? 0.4 : lerp(0.8,2.0,clamp(abs(next_angle)/max(0.01,cap),0,1));
    }
    else if (stage==2 || stage==8)
    {
        ex=lerp(ex,centre,0.18);
        if (abs(ex-centre)<0.5) ex=centre;
        if (ctrl.final_timer<=0)
        {
            ctrl.final_vy=min(12,ctrl.final_vy+0.85);
            ey=min(fy,ey+ctrl.final_vy);
            grounded_now=ey>=fy-0.01;
            if (grounded_now) ex=centre;
        }
        chain_length=max(chain_length,point_distance(ax,ay,ex,ey)+2);
    }
    else if (stage==3 || stage==9)
    {
        var big=stage==9;
        var grav=big ? ctrl.final_big_gravity : ctrl.final_hop_gravity;
        if (big)
        {
            // Fixed landing markers, independent of player position.
            var edge_reach = max(0, min(centre-p.bbox_left, p.bbox_right-centre) - max(payload.ball_attach_offset_x, payload.chief_width-payload.ball_attach_offset_x) - 8);
            if (old_ground)
            {
                ctrl.final_pause--;
                if (ctrl.final_pause <= 0 && ctrl.final_hops_done < ctrl.final_big_hops)
                {
                    ctrl.final_jump_start = ex;
                    ctrl.final_hop_target = centre + edge_reach * ctrl.final_jump_route[ctrl.final_hops_done];
                    ctrl.final_dir = sign(ctrl.final_hop_target-ex);
                    if (ctrl.final_dir == 0) ctrl.final_dir = 1;
                    ctrl.final_jump_height = min(ctrl.final_big_height, max(12, fy-ay-12));
                    ctrl.final_jump_frames = max(2, round(2*sqrt(2*ctrl.final_jump_height/grav)));
                    ctrl.final_jump_frame = 0;
                    grounded_now = false;
                }
                else grounded_now = true;
            }
            if (!grounded_now)
            {
                ctrl.final_jump_frame++;
                var u = clamp(ctrl.final_jump_frame / ctrl.final_jump_frames, 0, 1);
                ex = lerp(ctrl.final_jump_start, ctrl.final_hop_target, u);
                ey = fy - 4*ctrl.final_jump_height*u*(1-u);
                grounded_now = u >= 1;
                if (grounded_now)
                {
                    ctrl.final_hops_done++;
                    ctrl.final_pause = round(ctrl.final_big_pause*room_speed);
                }
            }
            chain_length = max(chain_length, point_distance(ax,ay,ex,fy)+2);
            ctrl.final_animation_speed = grounded_now ? 0.85 : 2.1;
        }
        else
        {
        if (old_ground)
        {
            ctrl.final_vx=0; ctrl.final_vy=0;
            ctrl.final_pause--;
            if (ctrl.final_pause<=0)
            {
                if (big) ctrl.final_dir=px<ex ? -1 : 1;
                var up=big ? sqrt(2*grav*min(ctrl.final_big_height,max(12,fy-ay-12))) : 6.5+ctrl.final_hops_done;
                var dest=big ? (ctrl.final_dir<0 ? centre-max(reach, (p.bbox_right-p.bbox_left)*0.30) : centre+max(reach,(p.bbox_right-p.bbox_left)*0.30)) : clamp(ex+ctrl.final_dir*(35+ctrl.final_hops_done*15),lo,hi);
                ctrl.final_vx=(dest-ex)/max(1,2*up/grav);
                ctrl.final_vy=-up;
            }
        }
        var hop_reach=big?max(reach,(p.bbox_right-p.bbox_left)*0.30):reach;
        ex=clamp(ex+ctrl.final_vx,centre-hop_reach,centre+hop_reach);
        ey=min(fy,ey+ctrl.final_vy+grav);
        grounded_now=ey>=fy-0.01;
        if (!grounded_now && !big && ctrl.final_hops_done==2 && abs(ex-centre)>=reach*0.85)
            ctrl.final_hops_done=3;
        if (grounded_now && !old_ground)
        {
            ctrl.final_hops_done++;
            ctrl.final_pause=round((big?0.65:0.32)*room_speed);
        }
        chain_length=max(chain_length,point_distance(ax,ay,ex,ey)+2);
        ctrl.final_animation_speed=grounded_now?0.85:(big?2.1:1.7);
        }
    }
    else if (stage==4)
    {
        ctrl.final_pull_speed=min(ctrl.final_retract_speed,ctrl.final_pull_speed+0.55);
        chain_length=max(home,chain_length-ctrl.final_pull_speed);
        ex=lerp(ex,ax,0.12);
        ey=min(ey,ay+sqrt(max(0,sqr(chain_length)-sqr(ex-ax))));
        if (chain_length<=home+0.01)
        {
            ey=lerp(ey,ay+home,0.22);
            if (point_distance(ex,ey,ax,ay+home)<1) { ex=ax;ey=ay+home;ctrl.final_retracted=true; }
        }
        ctrl.final_animation_speed=2.0;
    }
    else if (stage==6 || stage==7)
    {
        var u=clamp(t/ctrl.final_second_swing_seconds,0,1);
        var wanted=stage==6 ? max(home,lerp(home,fy-ay-70,u)) : home;
        chain_length+=clamp(wanted-chain_length,-2,2);
        var aim=stage==6 ? clamp(px-ax,-30,30) : 0;
        ctrl.final_vx=clamp((ctrl.final_vx+(ax+aim-ex)*0.045)*0.88,-5,5);
        ex+=ctrl.final_vx;
        ey=lerp(ey,ay+sqrt(max(0,sqr(chain_length)-sqr(ex-ax))),0.18);
        if(stage==6) { if(abs(px-ex)>12)ctrl.final_dir=sign(px-ex);ctrl.final_animation_speed=lerp(0.8,2.2,u); }
    }
    else if (stage==10) { grounded_now=true; ey=fy; }
    chain_length=clamp(chain_length,minimum_length,max(maximum_length,point_distance(ax,ay,ex,ey)+2));
    var d=point_distance(ax,ay,ex,ey);
    if(d>chain_length && d>0.001){ex=ax+(ex-ax)*chain_length/d;ey=ay+(ey-ay)*chain_length/d;grounded_now=false;}
    ctrl.final_vx=ex-ox;ctrl.final_vy=ey-oy;
    // Verlet interior links, with both endpoints pinned.
    var rest=chain_length/max(1,segment_count);
    for(var j=1;j<segment_count;j++)
    {
        var xx=point_x[j], yy=point_y[j];
        point_x[j]+=(xx-previous_x[j])*0.96;
        point_y[j]+=(yy-previous_y[j])*0.96+chain_gravity;
        previous_x[j]=xx;previous_y[j]=yy;
    }
    for(var k=0;k<32;k++)
    {
        point_x[0]=ax;point_y[0]=ay;point_x[segment_count]=ex;point_y[segment_count]=ey;
        for(var j=0;j<segment_count;j++)
        {
            var xx=point_x[j+1]-point_x[j], yy=point_y[j+1]-point_y[j];
            var dd=max(0.001,sqrt(xx*xx+yy*yy));
            var corr=(dd-rest)/dd;
            var wa=j==0?0:1, wb=j+1==segment_count?0:1;
            var sum=max(1,wa+wb);
            point_x[j]+=xx*corr*wa/sum;point_y[j]+=yy*corr*wa/sum;
            point_x[j+1]-=xx*corr*wb/sum;point_y[j+1]-=yy*corr*wb/sum;
        }
    }
    previous_x[segment_count]=ox;previous_y[segment_count]=oy;
    payload.prev_x=payload.x;payload.prev_y=payload.y;
    payload.x=ex-payload.ball_attach_offset_x;payload.y=ey-payload.ball_attach_offset_y;
    payload.dx=payload.x-payload.prev_x;payload.dy=payload.y-payload.prev_y;
    payload.velocity_x=payload.dx;payload.velocity_y=payload.dy;
    payload.update_attachment();payload.grounded=grounded_now;
    if(grounded_now&&!old_ground)
    {
        p.jolt_strength=stage==9?7:4;p.jolt_timer=stage==9?16:10;
        if(stage==9||stage==2||stage==8)payload.spawn_overheat_sparks();
    }
    if(stage!=1 && stage!=7 && stage!=10 && instance_exists(player) && player.state!="dead")
    {
        var mx=ex+(payload.spit_mouth_offset_x-payload.ball_attach_offset_x)*(ctrl.final_dir>0?-1:1);
        var my=payload.y+payload.spit_mouth_offset_y;
        if(player.bbox_right>=mx-ctrl.final_mouth_half_w && player.bbox_left<=mx+ctrl.final_mouth_half_w && player.bbox_bottom>=my-ctrl.final_mouth_half_h && player.bbox_top<=my+ctrl.final_mouth_half_h)
            with(player) scr_player_died(undefined,false,undefined,undefined,"crush",false);
    }
    exit;
}

// ====================================================
// UPDATE CHAIN LENGTH
// ====================================================

if (chain_length < target_length)
{
    chain_length = min(
        target_length,
        chain_length + extend_speed
    );
}
else if (chain_length > target_length)
{
    chain_length = max(
        target_length,
        chain_length - retract_speed
    );
}

var segment_length =
    chain_length / segment_count;


// ====================================================
// UPPER ANCHOR
// ====================================================

var anchor_x = carriage.attachment_x;
var anchor_y = carriage.attachment_y;

point_x[0] = anchor_x;
point_y[0] = anchor_y;

previous_x[0] = anchor_x;
previous_y[0] = anchor_y;


// ====================================================
// PAYLOAD TYPE
// ====================================================

var is_demolition_ball =
    payload.object_index ==
    oScrapChiefDemolitionBall;

var is_scrap_chief =
    payload.object_index ==
    oScrapChief;


// ====================================================
// FLOOR CONFIGURATION
// ====================================================

var floor_enabled = false;

var floor_left = 0;
var floor_right = 0;
var floor_attachment_y = 0;

var floor_move_x = 0;

var was_grounded = false;
var floor_contact = false;

var ball_left_offset = 0;
var ball_right_offset = 0;

var floor_friction = 1;

var hold_chief_grounded = false;

var use_floor = false;

var payload_ground_height = 0;


// ====================================================
// DEMOLITION BALL CONFIGURATION
// ====================================================

if (is_demolition_ball)
{
    use_floor = true;

    was_grounded = payload.grounded;

    ball_left_offset =
        -payload.ball_attach_offset_x;

    ball_right_offset =
        payload.ball_width -
        payload.ball_attach_offset_x;

    var ground_inset = 16;

    if (variable_instance_exists(payload, "ground_inset_y"))
    {
        ground_inset = payload.ground_inset_y;
    }

    payload_ground_height =
        payload.ball_height -
        ground_inset;

    floor_friction =
        payload.ground_friction;
}

// ====================================================
// SCRAP CHIEF CONFIGURATION
//
// Only enable floor collision during his
// overheat drop, grounded states and retraction.
// ====================================================

if (is_scrap_chief)
{
    if (
        payload.chief_state >= 8 &&
        payload.chief_state <= 12
    )
    {
        use_floor = true;

        was_grounded = payload.grounded;

        ball_left_offset =
            -payload.ball_attach_offset_x;

        ball_right_offset =
            payload.chief_width -
            payload.ball_attach_offset_x;

        payload_ground_height =
            payload.overheat_ground_offset_y;

        floor_friction =
            payload.overheat_ground_friction;


        // ----------------------------------------
        // Keep Chief grounded during:
        //
        // 9  = Ground impact
        // 10 = Vulnerable
        // 11 = Recovery animation
        // ----------------------------------------

        hold_chief_grounded =
            payload.chief_state >= 9 &&
            payload.chief_state <= 11;
    }
}


// ====================================================
// RESOLVE ELEVATOR FLOOR
// ====================================================

if (use_floor)
{
    if (instance_exists(carriage.controller))
    {
        var ctrl = carriage.controller;

        if (instance_exists(ctrl.platform))
        {
            var p = ctrl.platform;

            floor_enabled = p.enabled;

            floor_left =
                p.bbox_left +
                p.surface_inset_left;

            floor_right =
                p.bbox_right -
                p.surface_inset_right;

            floor_attachment_y =
                p.surface_y
                - payload_ground_height
                + payload.ball_attach_offset_y;

            floor_move_x = p.dx;
        }
    }
}


// ====================================================
// GROUNDED CHIEF HORIZONTAL POSITION
//
// Preserve his landing position relative to the
// elevator while playing grounded animations.
// ====================================================

var grounded_chief_x =
    point_x[segment_count] +
    floor_move_x;


// Phase 2: keep the grounded ball attached to the moving floor.
var hold_drag = false;
var drag_x = point_x[segment_count];
if (is_demolition_ball && floor_enabled)
{
    if (variable_instance_exists(payload, "phase2_drag"))
    {
        hold_drag = payload.phase2_drag && payload.slam_state == 3;
        if (hold_drag)
        {
            var lag = clamp(carriage.dx - floor_move_x, -1, 1) * carriage.controller.phase2_drag_lag;
            var lo = floor_left - ball_left_offset;
            var hi = floor_right - ball_right_offset;
            // Both sweeps: suspend the leading ball at floor height
            // even beyond the ledge. Other sweeps retain the old clamp.
            var ctrl = carriage.controller;
            var allow_overhang = (ctrl.elevator_state == 5 || (ctrl.elevator_state == 6 && ctrl.phase2_retry)) && ctrl.phase2_cycle > 0;
            drag_x = allow_overhang ? anchor_x - lag : clamp(anchor_x - lag, min(lo, hi), max(lo, hi));
            drag_x = lerp(point_x[segment_count] + floor_move_x, drag_x, 0.25);
            point_x[segment_count] = drag_x;
            point_y[segment_count] = floor_attachment_y;
        }
    }
}

// Phase 3 test: maintain vertical, evenly spaced suspended chains.
var phase3_straight = is_demolition_ball && variable_instance_exists(carriage, "phase3_straight") && carriage.phase3_straight;
if (phase3_straight)
{
    for (var j = 0; j <= segment_count; j++)
    {
        point_x[j] = anchor_x;
        point_y[j] = anchor_y + segment_length * j;
        previous_x[j] = point_x[j];
        previous_y[j] = point_y[j];
    }
}
else
{
// ====================================================
// VERLET INTEGRATION
// ====================================================

for (var i = 1; i <= segment_count; i++)
{
    var vx =
        (point_x[i] - previous_x[i]) *
        chain_damping;

    var vy =
        (point_y[i] - previous_y[i]) *
        chain_damping;


    // --------------------------------------------
    // Ground friction relative to moving elevator
    // --------------------------------------------

    if (
        use_floor &&
        floor_enabled &&
        was_grounded &&
        i == segment_count
    )
    {
        vx =
            floor_move_x +
            (vx - floor_move_x) *
            floor_friction;

        vy = min(vy, 0);
    }


    previous_x[i] = point_x[i];
    previous_y[i] = point_y[i];

    var gravity_amount = chain_gravity;

    if (i == segment_count)
    {
        gravity_amount = payload_gravity;
    }

    point_x[i] += vx;

    point_y[i] +=
        vy + gravity_amount;
}


// ====================================================
// DISTANCE CONSTRAINTS
// ====================================================

for (
    var iteration = 0;
    iteration < constraint_iterations;
    iteration++
)
{
    // Keep the upper anchor fixed.

    point_x[0] = anchor_x;
    point_y[0] = anchor_y;


    for (var i = 0; i < segment_count; i++)
    {
        var next = i + 1;

        var diff_x =
            point_x[next] - point_x[i];

        var diff_y =
            point_y[next] - point_y[i];

        var distance = sqrt(
            diff_x * diff_x +
            diff_y * diff_y
        );

        if (distance <= 0.0001)
        {
            continue;
        }

        var correction =
            (distance - segment_length) /
            distance;


        // ----------------------------------------
        // Inverse mass weighting
        // ----------------------------------------

        var weight_a = 1;
        var weight_b = 1;

        if (i == 0)
        {
            weight_a = 0;
        }

        if (next == segment_count)
        {
            weight_b =
                1 / max(0.01, payload_mass);


            // ------------------------------------
            // Chief is resting on the elevator.
            // Keep his endpoint stationary.
            // ------------------------------------

            if (
                floor_enabled &&
                (hold_chief_grounded || hold_drag)
            )
            {
                weight_b = 0;
            }
        }

        var total_weight =
            weight_a + weight_b;


        // ----------------------------------------
        // Apply corrections
        // ----------------------------------------

        point_x[i] +=
            diff_x *
            correction *
            (weight_a / total_weight);

        point_y[i] +=
            diff_y *
            correction *
            (weight_a / total_weight);

        point_x[next] -=
            diff_x *
            correction *
            (weight_b / total_weight);

        point_y[next] -=
            diff_y *
            correction *
            (weight_b / total_weight);
    }


    // --------------------------------------------
    // PAYLOAD FLOOR CONSTRAINT
    // --------------------------------------------

    if (floor_enabled)
    {
        if (hold_drag)
        {
            point_x[segment_count] = drag_x;
            point_y[segment_count] = floor_attachment_y;
        }
        else if (hold_chief_grounded)
        {
            point_x[segment_count] =
                grounded_chief_x;

            point_y[segment_count] =
                floor_attachment_y;
        }
        else
        {
            var end_x =
                point_x[segment_count];

            var end_y =
                point_y[segment_count];

            var ball_left =
                end_x + ball_left_offset;

            var ball_right =
                end_x + ball_right_offset;

            var overlaps_floor =
                ball_right >= floor_left &&
                ball_left <= floor_right;

            if (
                overlaps_floor &&
                end_y > floor_attachment_y
            )
            {
                point_y[segment_count] =
                    floor_attachment_y;
            }
        }
    }
}


}

// ====================================================
// FINAL FLOOR CONTACT
// ====================================================

if (floor_enabled)
{
    var end_x =
        point_x[segment_count];

    var end_y =
        point_y[segment_count];

    var ball_left =
        end_x + ball_left_offset;

    var ball_right =
        end_x + ball_right_offset;

    var overlaps_floor =
        ball_right >= floor_left &&
        ball_left <= floor_right;

    floor_contact =
        (overlaps_floor || (phase3_straight && payload.slam_state != 0)) &&
        end_y >= floor_attachment_y - 0.1;


    // --------------------------------------------
    // Maintain grounded Chief position
    // --------------------------------------------

    if (hold_drag)
    {
        floor_contact = true;
        point_x[segment_count] = drag_x;
        point_y[segment_count] = floor_attachment_y;
        previous_x[segment_count] = drag_x - carriage.dx;
    }
    else if (hold_chief_grounded)
    {
        floor_contact = true;

        point_x[segment_count] =
            grounded_chief_x;

        point_y[segment_count] =
            floor_attachment_y;

        previous_x[segment_count] =
            point_x[segment_count] -
            floor_move_x;
    }


    // --------------------------------------------
    // Remove downward Verlet velocity
    // --------------------------------------------

    if (floor_contact)
    {
        point_y[segment_count] =
            floor_attachment_y;

        previous_y[segment_count] =
            point_y[segment_count];
    }
}


// ====================================================
// UPDATE PAYLOAD POSITION
// ====================================================

payload.prev_x = payload.x;
payload.prev_y = payload.y;

payload.x =
    point_x[segment_count] -
    payload.ball_attach_offset_x;

payload.y =
    point_y[segment_count] -
    payload.ball_attach_offset_y;


// ====================================================
// MOVEMENT DELTAS
// ====================================================

payload.dx =
    payload.x - payload.prev_x;

payload.dy =
    payload.y - payload.prev_y;

payload.velocity_x = payload.dx;
payload.velocity_y = payload.dy;


// ====================================================
// UPDATE ATTACHMENT
// ====================================================

payload.update_attachment();


// ====================================================
// DEMOLITION BALL GROUND STATE
// ====================================================

if (is_demolition_ball)
{
    payload.grounded = floor_contact;

    if (
        floor_contact &&
        payload.slam_state == 2
    )
    {
        payload.slam_impact();
        if (phase3_straight) payload.slam_timer = max(1, round(0.9 * room_speed));
    }
}


// ====================================================
// SCRAP CHIEF GROUND STATE
// ====================================================

if (is_scrap_chief)
{
    payload.grounded = floor_contact;

    if (
        floor_contact &&
        payload.chief_state == 8
    )
    {
        payload.overheat_impact();
    }
}


// ====================================================
// PHASE 2 — DEMOLITION BALL SCRAPE SPARKS
// ====================================================

if (is_demolition_ball && hold_drag && floor_contact &&
    payload.x + payload.ball_width >= floor_left && payload.x <= floor_right)
{
    var scrape_dx = payload.dx - floor_move_x;
    if (abs(scrape_dx) > 0.025)
    {
        var scrape_dir = sign(scrape_dx);
        var spark_x = payload.x + payload.ball_width * 0.5
            - scrape_dir * payload.ball_width * 0.30;
        spark_x = clamp(spark_x, floor_left, floor_right);
        var spark_y = payload.y + payload.ball_height - 4;

        var spark_count = 3;
        if (abs(scrape_dx) < 0.25)
        {
            spark_count = choose(0, 0, 1, 1, 2);
        }

        repeat (spark_count)
        {
            var spark = instance_create_depth(
                spark_x + random_range(-5, 5),
                spark_y + random_range(-3, 0),
                payload.depth - 1,
                oMetalScrapeSpark
            );
            spark.heavy_scrape = true;
            spark.spark_vx = -scrape_dir * random_range(4.5, 8.0);
            spark.spark_vy = random_range(-4.5, -1.8);
            spark.spark_gravity = 0.18;
            spark.spark_life = irandom_range(14, 24);
            spark.spark_life_max = spark.spark_life;
            spark.spark_size = irandom_range(5, 12);
            spark.spark_colour = choose(
                c_white, c_white,
                make_colour_rgb(220, 245, 255),
                make_colour_rgb(175, 220, 255),
                make_colour_rgb(255, 240, 170)
            );
        }
    }
}
