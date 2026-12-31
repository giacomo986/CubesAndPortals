// Between one clip and the next no hand goes through the body (way_round):
// every body a player wears, from and to what a body does the most, every clip
// of the robot's.
//
//   cnp_arm_way_test BODY.gltf [OTHER.gltf ...]       the first lends its clips
//   cnp_arm_way_test --all ...                        every pair told, none failed
//
// The trunk is measured as the smallest box with 26 faces round each bone's
// vertices, so a centimetre "in the body" is often still in the air before it.

#include "core/media/gltf.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

using namespace cnp;

namespace {

// As the client lends the robot's clips to a body without any (borrow_clips).
void borrow(SkinnedModel &to, const SkinnedModel &from)
{
    for (const ModelClip &c : from.clips) {
        ModelClip mine;
        mine.name = c.name, mine.duration = c.duration;
        for (const ClipChannel &ch : c.channels)
            for (int k = 0; k < to.joint_count; ++k)
                if (to.joint_names[(size_t)k] == from.joint_names[(size_t)ch.joint]) {
                    mine.channels.push_back(ch);
                    mine.channels.back().joint = k;
                }
        to.clips.push_back(std::move(mine));
    }
}

struct Told { float before = 0.0f, after = 0.0f, when = 0.0f; char side = ' '; ArmWay way[2]; };

// The worst either arm is in the body over what the two clips have themselves,
// centimetres, with the ways and without.
Told passing(const SkinnedModel &m, int a, int b, float began, float fade, double &spent)
{
    const auto when = [&](int c, float t) {
        const float d = m.clips[(size_t)c].duration;
        return d > 0.0f ? std::fmod(t, d) : 0.0f;
    };
    const auto layers = [&](float f, ClipAt out[3]) {
        out[0] = ClipAt{a, when(a, began + f * fade), 1.0f};
        out[1] = ClipAt{b, when(b, f * fade), f};
        return 2;
    };
    ArmWay     way[2];
    const auto t0 = std::chrono::steady_clock::now();
    way_round(m, layers, way);
    spent += std::chrono::duration<double, std::micro>(std::chrono::steady_clock::now() - t0).count();
    Told  told;
    float bare[21][2], own[21][2], round[21][2];
    for (int i = 0; i <= 20; ++i) {
        ClipAt at[3];
        layers((float)i / 20.0f, at);
        arms_in_body(m, at, 2, bare[i]);
        at[1].way[0] = way[0], at[1].way[1] = way[1];
        arms_in_body(m, at, 2, round[i]);
        float one[2], two[2];
        at[1].weight = 0.0f;
        arms_in_body(m, at, 2, one);
        at[1].weight = 1.0f;
        arms_in_body(m, at, 2, two);
        for (int s = 0; s < 2; ++s) own[i][s] = std::max(one[s], two[s]);
    }
    for (int i = 1; i < 20; ++i)
        for (int s = 0; s < 2; ++s) {
            float let = 0.0f;   // about that moment: a tenth of the passing either way
            for (int k = std::max(i - 2, 0); k <= std::min(i + 2, 20); ++k) let = std::max(let, own[k][s]);
            told.before = std::max(told.before, bare[i][s] - let);
            if (round[i][s] - let > told.after) told.after = round[i][s] - let, told.when = (float)i / 20.0f, told.side = "LR"[s];
        }
    told.way[0] = way[0], told.way[1] = way[1];
    return told;
}

constexpr float kThrough = 1.5f;   // cm: seen to go in

// Every passing between a clip a body does the most and any other; false if
// too much of it still goes through.
bool body(const char *file, const SkinnedModel &lender, bool all, std::string &said)
{
    static const char *const base[] = {"idle", "walk", "run", "jump_loop", "crouch_idle", "crouch_walk", "swim", "swim_idle", "fly_hover"};
    // What a hand does all day, and has to look right: a tool taken up and put down.
    static const char *const work[] = {"mine", "chop", "dig", "sword_slash"};
    SkinnedModel m;
    std::string  why;
    if (!load_gltf(file, m, why)) { said = std::string("FAIL ") + file + ": " + why + "\n"; return false; }
    if (m.clips.empty()) borrow(m, lender);
    measure_reach(m);
    if (!m.reach.known()) { said = std::string(file) + ": no person's arms\n"; return all; }

    int         pairs = 0, bad = 0, still = 0;
    float       worst = 0.0f, worst_work = 0.0f, was = 0.0f;
    double      spent = 0.0;
    std::string who;
    char        line[320];
    const auto  is = [&](int c, const auto &names) {
        return std::any_of(std::begin(names), std::end(names), [&](const char *n) { return m.clips[(size_t)c].name == n; });
    };
    const int phases = all ? 4 : 2;
    for (int a = 0; a < (int)m.clips.size(); ++a)
        for (int b = 0; b < (int)m.clips.size(); ++b) {
            if (a == b || (!is(a, base) && !is(b, base))) continue;
            for (int ph = 0; ph < phases; ++ph) {
                const Told t = passing(m, a, b, m.clips[(size_t)a].duration * (float)ph / (float)phases, 0.2f, spent);
                ++pairs, bad += t.before > kThrough, still += t.after > kThrough;
                was = std::max(was, t.before);
                const std::string both = m.clips[(size_t)a].name + " -> " + m.clips[(size_t)b].name;
                if (t.after > worst) worst = t.after, who = both;
                if (is(a, work) || is(b, work)) worst_work = std::max(worst_work, t.after);
                if (all && t.after > kThrough) {
                    std::snprintf(line, sizeof line, "    %-36s from %d/%d: %5.1f cm, was %5.1f (%c at %.2f)\n", both.c_str(), ph,
                                  phases, (double)t.after, (double)t.before, t.side, (double)t.when);
                    said += line;
                }
            }
        }
    const char *name = std::strrchr(file, '/');
    const bool  good = still * 3 <= bad && worst_work <= 3.0f;
    std::snprintf(line, sizeof line,
                  "%s %-20s %5d passings, %4d through the body (up to %4.1f cm); now %3d, the worst %4.1f cm (%s); with a tool %3.1f; %.0f us each\n",
                  good ? "ok  " : "FAIL", name ? name + 1 : file, pairs, bad, (double)was, still, (double)worst, who.c_str(),
                  (double)worst_work, spent / std::max(pairs, 1));
    said += line;
    return good;
}

} // namespace

int main(int argc, char **argv)
{
    const bool                      all = argc > 1 && std::strcmp(argv[1], "--all") == 0;
    const std::vector<const char *> files(argv + (all ? 2 : 1), argv + argc);
    if (files.empty()) { std::printf("which bodies?\n"); return 1; }
    SkinnedModel lender;
    std::string  why;
    if (!load_gltf(files[0], lender, why)) { std::printf("FAIL %s: %s\n", files[0], why.c_str()); return 1; }

    // A thread a body, six at a time.
    std::vector<std::string> said(files.size());
    std::vector<char>        good(files.size(), 0);
    for (size_t first = 0; first < files.size(); first += 6) {
        std::vector<std::thread> at_work;
        for (size_t i = first; i < std::min(first + 6, files.size()); ++i)
            at_work.emplace_back([&, i] { good[i] = body(files[i], lender, all, said[i]); });
        for (std::thread &t : at_work) t.join();
    }
    for (const std::string &s : said) std::printf("%s", s.c_str());
    return all || std::all_of(good.begin(), good.end(), [](char g) { return g != 0; }) ? 0 : 1;
}
