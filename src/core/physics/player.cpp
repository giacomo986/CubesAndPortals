#include "core/physics/player.h"

#include "core/physics/movement.h"

#include "core/physics/aabb.h"
#include "core/physics/down.h"
#include "core/physics/vehicle.h"
#include "core/voxel/raycast.h"

#include <algorithm>
#include <cmath>

namespace cnp {
// The look speed and the pitch limit are in player.h. The movement speeds live
// in core/physics/movement.h, because the server checks claimed positions
// against them and two copies of "how fast is a sprint" is a disagreement
// waiting for its first cheater -- and they arrive here as the world's
// MovementRules, because a world may declare its own.

Vec3 Player::eye() const
{
    // Sliding, or under a block after a slide: low, over the feet.
    if (low) return pos + up() * kSlideEye;
    // Lying: at the head end, a hand over what it lies on.
    if (lying)
        return Vec3{lie_at.x + std::sin(lie_head) * 0.72f, lie_at.y + 0.32f,
                    lie_at.z - std::cos(lie_head) * 0.72f};
    return pos + up() * (eye_height * (riding ? kChuteEye : crouching ? kCrouchEye : 1.0f));
}

Vec3 Player::forward() const
{
    const float cp = std::cos(pitch);
    return down_out(down, Vec3{cp * std::sin(yaw), std::sin(pitch), -cp * std::cos(yaw)});
}

Vec3 Player::up() const { return down_up(down); }

Vec3 Player::ahead() const { return down_out(down, Vec3{std::sin(yaw), 0.0f, -std::cos(yaw)}); }

void look_apply_roll(PlayerInput &input, float roll)
{
    if (std::fabs(roll) < 1e-4f) return;

    const float c = std::cos(roll), s = std::sin(roll);
    const float dx = input.look_dx, dy = input.look_dy;

    input.look_dx = dx * c - dy * s;
    input.look_dy = dx * s + dy * c;
}

// A wheel that turns less at speed: from half the top speed to the top speed it
// asks for less and less, down to kGripAtTop of `turn` -- 1.3 rad/s at the
// track's 24 m/s. It was the kart's only grip before the kart had tyres; now
// the tyres decide how much of it the kart takes, and past their grip it
// slides wide. Below 4 m/s the wheel turns in proportion to the speed, and not
// at all at rest.
constexpr float kGripLossFrom = 0.5f;   // of the top speed
constexpr float kGripAtTop    = 0.5f;   // of `turn`

float drive_turn_rate(const MovementRules &rules, float speed)
{
    const float v    = std::fabs(speed);
    float       grip = std::min(1.0f, v / 4.0f);

    const float from = rules.sprint * kGripLossFrom;
    if (v > from && rules.sprint > from)
        grip *= 1.0f - (1.0f - kGripAtTop) * std::min(1.0f, (v - from) / (rules.sprint - from));
    return rules.turn * grip;
}

namespace {

// The collision box this frame: the body's, or narrowed and lowered going
// into a wall portal (Player::cb_half, cb_top).
float box_half(const Player &p, const MovementRules &rules)
{
    const float half = rules.width * 0.5f;
    return p.cb_half > 0.0f ? std::min(p.cb_half, half) : half;
}
float box_height(const Player &p, const MovementRules &rules)
{
    const float h = std::max(0.3f * rules.scale, kPlayerHeight * rules.scale - p.cb_top);
    return p.low ? std::min(h, kSlideHeight * rules.scale) : h;
}

// Whether a wall is against the body on the side (dx, dz), within `gap`: the
// box a little off the floor and under the ceiling, so neither is the wall.
// All of it at the body's size (core.body_scale): a sixteenth reached for a
// wall a whole body's gap away and tested a body's height of it.
bool touches(const TurnedWorld &world, const NodeRegistry &reg, const Player &p, const MovementRules &rules,
             float half, int dx, int dz, float gap = 0.12f)
{
    const float k  = rules.scale;
    const Vec3  at = p.pos + Vec3{(float)dx * gap * k, 0.1f * k, (float)dz * gap * k};
    return box_hits_world(world, reg, body_box(at, half, p.cb_shift, box_height(p, rules) - 0.2f * k));
}


// Closes `v` on `want` at `k` per second, the same way at any frame rate.
Vec3 approach(Vec3 v, Vec3 want, float k, float dt)
{
    return want + (v - want) * std::exp(-k * dt);
}

// player_update, in the body's own frame: its down is -y, and `world` is the
// world as it sees it.
void upright_update(Player &player, const TurnedWorld &world, const NodeRegistry &reg,
                    const MovementRules &rules, const PlayerInput &input, float dt,
                    std::vector<DriveEvent> *log)
{
    player.eye_height = rules.eye;   // the camera and every ray a hand casts
    player.crouching  = false;       // until the walk below says so
    player.riding     = false;       // and the slide
    // Walked off where it lay: up (core.player_lie), on this side at once.
    if (player.lying && std::hypot(player.pos.x - player.lie_at.x, player.pos.z - player.lie_at.z) > 0.6f)
        player.lying = false;
    if (dt <= 0.0f) return;
    // A hitch (window drag, a shader compile) must not teleport the player
    // through a wall. The move itself is walked in half-node steps (move_body),
    // so this bounds the WORK a hitch costs rather than the collision. Not a
    // kart's: it steps its chassis at 60 Hz from its own accumulator and
    // bounds what it catches up itself (vehicle.cpp, a quarter of a second);
    // cut to 50 ms here, a kart at 13 fps went at a third of its speed.
    const float frame_dt = dt;
    dt = std::min(dt, 0.05f);

    // The keys' edges: parkour does things on a press, not while a key is held.
    const bool jump_pressed    = input.jump && !player.jump_was;
    const bool descend_pressed = input.descend && !player.descend_was;
    player.jump_was    = input.jump;
    player.descend_was = input.descend;
    player.kick        = std::max(0.0f, player.kick - dt);
    player.flip        = std::max(0.0f, player.flip - dt);
    const bool pk      = rules.parkour && !rules.drives() && !player.flying;
    if (!pk) {
        player.wall_side = 0;
        player.slide     = 0.0f;
        player.low       = false;
        if (!rules.rope || rules.drives() || player.flying) player.roped = false;
    }
    // A rope without parkour (core.body_rope): jump lets go, crouch lets it
    // out and sprint takes it in, as parkour's rope (below).
    if (!pk && player.roped) {
        if (jump_pressed) {
            player.roped      = false;
            player.velocity.y = std::max(player.velocity.y, 0.0) + 3.0;
        } else {
            if (input.descend) player.rope_len += kRopeReel * dt;
            if (input.sprint)  player.rope_len = std::max(kRopeShortest, player.rope_len - kRopeClimb * dt);
        }
    }

    // Driving, the mouse tilts the view and the wheel turns the body: a body
    // that turned with the mouse would turn faster than any wheel.
    if (!rules.drives()) player.yaw += input.look_dx * kLookSpeed;
    player.pitch -= input.look_dy * kLookSpeed;
    // Round an inside corner the body and the view turn with the run, over a
    // moment rather than at a snap (kCornerTurnRate), the mouse on top.
    if (player.corner_turn != 0.0f) {
        const float step = std::clamp(player.corner_turn, -kCornerTurnRate * dt, kCornerTurnRate * dt);
        player.yaw         += step;
        player.corner_turn -= step;
    }
    player.pitch  = std::clamp(player.pitch, -kMaxPitch, kMaxPitch);

    // Hanging from a ledge, or pulling up over it, the head turns at most
    // 135 degrees either way from the wall: three quarters of a turn in all,
    // and never looking straight back over the shoulder it cannot see past.
    if (player.hanging || player.mantle > 0.0f) {
        constexpr float kPi = 3.14159265f, kMost = 0.75f * kPi;
        const float wall = std::atan2((float)player.hang_dx, (float)-player.hang_dz);
        float off = std::remainder(player.yaw - wall, 2.0f * kPi);
        off = std::clamp(off, -kMost, kMost);
        player.yaw = wall + off;
    }

    if (rules.drives()) {
        vehicle_update(player, world.world, reg, rules, input, frame_dt, log);
        return;
    }
    player.vehicle.reset();
    player.body_pitch = player.body_roll = 0.0f;

    if (input.toggle_fly && (player.flying || rules.flies())) {
        player.flying = !player.flying;
        player.velocity = Vec3{};
    }
    // A body that may not fly (a speed of 0, core.player_fly) falls.
    if (player.flying && !rules.flies()) player.flying = false;

    // Horizontal basis: the flattened look direction, so looking up does not
    // slow you down.
    // Astride a mount: A and D turn it, and the view with it, as a boat's
    // rudder does; it goes only along its heading, and back slowly.
    const bool mounted = rules.mount && !player.flying;
    if (mounted) player.yaw += input.move_right * kMountTurn * dt;
    const Vec3 fwd{std::sin(player.yaw), 0.0f, -std::cos(player.yaw)};
    const Vec3 right{std::cos(player.yaw), 0.0f, std::sin(player.yaw)};

    Vec3 wish = mounted ? fwd * (input.move_forward >= 0.0f ? input.move_forward : input.move_forward * kMountBack)
                        : fwd * input.move_forward + right * input.move_right;
    if (length_sq(wish) > 1.0f) wish = normalize(wish);

    if (player.flying) {
        const float speed = rules.fly * (input.sprint ? kFlySprintFactor : 1.0f);
        Vec3 want = wish * speed;
        if (input.jump)    want.y += speed;
        if (input.descend) want.y -= speed;
        // Weight in the air: the keys push towards their speed, and what
        // they do not push along keeps going, slowly let go.
        const bool  pushed = length_sq(wish) > 0.0f, lifted = input.jump || input.descend;
        const Vec3  flat   = approach(Vec3{player.velocity.x, 0.0f, player.velocity.z},
                                      Vec3{want.x, 0.0f, want.z}, pushed ? kFlyGrip : kFlyCoast, dt);
        const float up     = want.y + (player.velocity.y - want.y) * std::exp(-(lifted ? kFlyGrip : kFlyCoast) * dt);
        player.velocity    = Vec3{flat.x, up, flat.z};

        const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                       player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
        // What a wall or the ground stopped is not kept pushing into it.
        const Vec3 moved = r.pos - player.pos;
        if (std::fabs(moved.x) + 1e-4f < std::fabs(player.velocity.x * dt)) player.velocity.x = moved.x / dt;
        if (std::fabs(moved.y) + 1e-4f < std::fabs(player.velocity.y * dt)) player.velocity.y = moved.y / dt;
        if (std::fabs(moved.z) + 1e-4f < std::fabs(player.velocity.z * dt)) player.velocity.z = moved.z / dt;
        player.pos       = r.pos;
        player.on_ground = r.on_ground;
        return;
    }

    const float half = rules.width * 0.5f;
    if (player.regrab > 0.0f) player.regrab = std::max(0.0f, player.regrab - dt);

    // Pulling up over a ledge: first straight up until the feet clear its
    // edge, then forward onto it -- never through the corner of the block.
    if (player.mantle > 0.0f) {
        player.mantle = std::min(1.0f, player.mantle + dt / (player.stepping ? kStepUpTime : kMantleTime));
        const Vec3 &a = player.mantle_from, &b = player.mantle_to;
        const float up   = std::min(1.0f, player.mantle / 0.6f);
        const float over = std::max(0.0f, (player.mantle - 0.6f) / 0.4f);
        player.pos = Vec3{a.x + (b.x - a.x) * over, a.y + (b.y + 0.02f - a.y) * up,
                          a.z + (b.z - a.z) * over};
        player.velocity = Vec3{};
        if (player.mantle >= 1.0f) {
            player.mantle    = 0.0f;
            player.stepping  = false;
            player.pos       = b;
            player.on_ground = true;
        } else {
            player.on_ground = false;
        }
        return;
    }

    // How far the hands are over the feet, and what a ledge is to them, go
    // with the body's size (core.body_scale): a body half as tall hangs half
    // as far under an edge, reaches half as high for one, and steps up onto
    // nothing a node high.
    const float sc   = rules.scale;
    const float tall = box_height(player, rules);

    // Hanging from a ledge by the hands.
    if (player.hanging) {
        const Ledge l = find_ledge(world, reg, player.pos, half, player.hang_dx, player.hang_dz,
                                   (kHangDrop - 0.3f) * sc, (kHangDrop + 0.3f) * sc);
        player.velocity = Vec3{};
        if (!l.found || input.descend) {
            // The ledge went, or the hands let go: it falls, and does not
            // catch the same ledge again on the way down.
            player.hanging = false;
            player.regrab  = 0.5f;
            return;
        }
        // A jump pressed while hanging -- not the one that got it here, still
        // held -- pulls up and over: to standing on the ledge, a body's width
        // in from its edge, if a body fits there.
        if (!input.jump) player.jump_held = false;
        if (input.jump && !player.jump_held) {
            const float in = half + 0.1f;
            Vec3 to = player.pos;
            to.y = l.edge;
            if (player.hang_dx != 0) to.x = l.face + (float)player.hang_dx * in;
            else                     to.z = l.face + (float)player.hang_dz * in;
            if (!box_hits_world(world, reg, body_box(to, half, 0.0f, tall))) {
                player.hanging     = false;
                player.stepping    = false;
                player.mantle      = 1e-4f;
                player.mantle_from = player.pos;
                player.mantle_to   = to;
            }
            return;
        }
        // Sideways along it, while there is ledge to hold.
        const float side = input.move_right;
        if (std::fabs(side) > 0.1f) {
            // The wall's right, seen facing it: (-dz, dx).
            const Vec3 along{(float)-player.hang_dz * side * kShimmy * dt, 0.0f,
                             (float)player.hang_dx * side * kShimmy * dt};
            const MoveResult r = move_body(world, reg, player.pos, along, player.cb_shift, 0.0f, half);
            const Ledge still  = find_ledge(world, reg, r.pos, half, player.hang_dx, player.hang_dz,
                                            (kHangDrop - 0.3f) * sc, (kHangDrop + 0.3f) * sc);
            if (still.found) {
                player.pos   = r.pos;
                player.pos.y = still.edge - kHangDrop * sc;
            }
        }
        player.on_ground = false;
        return;
    }

    // Riding a slide (chute_at): along its middle line, gathering speed up to
    // the belt's, the feet on its bed and pulled back to the middle if off it
    // -- inside the chute, where its stepped boxes had a body walk down stairs
    // on top of it. Predicted here like any walk, so smooth; off its end the
    // body flies on with the speed it had. Jump gets off. Round a turn the
    // view turns with the chute.
    if (!input.jump) {
        // The way it is going, or standing, the way it looks: which way a
        // rail is ridden.
        const bool  moving = std::hypot(player.velocity.x, player.velocity.z) > 0.1f;
        float       hx = moving ? player.velocity.x : std::sin(player.yaw);
        float       hz = moving ? player.velocity.z : -std::cos(player.yaw);
        Chute c = chute_at(world, reg, player.pos.x, player.pos.y, player.pos.z, rules.cart, hx, hz);
        if (c.on) {
            const Vec3  from  = player.pos;
            const float now   = std::hypot(player.velocity.x, player.velocity.z);
            // A rail brings the cart to its speed, a slope speeds or slows it;
            // a slide only gathers speed.
            const float want  = std::max(c.speed, input.move_forward > 0.5f ? kRailPush : 0.0f);
            const float speed = c.rail ? std::clamp(now + std::clamp(want - now, -kRailBrake * dt, kRailAccel * dt) -
                                                        c.rise * kRailSlope * dt,
                                                    c.rise > 0.0f && c.speed > 0.0f ? kRailClimb : 0.0f, kRailTop)
                                       : std::clamp(now + kChuteAccel * dt, kChuteStart, c.speed);
            const float heading = std::atan2(c.tx, -c.tz);   // Player::forward's yaw
            Vec3 p = player.pos, last{};
            for (float left = speed * dt; left > 0.0f && c.on;) {
                const float step = std::min(left, 0.1f);
                left -= step;
                const float keep = std::exp(-kChutePull * step);
                const Vec3  was  = p;
                p.x = c.mx + (p.x - c.mx) * keep + c.tx * step;
                p.z = c.mz + (p.z - c.mz) * keep + c.tz * step;
                p.y = c.surface;
                hx  = c.tx;
                hz  = c.tz;
                c   = chute_at(world, reg, p.x, p.y, p.z, rules.cart, hx, hz);
                if (c.on) p.y = c.surface;
                last = (p - was) * (1.0f / step);
            }
            // Off its end in the middle of the frame: on at the speed it rode
            // and the way it went, not the part of the frame it was on it.
            player.velocity  = c.on ? (p - from) * (1.0f / dt) : last * speed;
            // Round a turn the body turns with it, and the view: as much as
            // the chute turned under it this frame.
            if (c.on) player.yaw += std::remainder(std::atan2(c.tx, -c.tz) - heading, 6.2831853f);
            player.pos       = p;
            player.on_ground = c.on;
            player.riding    = c.on;
            if (c.on) player.ride_yaw = std::atan2(c.tx, -c.tz);
            return;
        }
    }

    player.crouching  = (input.descend && !rules.drives()) || player.low;
    // A parkour world is run through, never walked: the sprint without the key.
    const float speed = player.crouching    ? rules.walk * kCrouchPace
                      : input.sprint || pk ? rules.sprint
                                            : rules.walk;

    // Swimming, when any part of the body is in a liquid: the keys say what the
    // horizontal velocity is at half the pace, the body sinks slowly and jump held
    // lifts it. The numbers are core/physics/movement.h's, which the server's
    // validator is under too.
    // In a boat on the liquid's top: held there, a hull drifting at the sprint.
    if (rules.boat && box_in_liquid(world, reg, body_box(player.pos, rules.width * 0.5f))) {
        const int x = (int)std::floor(player.pos.x), z = (int)std::floor(player.pos.z);
        int y = (int)std::floor(player.pos.y);
        if (!reg.is_liquid(world.get_block(x, y, z))) --y;   // feet just over it
        if (reg.is_liquid(world.get_block(x, y, z))) {
            for (int up = 0; up < 16 && reg.is_liquid(world.get_block(x, y + 1, z)); ++up) ++y;
            // Steered, not strafed: the rudder turns the heading, the oars
            // push along it, and the keel stops it going sideways.
            player.yaw += input.move_right * kBoatTurn * dt;
            const Vec3  ahead{std::sin(player.yaw), 0.0f, -std::cos(player.yaw)};
            const Vec3  side{std::cos(player.yaw), 0.0f, std::sin(player.yaw)};
            const float row  = input.move_forward >= 0.0f ? input.move_forward * rules.sprint
                                                          : input.move_forward * rules.walk * 0.5f;
            float along = player.velocity.x * ahead.x + player.velocity.z * ahead.z;
            float drift = player.velocity.x * side.x + player.velocity.z * side.z;
            along += (row - along) * (1.0f - std::exp(-kBoatGrip * dt));
            drift *= std::exp(-kBoatKeel * dt);
            player.velocity.x = ahead.x * along + side.x * drift;
            player.velocity.z = ahead.z * along + side.z * drift;
            // On the swell: a slow lift and drop, a roll and a pitch out of step
            // with it, and a lean out of a turn at speed.
            player.swell += dt;
            const float sw = player.swell;
            const float lift = kBoatHeave * std::sin(sw * 2.1f);
            player.body_roll  = kBoatRock * std::sin(sw * 1.3f) - kBoatLean * input.move_right * std::min(1.0f, std::fabs(along) / 4.0f);
            player.body_pitch = kBoatRock * 0.6f * std::sin(sw * 1.7f + 1.0f);
            player.velocity.y = std::clamp(((double)(y + 1) - kBoatDraft + lift - player.pos.y) * 6.0, -3.0, 3.0);
            const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                           player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
            player.pos       = r.pos;
            player.on_ground = r.on_ground;
            return;
        }
    }

    if (box_in_liquid(world, reg, body_box(player.pos, rules.width * 0.5f))) {
        const Vec3 h = approach(Vec3{player.velocity.x, 0.0f, player.velocity.z},
                                wish * (speed * kSwimPace), kSwimGrip, dt);
        player.velocity.x = h.x;
        player.velocity.z = h.z;
        player.velocity.y += rules.gravity * kSwimGravity * dt;
        if (player.velocity.y < -kSwimSink) player.velocity.y = -kSwimSink;
        if (input.jump) player.velocity.y = kSwimRise;

        const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                       player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
        player.pos = r.pos;
        if (r.on_ground || r.hit_ceiling) player.velocity.y = 0.0f;
        player.on_ground = r.on_ground;
        return;
    }

    // On a ladder: no gravity. Jump climbs, and so does walking into the
    // ladder or the wall it is on, as in the classic block game; crouch holds still, and
    // otherwise the body slides down slowly -- and walks on and off it as on
    // the ground. The numbers are core/physics/movement.h's, which the
    // server's validator is under too.
    if (!mounted && box_on_climbable(world, reg, body_box(player.pos, rules.width * 0.5f))) {
        const Vec3 h = approach(Vec3{player.velocity.x, 0.0f, player.velocity.z},
                                wish * (speed * kClimbPace), kGroundGrip, dt);
        player.velocity.x = h.x;
        player.velocity.z = h.z;
        // As far as this frame's step and a little more -- a blocked step is
        // not taken at all, so at a low frame rate a body stops that far
        // short -- and a little off the floor, so standing on it is not
        // walking into it.
        const float reach   = std::sqrt(h.x * h.x + h.z * h.z) * dt + 0.05f;
        const bool  pushing = length_sq(wish) > 0.01f &&
                             box_hits_world(world, reg, body_box(player.pos + normalize(wish) * reach +
                                                                 Vec3{0.0f, 0.05f, 0.0f}, half));
        player.velocity.y = input.jump ? kClimbUp : player.crouching ? 0.0f : pushing ? kClimbUp : -kClimbSlide;

        const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                       player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
        player.pos = r.pos;
        if (r.on_ground || r.hit_ceiling) player.velocity.y = 0.0f;
        player.on_ground = r.on_ground;
        return;
    }

    // Astride something with wings (MovementRules::winged): where it looks, at
    // the pace of movement.h.
    if (rules.winged() && !player.flying && (!player.on_ground || player.pitch > 0.12f)) {
        player.gliding   = false;
        player.crouching = input.descend;   // for the mod to hear: how one gets off
        const float up   = std::clamp(player.pitch, -1.45f, 1.45f);
        const float rise = std::sin(up);
        const float pace = kWingSpeed + (rise < 0.0f ? -rise * kWingDive : -rise * kWingClimb);
        const float grip = 1.0f - std::exp(-kWingGrip * dt);
        const float spd  = std::sqrt(player.velocity.x * player.velocity.x + player.velocity.z * player.velocity.z);
        Vec3        dir  = fwd;
        if (spd > 0.5f) {
            const float now_h = std::atan2(player.velocity.x, -player.velocity.z);
            const float turn  = std::remainder(player.yaw - now_h, 6.2831853f);
            const float h     = now_h + std::clamp(turn, -kWingTurn * dt, kWingTurn * dt);
            dir               = Vec3{std::sin(h), 0.0f, -std::cos(h)};
        }
        const float to = std::min(spd, kWingSpeed + kWingDive) + (pace * std::cos(up) - spd) * grip;
        player.velocity.x = dir.x * std::max(0.0f, to);
        player.velocity.z = dir.z * std::max(0.0f, to);
        player.velocity.y += (pace * rise - player.velocity.y) * grip;
        player.body_pitch = -0.6f * up;
        const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                       player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
        player.pos = r.pos;
        if (r.on_ground || r.hit_ceiling) player.velocity.y = 0.0f;
        player.on_ground = r.on_ground;
        return;
    }

    // Under a glider (MovementRules::glide): falling fast enough, the wing
    // takes the body and carries it where it looks, sinking slowly; looking
    // down dives, up stalls; crouch folds it. The numbers are movement.h's,
    // which the server's validator is under too.
    if (rules.glide && !rules.balloon && !player.flying && !player.on_ground && !input.descend &&
        (player.gliding || player.velocity.y < kGlideStart)) {
        player.gliding   = true;
        const float down = std::clamp(-player.pitch / 1.2f, -1.0f, 1.0f);
        const float pace = kGlideSpeed + (down > 0.0f ? down * kGlideDive : down * (kGlideSpeed - kGlideStall));
        const float sink = kGlideSink + std::max(0.0f, down) * kGlideDiveSink;
        // Speed gathers towards the pace; the heading turns towards the look
        // at kGlideTurn, so a curve is wide however fast the look swings.
        const float spd  = std::sqrt(player.velocity.x * player.velocity.x + player.velocity.z * player.velocity.z);
        Vec3        dir  = fwd;
        if (spd > 0.5f) {
            const float now_h = std::atan2(player.velocity.x, -player.velocity.z);
            const float turn  = std::remainder(player.yaw - now_h, 6.2831853f);
            const float h     = now_h + std::clamp(turn, -kGlideTurn * dt, kGlideTurn * dt);
            dir               = Vec3{std::sin(h), 0.0f, -std::cos(h)};
        }
        const float to = pace + (spd - pace) * std::exp(-kGlideGrip * dt);
        player.velocity.x = dir.x * to;
        player.velocity.z = dir.z * to;
        player.velocity.y = std::max(player.velocity.y + rules.gravity * dt, (double)-sink);
        player.body_pitch = 0.25f * down;
        const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                       player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
        player.pos = r.pos;
        if (r.on_ground || r.hit_ceiling) player.velocity.y = 0.0f;
        player.on_ground = r.on_ground;
        if (r.on_ground) player.gliding = false;
        return;
    }
    player.gliding = false;

    // In a balloon's basket (MovementRules::balloon), off the ground or rising
    // off it: jump lifts, crouch lets down, otherwise a slow sink; the keys
    // push it along slowly and the wind carries it.
    if (rules.balloon && !rules.glide && !player.flying && (!player.on_ground || input.jump)) {
        const float want_y = input.jump ? kBalloonRise : input.descend ? -kBalloonFall : -kBalloonSink;
        player.velocity.y += (want_y - player.velocity.y) * (1.0f - std::exp(-2.0f * kBalloonGrip * dt));
        const Vec3 h = approach(Vec3{player.velocity.x, 0.0f, player.velocity.z},
                                wish * kBalloonPush + Vec3{kBalloonDrift, 0.0f, 0.0f}, kBalloonGrip, dt);
        player.velocity.x = h.x;
        player.velocity.z = h.z;
        const MoveResult r = move_body(world, reg, player.pos, player.velocity * dt,
                                       player.cb_shift, kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
        player.pos = r.pos;
        if (r.on_ground || r.hit_ceiling) player.velocity.y = 0.0f;
        player.on_ground = r.on_ground;
        return;
    }

    // Parkour (MovementRules::parkour): a slide, a run along a wall, a kick off
    // one, a rope. A backflip is the jump's, below.
    bool on_wall = false;   // running along a wall this update: no gravity
    bool kicked  = false;   // this press of jump spent
    if (pk) {
        if (player.on_ground) {
            player.wall_side = 0;
            player.used_dx = player.used_dz = 0;
            player.corner    = 0.0f;
            player.corner_buf = 0.0f;
        }
        player.corner     = std::max(0.0f, player.corner - dt);
        player.corner_buf = std::max(0.0f, player.corner_buf - dt);
        // Jump on a run along a wall with a wall across its way just ahead:
        // kept for the corner, not a kick off the wall beside -- the run goes
        // on and turns where it meets that wall.
        bool held = false;
        if (jump_pressed && player.wall_side != 0 && !player.on_ground) {
            const int ax = player.wall_dx != 0 ? 0 : (player.velocity.x < 0.0f ? -1 : 1);
            const int az = player.wall_dx != 0 ? (player.velocity.z < 0.0f ? -1 : 1) : 0;
            if (touches(world, reg, player, rules, half, ax, az, kCornerAhead)) {
                player.corner_buf = kCornerTime;
                held              = true;
            }
        }
        // Jump on a rope lets go of it, with a little lift.
        if (player.roped && jump_pressed) {
            player.roped      = false;
            player.velocity.y = std::max(player.velocity.y, 0.0) + 3.0;
            kicked            = true;
        }
        // Let out with crouch, taken in with sprint.
        if (player.roped) {
            if (input.descend) player.rope_len += kRopeReel * dt;
            if (input.sprint)  player.rope_len = std::max(kRopeShortest, player.rope_len - kRopeClimb * dt);
        }

        // Crouch pressed at more than a walk, on the ground: down on the back,
        // feet first, faster than the sprint and slowing, under a block.
        const float hspeed = std::hypot(player.velocity.x, player.velocity.z);
        if (player.on_ground && !player.roped && descend_pressed && !player.low &&
            hspeed > rules.walk + 0.5f) {
            const float k = std::max(hspeed, rules.sprint * kSlideBoost) / hspeed;
            player.velocity.x *= k;
            player.velocity.z *= k;
            player.slide = kSlideTime;
            player.low   = true;
        }
        const bool room = !box_hits_world(world, reg, body_box(player.pos, half, player.cb_shift,
                                                               std::max(0.3f * rules.scale, kPlayerHeight * rules.scale - player.cb_top)));
        if (player.slide > 0.0f) {
            player.slide -= dt;
            if (jump_pressed && room) player.slide = 0.0f;   // up out of it, into the jump
        }
        // Up again once the slide is over, if a body stands there; until then
        // it goes on low, at a crouch.
        if (player.low && player.slide <= 0.0f && room) player.low = false;

        if (!player.on_ground && !player.roped && !kicked && (jump_pressed || player.corner_buf > 0.0f) && player.corner > 0.0f &&
            touches(world, reg, player, rules, half, player.corner_dx, player.corner_dz, kKickReach)) {
            // Round an inside corner: the run that met the wall across its
            // way goes on along that wall, level, away from the first one --
            // the way that is open -- at the speed it had.
            const float tx = (float)-player.used_dx, tz = (float)-player.used_dz;
            const float v  = std::max(hspeed, kWallRunMin);
            player.velocity.x = tx * v;
            player.velocity.z = tz * v;
            player.velocity.y = 0.0f;
            player.wall_dx    = player.corner_dx;
            player.wall_dz    = player.corner_dz;
            // Its right, facing the way it now runs: (-tz, tx).
            player.wall_side  = (float)player.corner_dx * -tz + (float)player.corner_dz * tx > 0.0f ? 1 : -1;
            player.wall_run   = 0.0f;
            player.used_dx    = player.corner_dx;
            player.used_dz    = player.corner_dz;
            player.corner     = 0.0f;
            player.corner_buf = 0.0f;
            // Facing the way it now runs: fwd is (sin yaw, -cos yaw).
            player.corner_turn = std::remainder(std::atan2(tx, -tz) - player.yaw, 6.2831853f);
            on_wall           = true;
            kicked            = true;
        }
        if (!player.on_ground && !player.roped && !kicked) {
            // Jump against a wall in the air: kicked off it, away and up --
            // between two walls, from one to the other and higher each time.
            // Not off a wall on the same side twice running: one wall is not
            // climbed.
            if (jump_pressed && !held) {
                const int sides[5][2] = {{player.wall_dx, player.wall_dz}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}};
                for (int i = player.wall_side != 0 ? 0 : 1; i < 5 && !kicked; ++i) {
                    const int dx = sides[i][0], dz = sides[i][1];
                    // Within kKickReach: in a gap two wide, one wall always is.
                    if (!touches(world, reg, player, rules, half, dx, dz, kKickReach)) continue;
                    const bool same = player.used_dx == dx && player.used_dz == dz;
                    if (same && i != 0) continue;
                    if (dx != 0) player.velocity.x = (float)-dx * kKickOut;
                    else         player.velocity.z = (float)-dz * kKickOut;
                    player.velocity.y = rules.jump;
                    player.kick       = kKickTime;
                    player.wall_side  = 0;
                    player.used_dx    = dx;
                    player.used_dz    = dz;
                    kicked            = true;
                }
            }
            if (player.wall_side != 0 && !kicked) {
                // Along it while forward is held, the wall is there and the
                // run is under kWallRunMost.
                if (input.move_forward < 0.3f || player.wall_run >= kWallRunMost ||
                    !touches(world, reg, player, rules, half, player.wall_dx, player.wall_dz))
                    player.wall_side = 0;
                else
                    on_wall = true;
            } else if (!kicked && input.move_forward > 0.5f && player.flip <= 0.0f &&
                       hspeed >= kWallRunMin && player.velocity.y < 1.0f) {
                // Near the top of the jump, so the run is off the floor.
                // Forward and fast enough, a wall beside the way it goes: on it.
                const bool along_x = std::fabs(player.velocity.x) >= std::fabs(player.velocity.z);
                for (int sgn : {1, -1}) {
                    const int dx = along_x ? 0 : sgn, dz = along_x ? sgn : 0;
                    if (!touches(world, reg, player, rules, half, dx, dz)) continue;
                    if (player.used_dx == dx && player.used_dz == dz) continue;
                    // The body's right: (cos yaw, sin yaw).
                    player.wall_side = (float)dx * std::cos(player.yaw) + (float)dz * std::sin(player.yaw) > 0.0f ? 1 : -1;
                    player.wall_dx   = dx;
                    player.wall_dz   = dz;
                    player.wall_run  = 0.0f;
                    player.used_dx   = dx;
                    player.used_dz   = dz;
                    on_wall          = true;
                    break;
                }
            }
        }
        if (on_wall) {
            // Level along the wall, at least kWallRunMin, pressed against it.
            double &along = player.wall_dx != 0 ? player.velocity.z : player.velocity.x;
            double &into  = player.wall_dx != 0 ? player.velocity.x : player.velocity.z;
            along = (along < 0.0f ? -1.0f : 1.0f) * std::max(std::fabs(along), (double)kWallRunMin);
            into  = (float)(player.wall_dx + player.wall_dz) * 0.5f;
            player.velocity.y = 0.0f;
        }
    }
    const bool sliding = pk && player.slide > 0.0f;

    if (sliding && player.on_ground) {
        // Sliding: the keys have no say, and it slows.
        player.velocity.x *= std::exp(-1.2f * dt);
        player.velocity.z *= std::exp(-1.2f * dt);
    } else if (on_wall) {
        // Running along a wall: as set above.
    } else if (player.on_ground) {
        // Standing on something: the velocity closes on what the keys ask for
        // at the ground's grip (kGroundGrip), which is the body's weight. Low
        // after a slide, under a block, at a crouch.
        const Vec3 h = approach(Vec3{player.velocity.x, 0.0f, player.velocity.z},
                                wish * (player.low ? rules.walk * kCrouchPace : speed),
                                mounted ? kMountGrip : kGroundGrip, dt);
        player.velocity.x = h.x;
        player.velocity.z = h.z;
    } else {
        // In the air, the classic FPS air acceleration (kAirAccelerate): the keys add
        // along their direction until the velocity along it reaches the cap,
        // so nothing pressed keeps what the body has -- a portal's speed too.
        const float wish_len = std::sqrt(wish.x * wish.x + wish.z * wish.z);
        if (wish_len > 1e-4f) {
            const float dx    = wish.x / wish_len;
            const float dz    = wish.z / wish_len;
            const float was   = std::sqrt(player.velocity.x * player.velocity.x +
                                          player.velocity.z * player.velocity.z);
            const float along = player.velocity.x * dx + player.velocity.z * dz;
            const float pace  = speed * std::min(wish_len, 1.0f);
            const float add   = std::min(kAirAccelerate * pace * dt,
                                         std::min(pace, kAirSpeedCap) - along);
            if (add > 0.0f) {
                player.velocity.x += dx * add;
                player.velocity.z += dz * add;

                // Bent, never sped past the sprint: no bunny hop (kAirSpeedCap).
                const float most = std::max(was, rules.sprint);
                const float now  = std::sqrt(player.velocity.x * player.velocity.x +
                                             player.velocity.z * player.velocity.z);
                if (now > most) {
                    player.velocity.x *= most / now;
                    player.velocity.z *= most / now;
                }
            }
        }
    }

    // Swung on a rope by the keys, in the air.
    if (player.roped && !player.on_ground) {
        player.velocity.x += wish.x * kRopePump * dt;
        player.velocity.z += wish.z * kRopePump * dt;
    }

    if (!on_wall) player.velocity.y += rules.gravity * dt;

    // A fall stops gaining speed at the terminal speed, whatever pulls it. The
    // validator allows exactly that much downwards, and until a world could
    // declare its gravity nothing needed saying: a world 64 blocks tall at
    // -25 m/s^2 tops out at 56.6 m/s. A world with twice the gravity does not,
    // and neither does a fall through a floor portal into a ceiling portal
    // above it, which lasts as long as the player lets it.
    if (player.velocity.y < -kTerminalFallSpeed * rules.scale) player.velocity.y = -kTerminalFallSpeed * rules.scale;

    if (input.jump && player.on_ground && !player.low && !kicked) {
        if (pk && jump_pressed && input.move_forward < -0.5f) {
            // Back held: a backflip, higher than a jump and backwards -- onto
            // a block two high behind.
            player.velocity.y = kFlipRise;
            player.velocity.x = -fwd.x * kFlipBack;
            player.velocity.z = -fwd.z * kFlipBack;
            player.flip       = kFlipTime;
        } else {
            player.velocity.y = rules.jump;
        }
    }

    // Standing on a belt (NodeDef::conveyor): carried the way it runs, on top
    // of the keys and not into the velocity -- stepping off leaves it behind.
    Vec3 carry{};
    if (player.on_ground) {
        const Belt b = belt_under(world, reg, player.pos.x, player.pos.y, player.pos.z);
        if (b.on) carry = Vec3{b.dx * b.speed * dt, 0.0f, b.dz * b.speed * dt};
    }

    // Crouched on the ground, a body does not walk off an edge: a step along x
    // or z that would leave nothing under the box within a step down is not
    // taken, and the speed along it goes. Each axis alone, so it slides along
    // the edge as it is held to it.
    Vec3 step = player.velocity * dt + carry;
    if (player.crouching && player.on_ground && !input.jump && !player.roped) {
        const float hw      = box_half(player, rules);
        const auto  footing = [&](Vec3 at) {
            return box_hits_world(world, reg, body_box(Vec3{at.x, at.y - kStepHeight * rules.scale, at.z}, hw,
                                                       0.0f, kStepHeight * rules.scale - 0.01f));
        };
        if (footing(player.pos)) {
            if (step.x != 0.0f && !footing(player.pos + Vec3{step.x, 0.0f, 0.0f})) {
                step.x = 0.0f;
                player.velocity.x = 0.0f;
            }
            if (step.z != 0.0f && !footing(player.pos + Vec3{step.x, 0.0f, step.z})) {
                step.z = 0.0f;
                player.velocity.z = 0.0f;
            }
        }
    }

    const Vec3       before = player.pos;
    const MoveResult r = move_body(world, reg, player.pos, step, player.cb_shift,
                                   mounted ? kMountStep : kStepHeight * rules.scale, box_half(player, rules), box_height(player, rules));
    player.pos = r.pos;

    // Zeroing vertical speed on contact is what stops gravity accumulating into
    // a value that punches through the floor after a few seconds of standing.
    if (r.on_ground || r.hit_ceiling) player.velocity.y = 0.0f;
    player.on_ground = r.on_ground;

    if (on_wall) {
        // How far along the wall; stopped by something ahead, off it.
        const Vec3  moved = r.pos - before;
        const float went  = std::hypot(moved.x, moved.z);
        player.wall_run += went;
        if (went < 0.5f * std::hypot(player.velocity.x, player.velocity.z) * dt) {
            // Stopped: by a wall across the way, an inside corner a jump turns.
            const int ax = player.wall_dx != 0 ? 0 : (player.velocity.x < 0.0f ? -1 : 1);
            const int az = player.wall_dx != 0 ? (player.velocity.z < 0.0f ? -1 : 1) : 0;
            if (touches(world, reg, player, rules, half, ax, az, kKickReach)) {
                player.corner    = kCornerTime;
                player.corner_dx = ax;
                player.corner_dz = az;
            }
            player.wall_side = 0;
        }
    }

    // On a rope: the hands no further from where it holds than its length --
    // put back onto that sphere through whatever is in the way, and what took
    // them outwards taken out of the velocity. That is the swing.
    if (player.roped) {
        const Vec3  out  = player.hands() - player.rope_at;
        const float dist = length(out);
        if (dist > player.rope_len && dist > 1e-4f) {
            const Vec3 n  = out * (1.0f / dist);
            const Vec3 to = player.rope_at + n * player.rope_len - Vec3{0.0f, kRopeHands, 0.0f};
            const MoveResult c = move_body(world, reg, player.pos, to - player.pos, player.cb_shift, 0.0f,
                                           box_half(player, rules), box_height(player, rules));
            player.pos       = c.pos;
            player.on_ground = player.on_ground || c.on_ground;
            // Taken in under something that stops the body, the rope waits for it:
            // no jerk through what was taken in meanwhile, once it is past.
            if (input.sprint)
                player.rope_len = std::max(player.rope_len, std::min(dist, (float)length(player.hands() - player.rope_at)));
            const float vr   = dot(player.velocity, n);
            if (vr > 0.0f) player.velocity = player.velocity - n * vr;
        }
        const float most = std::hypot(player.velocity.x, player.velocity.z);
        if (most > kRopeTop) {
            player.velocity.x *= kRopeTop / most;
            player.velocity.z *= kRopeTop / most;
        }
    }
    // Parkour doing something is not a moment to step up or grab a ledge.
    if (player.low || player.wall_side != 0 || player.flip > 0.0f || player.roped) return;
    // Nor astride a mount: it walks up a block in its stride (kMountStep) and
    // has no hands to take a ledge with.
    if (rules.mount) return;

    // On the ground, walking into a block one high along the axis it faces
    // most and touching it, crouch not held: up onto it, if a body fits there.
    if (player.on_ground && !input.descend && !input.jump && input.move_forward > 0.3f) {
        const Vec3 f = player.forward();
        const int  dx = std::fabs(f.x) >= std::fabs(f.z) ? (f.x > 0 ? 1 : -1) : 0;
        const int  dz = dx == 0 ? (f.z > 0 ? 1 : -1) : 0;
        const Ledge l = find_ledge(world, reg, player.pos, half, dx, dz, kStepHeight * sc + 0.01f, 1.01f * sc);
        const double along = dx != 0 ? player.pos.x : player.pos.z;
        const float gap   = dx + dz > 0 ? l.face - (along + half) : (along - half) - l.face;
        if (l.found && gap < 0.1f) {
            const float in = half + 0.1f;
            Vec3 to = player.pos;
            to.y = l.edge;
            if (dx != 0) to.x = l.face + (float)dx * in;
            else         to.z = l.face + (float)dz * in;
            if (!box_hits_world(world, reg, body_box(to, half, 0.0f, tall))) {
                player.hang_dx     = dx;
                player.hang_dz     = dz;
                player.stepping    = true;
                player.mantle      = 1e-4f;
                player.mantle_from = player.pos;
                player.mantle_to   = to;
                return;
            }
        }
    }

    // In the air, facing a wall whose top the hands can reach -- from a node
    // over the feet (a jump at a wall two high takes it on the way up) to over
    // the head (a jump at a wall three high, at the top of it) -- and pushing
    // towards it or already touching it: the hands take it. Along the axis
    // the body faces most, so a ledge is grabbed looking at it.
    // In a parkour world too: a wall too tall to reach the top of is still
    // kicked up, and a backflip starts on the ground, where hands take nothing.
    if (rules.ledges && !player.on_ground && !input.descend && player.regrab <= 0.0f) {
        const Vec3 f = player.forward();
        const int  dx = std::fabs(f.x) >= std::fabs(f.z) ? (f.x > 0 ? 1 : -1) : 0;
        const int  dz = dx == 0 ? (f.z > 0 ? 1 : -1) : 0;
        const Ledge l = find_ledge(world, reg, player.pos, half, dx, dz, 1.0f * sc, (kHangDrop + 0.25f) * sc);
        const double along = dx != 0 ? player.pos.x : player.pos.z;
        const float gap   = dx + dz > 0 ? l.face - (along + half) : (along - half) - l.face;
        if (l.found && (input.move_forward > 0.3f || gap < 0.1f)) {
            Vec3 at = player.pos;
            at.y = l.edge - kHangDrop * sc;
            // Against the wall's face.
            if (dx != 0) at.x = l.face - (float)dx * (half + 0.01f);
            else         at.z = l.face - (float)dz * (half + 0.01f);
            if (!box_hits_world(world, reg, body_box(at, half, 0.0f, tall))) {
                player.pos      = at;
                player.velocity = Vec3{};
                player.hanging   = true;
                player.hang_dx   = dx;
                player.hang_dz   = dz;
                player.jump_held = input.jump;
            }
        }
    }
}

} // namespace

void player_update(Player &player, const World &world, const NodeRegistry &reg,
                   const MovementRules &rules, const PlayerInput &input, float dt,
                   std::vector<DriveEvent> *log)
{
    const uint8_t down = player.down;
    if (down == 0) return upright_update(player, world, reg, rules, input, dt, log);

    Vec3 *const places[] = {&player.pos, &player.velocity, &player.mantle_from, &player.mantle_to,
                            &player.rope_at, &player.lie_at, &player.body_base};
    for (Vec3 *v : places) *v = down_in(down, *v);
    player.down = 0;
    upright_update(player, TurnedWorld(world, down), reg, rules, input, dt, log);
    player.down = down;
    for (Vec3 *v : places) *v = down_out(down, *v);
}

void player_turn(Player &player, const World &world, const NodeRegistry &reg, const MovementRules &rules, uint8_t down)
{
    if (down == player.down || down >= kDowns) return;
    Vec3       look = player.forward();
    const Vec3 up = player.up(), to = down_up(down);
    // Off a ledge, a wall, a slide, a rope's knot and out of a climb: all of
    // them were about the old down. The speed it keeps.
    player.hanging = player.stepping = player.low = player.riding = player.lying = player.on_ground = player.gliding = false;
    player.mantle = player.slide = player.flip = player.kick = player.corner = player.corner_buf = player.corner_turn = 0.0f;
    player.wall_side = player.used_dx = player.used_dz = 0;
    // Further each time: a server that turned it had room for it where it had it,
    // and this body is a moment ahead.
    for (const float reach : {1.0f, 2.0f, 4.0f})
        if (turn_down(world, reg, player.pos, player.down, down, rules.width * 0.5f, kPlayerHeight * rules.scale, reach)) break;
    player.down = down;
    // Onto a wall it stands at the foot of -- walked to, or fallen to the last
    // half node of -- facing it or backing into it, the look and the speed go
    // round with the body, or it would walk up it looking at its feet.
    // Otherwise it looks where it looked: turned back at a wall's foot by a
    // click, looking along the floor, it looked at the floor.
    if (std::fabs(dot(up, to)) < 0.5 && std::fabs(dot(look, to)) > 0.3 &&
        box_hits_world(TurnedWorld(world, down), reg,
                       body_box(down_in(down, player.pos - to * (0.5f * rules.scale)), rules.width * 0.5f, 0.0f,
                                kPlayerHeight * rules.scale))) {
        const Vec3 about = cross(up, to);
        const auto round = [&](Vec3 v) { return about * dot(about, v) + cross(about, v); };
        look            = round(look);
        player.velocity = round(player.velocity);
    }
    down_look(down, look, up, player.yaw, player.pitch);
    player.pitch = std::clamp(player.pitch, -kMaxPitch, kMaxPitch);
}

bool rope_fire(Player &player, const World &world, const NodeRegistry &reg, Vec3 cam_eye, Vec3 cam_look)
{
    const Vec3 from = player.eye();
    Vec3       look = player.forward();
    // What the crosshair is on, then from the eye to it: in third person the
    // camera sits behind and over the head, and the eye's own look lands well
    // off the crosshair. The look when that point is nearer than a node or
    // behind the eye (the camera's ray met a wall behind the body).
    const float      far = kRopeReach + length(from - cam_eye);
    const RaycastHit on  = raycast(world, reg, cam_eye, cam_look, far);
    const Vec3       to  = cam_eye + cam_look * (on.hit ? on.distance : far) - from;
    const float      l   = length(to);
    if (l >= 1.0f && dot(to, look) / l >= 0.5f) look = to * (1.0f / l);
    const RaycastHit hit  = raycast(world, reg, from, look, kRopeReach);
    if (!hit.hit) return false;
    player.roped    = true;
    player.rope_at  = from + look * hit.distance;
    player.rope_len = (float)std::max((double)kRopeShortest, length(player.hands() - player.rope_at));
    return true;
}

void StepSmooth::note(const Player &p, bool was_on_ground, float y_before)
{
    const float rise = down_in(p.down, p.pos).y - y_before;
    if (was_on_ground && p.on_ground && !p.flying && !p.vehicle && rise > 0.01f &&
        rise <= kMountStep + 0.01f)
        lag = std::max(lag - rise, -1.0f);
    // Sat down in a slide, or up out of one: the eye goes down or up as gently.
    if (p.riding != riding) {
        const float d = p.eye_height * (1.0f - kChuteEye);
        lag    = std::clamp(lag + (p.riding ? d : -d), -1.0f, 1.0f);
        riding = p.riding;
    }
}

void StepSmooth::settle(float dt)
{
    constexpr float k = 22.0f;   // most of it in 0.15 s, all of it in 0.3
    constexpr float h = 1.0f / 240.0f;
    for (float left = std::min(dt, 0.25f); left > 0.0f; left -= h) {
        const float step = std::min(left, h);
        speed += (-k * k * lag - 2.0f * k * speed) * step;
        lag += speed * step;
    }
    if (std::fabs(lag) < 1e-4f && std::fabs(speed) < 1e-3f) lag = speed = 0.0f;
}

} // namespace cnp
