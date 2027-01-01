// A body that falls some other way than the world does (core.body_gravity).
//
// One world, and the same world turned five ways: whatever a body does under a
// row of keys in the first -- walk, jump, climb, hang, swim, slide, run along a
// wall -- it has to do in each of the others, to the last bit, falling the way
// that one was turned. And the server's check has to let every step of it
// through there as it does here. A rule in core/physics/player.cpp that asks
// the world something without going through TurnedWorld shows up as a body that
// parts from its twin.

#include "core/physics/down.h"
#include "core/physics/movement.h"
#include "core/physics/player.h"
#include "core/registry/core_nodes.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <random>

using namespace cnp;

namespace {

int g_failures = 0;

void check(bool ok, const char *what)
{
    std::printf(ok ? "  ok    %s\n" : "  FAIL  %s\n", what);
    if (!ok) ++g_failures;
}

struct Kinds {
    NodeRegistry reg;
    BlockId      stone, slab, ladder, water;
};

// The blocks of a world turned to `down`: a slab lies on its floor.
void make(Kinds &k, uint8_t down)
{
    register_core_nodes(k.reg);
    k.stone = k.reg.find("core:stone");

    NodeDef slab;
    slab.name  = "test:slab";
    slab.solid = true;
    const AABB   b = down_out(down, AABB{Vec3{-0.5, -0.5, -0.5}, Vec3{0.5, 0.0, 0.5}});
    NodeDef::Box box;
    const double lo[3] = {b.min.x, b.min.y, b.min.z}, hi[3] = {b.max.x, b.max.y, b.max.z};
    for (int a = 0; a < 3; ++a) box.min[a] = (float)lo[a] + 0.5f, box.max[a] = (float)hi[a] + 0.5f;
    slab.parts.push_back(box);
    k.slab = k.reg.register_node(slab);

    NodeDef ladder;
    ladder.name = "test:ladder";
    k.ladder    = k.reg.register_node(ladder);
    k.reg.set_body(k.ladder, false, false, 0, false, 8, true);
    NodeDef water;
    water.name = "test:water";
    k.water    = k.reg.register_node(water);
    k.reg.set_body(k.water, false, false, 0, true);
}

constexpr int kSide = 18;

// A walled yard of columns, slabs, a pool, ladders and a few blocks overhead.
void build(World &w, const Kinds &k, uint8_t down, uint32_t seed)
{
    std::mt19937 rng(seed);
    const auto   put = [&](int x, int y, int z, BlockId id) {
        TurnedWorld(w, down).cell(x, y, z);
        w.set_block(x, y, z, id);
    };
    for (int x = 0; x < kSide; ++x)
        for (int z = 0; z < kSide; ++z) {
            put(x, 0, z, k.stone);
            put(x, 9, z, k.stone);
            const bool wall = x == 0 || z == 0 || x == kSide - 1 || z == kSide - 1;
            const int  roll = (int)(rng() % 100);
            const int  tall = wall ? 8 : roll < 12 ? 1 : roll < 20 ? 2 : roll < 25 ? 3 : 0;
            for (int y = 1; y <= tall; ++y) put(x, y, z, k.stone);
            if (wall || tall > 0) {
                if (!wall && roll % 2 == 0) put(x, tall + 1, z, k.slab);
                continue;
            }
            if (roll < 34) put(x, 1, z, k.slab);
            else if (roll < 40) for (int y = 1; y <= 4; ++y) put(x, y, z, k.ladder);
            else if (roll < 50) for (int y = 1; y <= 2; ++y) put(x, y, z, k.water);
            else if (roll < 55) put(x, 3, z, k.stone);
        }
    for (int y = 1; y <= 4; ++y) put(9, y, 9, 0);
}

PlayerInput keys(std::mt19937 &rng, const PlayerInput &was)
{
    if (rng() % 12 != 0) {   // held for a while, as a hand holds them
        PlayerInput same = was;
        same.toggle_fly  = false;
        same.look_dx = same.look_dy = 0.0f;
        return same;
    }
    PlayerInput in;
    in.move_forward = (float)((int)(rng() % 5) > 0) - (float)(rng() % 9 == 0) * 2.0f;
    in.move_right   = (float)((int)(rng() % 3) - 1);
    in.look_dx      = (float)((int)(rng() % 901) - 450);
    in.look_dy      = (float)((int)(rng() % 301) - 150);
    in.jump         = rng() % 3 == 0;
    in.sprint       = rng() % 2 == 0;
    in.descend      = rng() % 6 == 0;
    in.toggle_fly   = rng() % 40 == 0;
    return in;
}

bool same(Vec3 a, Vec3 b) { return a.x == b.x && a.y == b.y && a.z == b.z; }

} // namespace

int main()
{
    std::printf("a body that falls another way\n");

    // ------------------------------------------------------------- the frame
    {
        bool round = true, proper = true, cells = true, named = true;
        for (uint8_t d = 0; d < kDowns; ++d) {
            const Vec3 v{1.25, -7.5, 1000003.125};
            round  = round && same(down_out(d, down_in(d, v)), v) && same(down_in(d, down_out(d, v)), v);
            const Vec3 x = down_out(d, Vec3{1, 0, 0}), y = down_out(d, Vec3{0, 1, 0}), z = down_out(d, Vec3{0, 0, 1});
            proper = proper && same(cross(x, y), z);   // turned, never mirrored
            named  = named && down_of(down_up(d) * -3.0) == d;
            World w;
            int   cx = 1000003, cy = -8, cz = 41;
            TurnedWorld(w, d).cell(cx, cy, cz);
            const Vec3 in = down_in(d, Vec3{cx + 0.5, cy + 0.5, cz + 0.5});
            cells = cells && same(in, Vec3{1000003.5, -7.5, 41.5});
        }
        check(round, "in and out of the frame is where it was, exactly");
        check(proper, "a turn and not a mirror");
        check(cells, "a cell is one cell of the world, a million out as well");
        check(named, "down_of names the way a turn falls");
    }

    // -------------------------------------------------- the same keys, turned
    long   steps = 0, refused = 0, parted = 0;
    int    did[8] = {};   // hung, climbed up, swum, on a ladder, wall runs, flips, flown, slides
    std::string why;
    for (uint8_t d = 1; d < kDowns; ++d) {
        Kinds plain, turned;
        make(plain, 0);
        make(turned, d);
        for (uint32_t seed = 1; seed <= 24; ++seed) {
            World a, b;
            build(a, plain, 0, seed);
            build(b, turned, d, seed);
            MovementRules ra;
            ra.parkour = seed % 3 == 0;
            ra.fly     = seed % 4 == 0 ? kFlySpeed : 0.0f;
            if (seed % 5 == 0) ra = scaled_body(ra, 0.5f);
            MovementRules rb = ra;
            rb.down          = d;

            Player pa, pb;
            pa.pos  = Vec3{9.5, 1.0, 9.5};
            pb.pos  = down_out(d, pa.pos);
            pb.down = d;

            const MovementLimits la = limits_for(ra), lb = limits_for(rb);
            MovementState        sa, sb;
            const auto claim = [&](MovementState &s, const Player &p, const World &w, const Kinds &k,
                                   const MovementLimits &l, double now) {
                const MovementVerdict v = check_move(s, p.pos.x, p.pos.y, p.pos.z, now, w, k.reg, l);
                if (!v.accepted && why.empty()) why = v.reason;
                s.x = v.x, s.y = v.y, s.z = v.z, s.when = now, s.valid = true, s.placed = false;
                s.budget_h = v.budget_h, s.budget_v = v.budget_v, s.ground_y = v.ground_y;
                return v.accepted;
            };

            std::mt19937 rng(seed * 7919u);
            PlayerInput  in;
            for (int i = 0; i < 1500; ++i, ++steps) {
                in = keys(rng, in);
                const float dt = 1.0f / (float)(30 + seed * 5);
                player_update(pa, a, plain.reg, ra, in, dt);
                player_update(pb, b, turned.reg, rb, in, dt);
                if (!same(pa.pos, down_in(d, pb.pos)) || !same(pa.velocity, down_in(d, pb.velocity)) ||
                    !same(pa.eye(), down_in(d, pb.eye())) || length(pa.forward() - down_in(d, pb.forward())) > 1e-12 ||
                    pa.on_ground != pb.on_ground || pa.hanging != pb.hanging) {
                    if (parted++ == 0)
                        std::printf("        down %d seed %u step %d: %.4f %.4f %.4f against %.4f %.4f %.4f\n", d, seed, i,
                                    pa.pos.x, pa.pos.y, pa.pos.z, down_in(d, pb.pos).x, down_in(d, pb.pos).y,
                                    down_in(d, pb.pos).z);
                    break;
                }
                did[0] += pa.hanging;
                did[1] += pa.mantle > 0.0f;
                did[2] += box_in_liquid(a, plain.reg, body_box(pa.pos, 0.3f));
                did[3] += box_on_climbable(a, plain.reg, body_box(pa.pos, 0.3f));
                did[4] += pa.wall_side != 0;
                did[5] += pa.flip > 0.0f;
                did[6] += pa.flying;
                did[7] += pa.slide > 0.0f;
                if (i % 3 == 0) {
                    const double now = i * (double)dt;
                    const bool   oka = claim(sa, pa, a, plain, la, now), okb = claim(sb, pb, b, turned, lb, now);
                    if (oka != okb) ++refused;
                }
            }
        }
    }
    std::printf("        %ld steps: %d hanging, %d pulling up, %d in water, %d on ladders, %d along walls, "
                "%d flipping, %d flying, %d sliding\n",
                steps, did[0], did[1], did[2], did[3], did[4], did[5], did[6], did[7]);
    check(parted == 0, "a body does on a wall or a ceiling what it does on a floor, to the bit");
    check(refused == 0, "and the server takes and refuses the same claims there");
    check(std::all_of(did, did + 8, [](int n) { return n > 50; }), "having done all of it on the way");

    // ------------------------------------------------------ and not through walls
    {
        Kinds k;
        make(k, 3);
        World w;
        for (int y = -6; y < 12; ++y)
            for (int z = -6; z < 12; ++z) {
                w.set_block(5, y, z, k.stone);                       // the wall it stands on
                if (y == 3) for (int x = 0; x < 5; ++x) w.set_block(x, y, z, k.stone);   // one across its way
            }
        MovementRules r;
        r.fly = 0.0f, r.down = 3;
        MovementState s;
        s.x = 5.0, s.y = 0.5, s.z = 0.5, s.valid = true, s.budget_h = s.budget_v = 20.0f;
        s.ground_y = down_in(3, Vec3{5.0, 0.5, 0.5}).y;
        check(check_move(s, 5.0, 1.5, 0.5, 0.3, w, k.reg, limits_for(r)).accepted, "along the wall is walking");
        check(!check_move(s, 5.0, 5.5, 0.5, 0.3, w, k.reg, limits_for(r)).accepted, "through a block across it is not");
        check(!check_move(s, 2.4, 0.5, 0.5, 0.3, w, k.reg, limits_for(r)).accepted, "nor is standing in the air off it");
        r.down = 0;
        MovementState up = s;
        up.ground_y      = 0.5;
        check(!check_move(up, 5.0 - 0.31, 2.5, 0.5, 0.3, w, k.reg, limits_for(r)).accepted,
              "and one that falls the world's way does not climb it");
    }

    // ----------------------------------------------------------------- turning
    {
        Kinds k;
        make(k, 0);
        World w;
        for (int x = -8; x < 8; ++x)
            for (int z = -8; z < 8; ++z) {
                w.set_block(x, 0, z, k.stone);
                for (int y = 1; y < 8; ++y)
                    if (x == 3) w.set_block(x, y, z, k.stone);
            }
        MovementRules r;
        Player        p;
        p.pos = Vec3{2.7, 1.0, 0.5};   // toe to toe with the wall at x = 3, looking at it
        p.yaw = 1.5707963f;
        r.down = 3;
        player_turn(p, w, k.reg, r, 3);
        check(p.down == 3 && !box_hits_world(w, k.reg, body_box_down(3, p.pos, 0.3f, kPlayerHeight)),
              "turned to the wall it leant on, a body is clear of wall and floor");
        check(length(p.pos - Vec3{2.7, 1.9, 0.5}) < 1.3, "and near where it was");
        check(p.forward().y > 0.99, "looking ahead still, up the wall: its look went round with it");
        for (int i = 0; i < 60; ++i) player_update(p, w, k.reg, r, PlayerInput{}, 1.0f / 60.0f);
        check(p.on_ground && std::fabs(p.pos.x - 3.0) < 0.01, "it comes to stand on the wall");
        PlayerInput go;
        go.move_forward = 1.0f;
        const double from = p.pos.y;
        for (int i = 0; i < 60; ++i) player_update(p, w, k.reg, r, go, 1.0f / 60.0f);
        check(p.pos.y - from > 3.0 && p.on_ground, "and walks up it");

        // Far from the wall it is to fall to: it looks where it looked.
        Player far;
        far.pos = Vec3{-2.5, 1.0, 0.5};
        far.yaw = 1.5707963f, far.pitch = 0.2f;
        const Vec3 look = far.forward();
        player_turn(far, w, k.reg, r, 3);
        check(dot(far.forward(), look) > 0.99, "falling to a wall from afar it goes on looking at it");
        check(far.ahead().y > 0.99, "with what was up ahead of it, so the picture does not spin");
        for (int i = 0; i < 120; ++i) player_update(far, w, k.reg, r, PlayerInput{}, 1.0f / 60.0f);
        check(far.on_ground && std::fabs(far.pos.x - 3.0) < 0.01, "and lands on it");

        // Turned back by the floor while it looked at the wall under it: at the
        // wall still, and not at the floor.
        Player back;
        back.pos = Vec3{2.5, 1.9, 0.5}, back.down = 3;
        back.pitch = -1.55f;
        r.down = 0;
        player_turn(back, w, k.reg, r, 0);
        check(back.down == 0 && back.forward().x > 0.99, "turned back by the floor it does not heed, it goes on looking at the wall");

        // From a floor to the ceiling over it: where it is, turned over.
        Player c;
        c.pos = Vec3{0.5, 1.0, 0.5};
        r.down = 1;
        player_turn(c, w, k.reg, r, 1);
        check(length(c.pos - Vec3{0.5, 2.8, 0.5}) < 1e-6 && length(c.eye() - Vec3{0.5, 2.8 - 1.62, 0.5}) < 1e-6,
              "turned upside down in place, its feet where its head was");

        // Where there is no room to lie down there is none to stand on a wall.
        World shaft;
        for (int y = 0; y < 12; ++y)
            for (int x = -2; x <= 2; ++x)
                for (int z = -2; z <= 2; ++z)
                    if (y == 0 || x != 0 || z != 0) shaft.set_block(x, y, z, k.stone);
        Vec3 feet{0.5, 1.0, 0.5};
        check(!turn_down(shaft, k.reg, feet, 0, 3, 0.3f, kPlayerHeight, 1.0f) && same(feet, Vec3{0.5, 1.0, 0.5}),
              "in a shaft one wide there is no room to turn to its side");
    }

    std::printf(g_failures == 0 ? "\nALL PASS\n" : "\n%d FAILED\n", g_failures);
    return g_failures == 0 ? 0 : 1;
}
