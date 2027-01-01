#include "core/physics/fall.h"

#include "core/physics/movement.h"

#include <algorithm>
#include <cmath>

namespace cnp {

uint16_t fall_damage(float distance, float free)
{
    if (distance <= free) return 0;

    const float over = distance - free;
    if (over >= 65535.0f) return 65535;   // a fall out of the sky is still a number

    // Ground is felt up to a tenth before the body rests on it (check_upright's
    // `below`): a fall of eight nodes may be told as 7.9, and is eight.
    return (uint16_t)(over + 0.12f);
}

uint16_t fall_cost(const MovementRules &rules, float distance)
{
    // The size out of the speeds (scaled_body puts it in), and back in as the
    // fall's own length for a big body; a small one pays by the node.
    const float scale = std::max(rules.scale, 1e-3f);
    const float usual = std::fabs(kGravity);
    const float pull  = std::fabs(rules.gravity) / scale / usual;
    const float jump  = rules.jump / scale;
    return fall_damage(distance * pull / std::max(1.0f, scale),
                       std::max(kSafeFall, jump * jump / (2.0f * usual) + 0.5f));
}

float fall_step(FallWatch &w, double y, bool ground)
{
    if (!w.started) {
        w.started = true;
        w.top     = y;
        w.last    = y;
        return 0.0f;
    }

    float fell = 0.0f;

    if (!ground && y < w.last) {
        // Still on the way down. `top` is where this fall began and stays put:
        // a fall is measured from where it started, not from the last sample.
    } else {
        // Stopped, or on the way up. Either way whatever fall was in progress
        // ends HERE, and how far it went is the difference from the top.
        fell  = std::max(0.0f, (float)(w.top - y) - w.lifted);   // rising past the old top is not a fall
        w.top = y;
        if (ground && w.aloft) w.lifted = 0.0f;   // not before it has left it: the throw is still on its way
    }
    if (!ground && w.lifted > 0.0f) w.aloft = true;

    w.last = y;
    return fell;
}

void fall_lift(FallWatch &w, double y, float up, float gravity, bool whole)
{
    if (up < 0.0f) return;
    const float had = w.lifted;
    if (whole) fall_reset(w, y);
    w.lifted = std::max(had, up * up / (2.0f * std::max(std::fabs(gravity), 0.1f)));
}

void fall_carry(FallWatch &w, double y, float down, float gravity)
{
    const float had = w.lifted;
    fall_reset(w, y);
    w.lifted = had;
    w.aloft  = had > 0.0f;
    if (down > 0.0f) w.top = y + down * down / (2.0f * std::max(std::fabs(gravity), 0.1f));
}

void fall_reset(FallWatch &w, double y)
{
    w.started = true;
    w.top     = y;
    w.last    = y;
    w.lifted  = 0.0f;
    w.aloft   = false;
}

} // namespace cnp
