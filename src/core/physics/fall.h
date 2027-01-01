#pragma once

// What a fall costs, and how a body that is not simulated is seen to take one.
//
// The second half is the interesting one. This server does not simulate
// physics -- it VALIDATES claims (see MovementLimits) -- so there is no
// velocity here to read and no moment where a body is told it has landed. What
// there is, is a stream of positions, and a fall is what they describe: going
// down for a while, and then stopping.
//
// Written here rather than in the server so that the single-process client
// asks the same question. That loop DOES have a velocity and could work it out
// its own way, and then there would be two rules for what a fall is and two
// answers to how far this one was.

#include <cstdint>

namespace cnp {

// How far a body may fall for nothing.
//
// Three nodes. Two is the height of a doorway and of every ledge in a built
// world, and taking damage for stepping off one would make walking around
// hurt; four would make a two-storey drop free, which is most of the falls a
// player takes on purpose.
inline constexpr float kSafeFall = 3.0f;

// Below which there is no world left to fall through.
//
// Bedrock closes the ordinary way out, but an opening put somewhere silly finds
// another, and falling forever is the one failure a player cannot recover from
// without a menu this engine does not have. Sixteen nodes under the bottom of
// the world: far enough that it is not reached by mistake, near enough that the
// fall is over in a second.
// Under mods/deep's hollows (to y -61) on a world of depth 0; under the
// bedrock chunk of a deeper one.
// The same for a body that falls sideways or up (core.body_gravity), where a
// world has no below: this far in one fall and it is off the world.
inline constexpr float kSideFall = 128.0f;

inline float below_world(int depth) { return depth > 0 ? -(float)depth - 48.0f : -80.0f; }

// One point per node past the free three, rounded down.
//
// Down, so that a fall of three and a bit is still free: the boundary is
// crossed by falling FURTHER, not by landing on a slope. A fall of twenty-three
// takes twenty, which is a full bar -- so there is a height that kills, and it
// is a height a player can learn.
uint16_t fall_damage(float distance, float free = kSafeFall);

// The same for a body that moves by these rules (core.movement): a fall costs
// by how fast it ends and not by how long it was, so a tenth of the gravity is
// a tenth of the fall; a body four times as big falls four of its own nodes for
// one; and nobody is hurt by coming down from their own jump, however high.
struct MovementRules;
uint16_t fall_cost(const MovementRules &rules, float distance);

// Watching a body fall, from its positions alone.
struct FallWatch {
    double top    = 0.0;    // the highest it has been since it last stopped going down
    double last   = 0.0;    // where it was on the previous sample
    bool  started = false;  // whether the two above mean anything yet

    // How high something else threw it (fall_lift), which it comes down from
    // for nothing. Until it has been in the air and lands.
    float lifted = 0.0f;
    bool  aloft  = false;
};

// One position sample.
//
// Returns how far the body fell if this sample LANDED it, and zero otherwise --
// so a caller feeds it every position and asks nothing else.
//
// "Landed" is having something under the feet (`ground`), or having stopped
// going down, for a caller that cannot tell and for a body off the ground again
// before the next sample. Not the second alone: run down a stair, the samples
// go down all the way, and its foot charged for the whole of it. A body that is
// still descending is in the middle of a fall and is not charged for it yet.
float fall_step(FallWatch &w, double y, bool ground = false);

// Thrown up at `up` m/s by something that is not its own legs (a launch, a
// jump pad, a blow), under a gravity of `gravity` m/s^2: what it is lifted is
// not charged when it comes down. `whole` when that is all its speed from here
// on and not added to what it had: then the fall it was in is over too, unless
// it is thrown down.
void fall_lift(FallWatch &w, double y, float up, float gravity, bool whole);

// Come out of an opening at y, going down at `down` m/s: it has fallen as far
// as that speed takes, wherever it went in. By the height it went in at, a
// step through a door to a cellar was a fall down the cellar stairs.
void fall_carry(FallWatch &w, double y, float down, float gravity);

// Forgets the fall in progress, as though the body had always been here.
//
// For wherever something MOVES a body rather than the body moving: a respawn,
// the net under the world. A teleport is not a landing, and the drop that
// preceded it is not one this body took.
void fall_reset(FallWatch &w, double y);

} // namespace cnp
