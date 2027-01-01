#include "core/physics/down.h"

#include <algorithm>
#include <cmath>

namespace cnp {

uint8_t down_of(Vec3 way)
{
    const double ax = std::fabs(way.x), ay = std::fabs(way.y), az = std::fabs(way.z);
    if (!(ax + ay + az > 1e-9)) return 0;
    if (ay >= ax && ay >= az) return way.y < 0.0 ? 0 : 1;
    if (ax >= az) return way.x < 0.0 ? 2 : 3;
    return way.z < 0.0 ? 4 : 5;
}

bool turn_down(const World &world, const NodeRegistry &reg, Vec3 &feet, uint8_t from, uint8_t to,
               float half_width, float height, float reach)
{
    const TurnedWorld seen(world, to);
    const Vec3        middle = feet + down_up(from) * (height * 0.5);
    const Vec3        at     = down_in(to, middle) - Vec3{0.0, height * 0.5, 0.0};

    const auto clear = [&](Vec3 p) { return !box_hits_world(seen, reg, body_box(p, half_width, 0.0f, height)); };
    if (clear(at)) {
        feet = down_out(to, at);
        return true;
    }
    // Whichever clear place is nearest: a body that stood by a wall and falls
    // to it from now on is head and shoulders in it. A coarse look over the
    // whole reach, four steps a side, and a fine one about the best of them.
    const double coarse = (double)reach / 4.0, fine = coarse / 5.0, start = 3.0 * (double)reach * reach + 1.0;
    double       least  = start;
    const auto   search = [&](Vec3 o, int half, double step) {
        Vec3 found = o;
        for (int y = -half; y <= half; ++y)
            for (int x = -half; x <= half; ++x)
                for (int z = -half; z <= half; ++z) {
                    const Vec3   d  = o + Vec3{x * step, y * step, z * step};
                    const double l2 = length_sq(d);
                    if (l2 >= least || !clear(at + d)) continue;
                    least = l2;
                    found = d;
                }
        return found;
    };
    Vec3 best = search(Vec3{}, 4, coarse);
    if (least >= start) return false;
    best = search(best, 5, fine);
    feet = down_out(to, at + best);
    return true;
}

void down_look(uint8_t down, Vec3 look, Vec3 heading, float &yaw, float &pitch)
{
    Vec3 l = down_in(down, normalize(look));
    pitch  = (float)std::asin(std::clamp(l.y, -1.0, 1.0));
    if (std::hypot(l.x, l.z) < 0.05) l = down_in(down, heading) * (l.y < 0.0 ? 1.0 : -1.0);
    if (std::hypot(l.x, l.z) > 1e-6) yaw = (float)std::atan2(l.x, -l.z);
}

} // namespace cnp
