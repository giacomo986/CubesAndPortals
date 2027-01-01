#pragma once

#include "core/physics/aabb.h"
#include "core/registry/node_shape.h"
#include "core/voxel/chunk.h"

#include <cstdint>

// Which way a body falls (core.body_gravity): one of the six ways along the
// axes, 0 the world's own.
//
// Everything a body does -- walk, jump, step up, hang from a ledge, swing on a
// rope -- is written with y up, and stays written so: a body that falls some
// other way is moved in a frame of its own, where its down IS -y, and the world
// it asks about is the same world turned (TurnedWorld). The turn is a quarter
// turn of the axes, a signed swap of coordinates: exact, however far from the
// origin, and a cell stays a cell.

namespace cnp {

//                                          0 -y  1 +y  2 -x  3 +x  4 -z  5 +z
inline constexpr uint8_t kDowns = 6;

// A direction or a place in the body's frame, as the world has it.
inline Vec3 down_out(uint8_t down, Vec3 v)
{
    switch (down) {
    case 1: return {v.x, -v.y, -v.z};
    case 2: return {v.y, -v.x, v.z};
    case 3: return {-v.y, v.x, v.z};
    case 4: return {v.x, -v.z, v.y};
    case 5: return {v.x, v.z, -v.y};
    default: return v;
    }
}

// And the other way: something of the world's in the body's frame.
inline Vec3 down_in(uint8_t down, Vec3 v)
{
    switch (down) {
    case 1: return {v.x, -v.y, -v.z};
    case 2: return {-v.y, v.x, v.z};
    case 3: return {v.y, -v.x, v.z};
    case 4: return {v.x, v.z, -v.y};
    case 5: return {v.x, -v.z, v.y};
    default: return v;
    }
}

inline Vec3 down_up(uint8_t down) { return down_out(down, Vec3{0.0, 1.0, 0.0}); }

// The way nearest to (x, y, z), or 0 for no direction at all.
uint8_t down_of(Vec3 way);

inline AABB down_box(const Vec3 &a, const Vec3 &b)
{
    return AABB{Vec3{a.x < b.x ? a.x : b.x, a.y < b.y ? a.y : b.y, a.z < b.z ? a.z : b.z},
                Vec3{a.x < b.x ? b.x : a.x, a.y < b.y ? b.y : a.y, a.z < b.z ? b.z : a.z}};
}
inline AABB down_out(uint8_t down, const AABB &b) { return down_box(down_out(down, b.min), down_out(down, b.max)); }
inline AABB down_in(uint8_t down, const AABB &b) { return down_box(down_in(down, b.min), down_in(down, b.max)); }

// The box of a body in the WORLD, whichever way it falls: what a hit, a block
// about to be placed or a stack to pick up is measured against.
inline AABB body_box_down(uint8_t down, Vec3 feet, float half_width, float height)
{
    return down_out(down, body_box(down_in(down, feet), half_width, 0.0f, height));
}

// Where a body's feet go when its down changes: turned about the middle of the
// body, and then to the nearest place its box is clear, `reach` away at most.
// False, and `feet` as it was, when there is no room near.
bool turn_down(const World &world, const NodeRegistry &reg, Vec3 &feet, uint8_t from, uint8_t to,
               float half_width, float height, float reach);

// The angles in the body's frame that look along `look` in the world, or as
// near as a head goes: straight up or down has no heading, and takes `heading`,
// a way in the world (what was up before the turn).
void down_look(uint8_t down, Vec3 look, Vec3 heading, float &yaw, float &pitch);

} // namespace cnp
