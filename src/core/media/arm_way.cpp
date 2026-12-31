// Arms that go round the body and not through it, between one clip and the next
// (way_round, gltf.h).

#include "core/media/gltf.h"

#include <algorithm>
#include <array>
#include <cmath>

namespace cnp {

namespace {

constexpr int kAxes = ArmReach::kAxes;

// Half of the 26 ways out of a cube through its faces, edges and corners.
const std::array<Vec3, kAxes> &axes()
{
    static const std::array<Vec3, kAxes> all = [] {
        std::array<Vec3, kAxes> a{};
        int                     n = 0;
        for (int x = -1; x <= 1; ++x)
            for (int y = -1; y <= 1; ++y)
                for (int z = -1; z <= 1; ++z)
                    if (x * 9 + y * 3 + z > 0) a[(size_t)n++] = normalize(Vec3{(double)x, (double)y, (double)z});
        return a;
    }();
    return all;
}

// Where a joint stands: three columns, and its place.
struct Frame {
    float x[3], y[3], z[3], at[3];

    Vec3 point(const Vec3 &p) const
    {
        const float a = (float)p.x, b = (float)p.y, c = (float)p.z;
        return Vec3{x[0] * a + y[0] * b + z[0] * c + at[0], x[1] * a + y[1] * b + z[1] * c + at[1],
                    x[2] * a + y[2] * b + z[2] * c + at[2]};
    }
};

Frame frame_of(const float *m)   // a 4x4, column major
{
    Frame f;
    for (int i = 0; i < 3; ++i) f.x[i] = m[i], f.y[i] = m[4 + i], f.z[i] = m[8 + i], f.at[i] = m[12 + i];
    return f;
}

Frame under(const Frame &p, const float *trs)
{
    const float x = trs[3], y = trs[4], z = trs[5], w = trs[6];
    const float r[9] = {1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w),
                        2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w),
                        2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)};
    Frame f;
    for (int i = 0; i < 3; ++i) {
        f.x[i]  = (p.x[i] * r[0] + p.y[i] * r[1] + p.z[i] * r[2]) * trs[7];
        f.y[i]  = (p.x[i] * r[3] + p.y[i] * r[4] + p.z[i] * r[5]) * trs[8];
        f.z[i]  = (p.x[i] * r[6] + p.y[i] * r[7] + p.z[i] * r[8]) * trs[9];
        f.at[i] = p.x[i] * trs[0] + p.y[i] * trs[1] + p.z[i] * trs[2] + p.at[i];
    }
    return f;
}

// The trunk of a pose, ready to have points tried in it: for each bone and
// each of its axes, how far along it a point of the world is, and the two ends.
struct Trunk {
    struct Plane { float n[3], lo, hi; };
    std::vector<std::array<Plane, kAxes>> bones;

    // How deep the point is in the deepest of them; 0 outside.
    float deep(const Vec3 &p) const
    {
        const float x = (float)p.x, y = (float)p.y, z = (float)p.z;
        float       most = 0.0f;
        for (const auto &bone : bones) {
            float in = 1e9f;
            for (const Plane &a : bone) {
                const float d = a.n[0] * x + a.n[1] * y + a.n[2] * z;
                in            = std::min(in, std::min(d - a.lo, a.hi - d));
                if (in <= most) break;
            }
            most = std::max(most, in);
        }
        return most;
    }
};

struct Posed {
    std::vector<float> trs;
    std::vector<Frame> at;   // the joints of reach.order, by joint
    Trunk              trunk;
};

void put_together(const SkinnedModel &m, Posed &p, bool trunk)
{
    p.at.resize((size_t)m.joint_count);
    for (int j : m.reach.order) {
        const int up = m.joint_parent[(size_t)j];
        p.at[(size_t)j] = under(up >= 0 ? p.at[(size_t)up] : frame_of(&m.joint_base[(size_t)j * 16]), &p.trs[(size_t)j * 10]);
    }
    if (!trunk) return;
    p.trunk.bones.resize(m.reach.trunk.size());
    for (size_t b = 0; b < m.reach.trunk.size(); ++b) {
        const ArmReach::Bone &bone = m.reach.trunk[b];
        const Frame          &f    = p.at[(size_t)bone.joint];
        const float grown = std::max(std::sqrt(f.x[0] * f.x[0] + f.x[1] * f.x[1] + f.x[2] * f.x[2]), 1e-6f);
        for (int k = 0; k < kAxes; ++k) {
            const Vec3   &a  = axes()[(size_t)k];
            Trunk::Plane &pl = p.trunk.bones[b][(size_t)k];
            float         d  = 0.0f;
            for (int i = 0; i < 3; ++i) {
                pl.n[i] = (f.x[i] * (float)a.x + f.y[i] * (float)a.y + f.z[i] * (float)a.z) / grown;
                d += pl.n[i] * f.at[i];
            }
            pl.lo = d + bone.lo[k] * grown;
            pl.hi = d + bone.hi[k] * grown;
        }
    }
}

// How deep an arm is, given where its three bones stand.
float arm_deep(const ArmReach::Arm &arm, const Frame &fore, const Frame &hand, const Trunk &trunk, float enough)
{
    float most = 0.0f;
    for (const ArmReach::Point &p : arm.points) {
        most = std::max(most, trunk.deep((p.joint == arm.hand ? hand : fore).point(p.at)));
        if (most > enough) break;
    }
    return most;
}

float arm_deep(const SkinnedModel &m, int side, const Posed &p, const Trunk &trunk)
{
    const ArmReach::Arm &arm = m.reach.arm[side];
    return arm_deep(arm, p.at[(size_t)arm.fore], p.at[(size_t)arm.hand], trunk, 1e9f);
}

} // namespace

void measure_reach(SkinnedModel &m)
{
    m.reach = ArmReach{};
    if (!m.skinned() || m.joint_inverse_bind.size() < (size_t)m.joint_count * 16) return;
    const auto joint = [&](const std::string &name) {
        for (int j = 0; j < m.joint_count; ++j)
            if (m.joint_names[(size_t)j] == name) return j;
        return -1;
    };
    ArmReach r;
    for (int side = 0; side < 2; ++side) {
        const char *end = side == 0 ? "_L" : "_R";
        ArmReach::Arm &a = r.arm[side];
        a.upper = joint(std::string("upper_arm") + end);
        a.fore  = joint(std::string("forearm") + end);
        a.hand  = joint(std::string("hand") + end);
        // One bone straight after another, as a person's are: anything else is not turned.
        if (a.upper < 0 || a.fore < 0 || a.hand < 0 || m.joint_parent[(size_t)a.upper] < 0 ||
            m.joint_parent[(size_t)a.fore] != a.upper || m.joint_parent[(size_t)a.hand] != a.fore)
            return;
    }

    // What each bone carries, in its own frame: a vertex is of the bone it hangs from the most.
    std::vector<std::vector<Vec3>> carried((size_t)m.joint_count);
    for (const SkinVertex &v : m.vertices) {
        int most = 0;
        for (int k = 1; k < 4; ++k)
            if (v.weights[k] > v.weights[most]) most = k;
        if (const int j = v.joints[most]; j < m.joint_count)
            carried[(size_t)j].push_back(frame_of(&m.joint_inverse_bind[(size_t)j * 16]).point(Vec3{v.pos[0], v.pos[1], v.pos[2]}));
    }
    for (const char *name : {"chest", "spine", "hips", "head", "neck"}) {
        const int j = joint(name);
        if (j < 0 || carried[(size_t)j].size() < 8) continue;
        ArmReach::Bone b;
        b.joint = j;
        for (int k = 0; k < kAxes; ++k) {
            b.lo[k] = 1e9f, b.hi[k] = -1e9f;
            for (const Vec3 &p : carried[(size_t)j]) {
                const float d = (float)dot(p, axes()[(size_t)k]);
                b.lo[k] = std::min(b.lo[k], d), b.hi[k] = std::max(b.hi[k], d);
            }
        }
        r.trunk.push_back(b);
    }
    if (r.trunk.empty()) return;

    for (ArmReach::Arm &a : r.arm) {
        const Vec3 shoulder = m.joint_rest[(size_t)a.upper], middle = m.joint_rest[(size_t)r.trunk[0].joint];
        a.side = shoulder.x < middle.x ? -1.0f : 1.0f;
        // Along the forearm: the third of it by the elbow is beside the ribs when an arm hangs.
        const Vec3 wrist = frame_of(&m.joint_inverse_bind[(size_t)a.fore * 16]).point(m.joint_rest[(size_t)a.hand]);
        const double from = dot(wrist, wrist) / 3.0;
        for (const int j : {a.hand, a.fore}) {
            std::vector<Vec3> &of = carried[(size_t)j];
            if (j == a.fore) std::erase_if(of, [&](const Vec3 &p) { return dot(p, wrist) < from; });
            std::vector<size_t> far;
            for (const Vec3 &axis : axes())
                for (const double sign : {1.0, -1.0}) {
                    size_t best = 0;
                    for (size_t i = 1; i < of.size(); ++i)
                        if (dot(of[i] - of[best], axis) * sign > 0.0) best = i;
                    if (!of.empty()) far.push_back(best);
                }
            std::sort(far.begin(), far.end());
            far.erase(std::unique(far.begin(), far.end()), far.end());
            for (size_t i : far) a.points.push_back({j, of[i]});
        }
        if (a.points.empty()) return;
    }

    std::vector<char> in((size_t)m.joint_count, 0);
    const auto        add = [&](auto &&self, int j) -> void {
        if (j < 0 || in[(size_t)j]) return;
        in[(size_t)j] = 1;
        self(self, m.joint_parent[(size_t)j]);
        r.order.push_back(j);
    };
    for (const ArmReach::Bone &b : r.trunk) add(add, b.joint);
    for (const ArmReach::Arm &a : r.arm) add(add, a.hand);

    r.centimetre = (float)(m.max.y - m.min.y) / 135.7f;   // the robot's 1.357
    m.reach      = std::move(r);
}

void arms_in_body(const SkinnedModel &m, const ClipAt *layers, int count, float out[2])
{
    out[0] = out[1] = 0.0f;
    if (!m.reach.known()) return;
    Posed p;
    lay_clips(m, layers, count, p.trs);
    put_together(m, p, true);
    for (int side = 0; side < 2; ++side) out[side] = arm_deep(m, side, p, p.trunk) / m.reach.centimetre;
}

void way_round(const SkinnedModel &m, const std::function<int(float f, ClipAt out[3])> &layers, ArmWay out[2])
{
    out[0] = out[1] = ArmWay{};
    if (!m.reach.known()) return;

    constexpr int kLooks = 11;         // moments of the passing looked at
    const float   cm     = m.reach.centimetre;
    const float   kBad = 1.0f * cm, kGood = 0.5f * cm;   // deeper than this is mended, and to within this

    // At each of them the pose left, the one gone to and the one between.
    Posed one[kLooks], two[kLooks], mid[kLooks];
    float weight[kLooks];
    for (int k = 0; k < kLooks; ++k) {
        std::array<ClipAt, 3> at;
        const int             count = layers((float)(k + 1) / (float)(kLooks + 1), at.data());
        if (count < 1) return;
        ClipAt &passing = at[(size_t)count - 1];
        passing.way[0] = passing.way[1] = ArmWay{};
        weight[k]      = passing.weight;
        passing.weight = 0.0f;
        lay_clips(m, at.data(), count, one[k].trs);
        passing.weight = 1.0f;
        lay_clips(m, at.data(), count, two[k].trs);
    }

    // Which way round each arm sets out, the short one, and whether the short
    // one is the other before it is there.
    const auto along = [&](const Posed &a, const Posed &b, int j) {
        const float *p = &a.trs[(size_t)j * 10 + 3], *q = &b.trs[(size_t)j * 10 + 3];
        return p[0] * q[0] + p[1] * q[1] + p[2] * q[2] + p[3] * q[3];
    };
    for (int side = 0; side < 2; ++side) {
        const int j     = m.reach.arm[side].upper;
        float     least = 1.0f;
        for (int k = 0; k < kLooks; ++k) least = std::min(least, std::fabs(along(one[k], two[k], j)));
        if (least > 0.35f) continue;   // never near half a turn: there is only one short way
        const float turned = along(one[0], two[0], j) < 0.0f ? -1.0f : 1.0f;
        for (int i = 0; i < 4; ++i) {
            out[side].from[i] = one[0].trs[(size_t)j * 10 + 3 + (size_t)i];
            out[side].to[i]   = two[0].trs[(size_t)j * 10 + 3 + (size_t)i] * turned;
        }
    }

    float deep[2][kLooks], let[2][kLooks];
    bool  bad[2] = {false, false};
    for (int k = 0; k < kLooks; ++k) {
        mid[k].trs = one[k].trs;
        for (int j : m.reach.order) {
            float *into = &mid[k].trs[(size_t)j * 10];
            const bool arm = j == m.reach.arm[0].upper || j == m.reach.arm[1].upper;
            blend_arm(into, &two[k].trs[(size_t)j * 10], weight[k], arm ? out[j == m.reach.arm[1].upper] : ArmWay{});
        }
        put_together(m, mid[k], true);
        for (int side = 0; side < 2; ++side) {
            deep[side][k] = arm_deep(m, side, mid[k], mid[k].trunk);
            bad[side]     = bad[side] || deep[side][k] > kBad;
        }
    }
    if (!bad[0] && !bad[1]) return;

    // As deep as either clip has it about that moment is not this passing's doing.
    float own[2][kLooks];
    for (int k = 0; k < kLooks; ++k) {
        put_together(m, one[k], true);
        put_together(m, two[k], true);
        for (int side = 0; side < 2; ++side)
            own[side][k] = std::max(arm_deep(m, side, one[k], one[k].trunk), arm_deep(m, side, two[k], two[k].trunk));
    }
    for (int side = 0; side < 2; ++side)
        for (int k = 0; k < kLooks; ++k)
            let[side][k] = std::max({own[side][std::max(k - 1, 0)], own[side][k], own[side][std::min(k + 1, kLooks - 1)]});

    for (int side = 0; side < 2; ++side) {
        if (!bad[side]) continue;
        const ArmReach::Arm &arm  = m.reach.arm[side];
        const int            from = m.joint_parent[(size_t)arm.upper];
        const Frame          bound = frame_of(&m.joint_inverse_bind[(size_t)from * 16]);

        // How much deeper than it may the arm goes by this way, the worst of
        // the moments, `worst` and those about it first: what will not do is
        // known soonest there. No further than `enough`.
        const auto over = [&](const ArmWay &way, int &worst, float enough) {
            float     most = -1e9f;
            const int near = worst;
            for (int step = 0; step < 2 * kLooks && most <= enough; ++step) {
                const int k = near + (step % 2 ? (step + 1) / 2 : -step / 2);
                if (k < 0 || k >= kLooks) continue;
                float trs[10];
                std::copy_n(&one[k].trs[(size_t)arm.upper * 10], 10, trs);
                blend_arm(trs, &two[k].trs[(size_t)arm.upper * 10], weight[k], way);
                const Frame up   = under(mid[k].at[(size_t)from], trs);
                const Frame fore = under(up, &mid[k].trs[(size_t)arm.fore * 10]);
                const Frame hand = under(fore, &mid[k].trs[(size_t)arm.hand * 10]);
                const float more = arm_deep(arm, fore, hand, mid[k].trunk, let[side][k] + enough) - let[side][k];
                if (more > most) most = more, worst = k;
            }
            return most;
        };

        // The least turn that will do, out of any side of the body, for an arm
        // going the way round `plain` says; if none does it all, the one that
        // leaves the least.
        constexpr float kStep = 0.15f, kMost = 1.35f;
        const auto      search = [&](const ArmWay &plain, ArmWay &best) {
            int   worst = kLooks / 2;
            float left  = over(plain, worst, 1e9f);
            best        = plain;
            if (left <= kBad) return left;

            // The hand from the shoulder, in the frame the arm hangs in, where it is worst.
            const Frame still{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}, {0, 0, 0}};
            float       trs[10];
            std::copy_n(&one[worst].trs[(size_t)arm.upper * 10], 10, trs);
            blend_arm(trs, &two[worst].trs[(size_t)arm.upper * 10], weight[worst], plain);
            const Frame up = under(still, trs);
            const Frame at = under(under(up, &mid[worst].trs[(size_t)arm.fore * 10]), &mid[worst].trs[(size_t)arm.hand * 10]);
            const Vec3  hand{at.at[0] - up.at[0], at.at[1] - up.at[1], at.at[2] - up.at[2]};

            float       least = kMost + kStep;
            const float s     = arm.side;
            const Vec3  ways[] = {{s, 0, 0}, {s, 0, 1}, {s, 0, -1}, {0, 0, 1}, {0, 0, -1}, {s, 1, 0}, {s, 1, 1},
                                  {s, 1, -1}, {s, -1, 0}, {s, -1, 1}, {s, -1, -1}, {0, 1, 1}, {0, 1, -1}, {0, -1, 1}, {0, -1, -1}};
            const int   there = worst;
            for (const Vec3 &w : ways) {
                const Vec3 to   = bound.point(w) - bound.point(Vec3{});
                Vec3       axis = cross(hand, to);
                if (length(axis) < 1e-6) continue;
                axis = normalize(axis);
                for (float a = kStep; a < least - 1e-3f; a += kStep) {
                    ArmWay way  = plain;
                    way.turn[0] = (float)axis.x * a, way.turn[1] = (float)axis.y * a, way.turn[2] = (float)axis.z * a;
                    int         k     = there;
                    const bool  found = least <= kMost;
                    const float more  = over(way, k, found ? kGood : std::max(kGood, left));
                    if (more > kGood && (found || more >= left - 0.1f * cm)) continue;
                    if (more <= kGood) least = a;
                    left = more, best = way, worst = k;
                    if (more <= kGood) break;
                }
            }

            // Not all out of it with one plain turn: felt for from there, a
            // little of this and of that at a time, earlier and later too.
            const auto size = [](const ArmWay &w) {
                float sum = 0.0f;
                for (int i = 0; i < 3; ++i) sum += w.turn[i] * w.turn[i] + w.late[i] * w.late[i];
                return std::sqrt(sum);
            };
            for (float step = 0.3f; step > 0.04f && left > kGood; step *= 0.5f)
                for (int i = 0, idle = 0; idle < 12 && left > kGood; i = (i + 1) % 12, ++idle) {
                    ArmWay way = best;
                    (i < 6 ? way.turn : way.late)[i % 3] += i % 6 < 3 ? step : -step;
                    if (size(way) > kMost + 0.3f) continue;
                    int         k    = worst;
                    const float more = over(way, k, left);
                    if (more >= left - 0.02f * cm) continue;
                    left = more, best = way, worst = k, idle = -1;
                }
            return left;
        };

        ArmWay      plain = out[side], best, other;
        const float left  = search(plain, best);
        out[side]         = best;
        const float *f    = plain.from;
        if (left > kBad && f[0] * f[0] + f[1] * f[1] + f[2] * f[2] + f[3] * f[3] > 0.0f) {
            // About half a turn away: the other way round is as short.
            for (float &q : plain.to) q = -q;
            if (search(plain, other) < left - kGood) out[side] = other;
        }
    }
}

} // namespace cnp
