// The client's cache of downloaded files, past its budget.
//
// What a session has been offered and found on disk must still be there when it
// comes to read it, however much of the same world arrives in between: it is
// told once that it has the file, and never asks for it again.

#include "core/media/media_cache.h"

#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>

#include <utime.h>

using namespace cnp;

namespace {

int g_failures = 0;

void check(bool cond, const char *what)
{
    std::printf(cond ? "  ok    %s\n" : "  FAIL  %s\n", what);
    if (!cond) ++g_failures;
}

std::vector<uint8_t> file(uint8_t seed) { return std::vector<uint8_t>(1000, seed); }

void make_old(const std::string &dir, const ContentHash &h, time_t when)
{
    const std::string hex = h.hex();
    utimbuf           t{when, when};
    ::utime((dir + "/" + hex.substr(0, 2) + "/" + hex).c_str(), &t);
}

}  // namespace

int main()
{
    char dir[] = "/tmp/cnp_media_cache_XXXXXX";
    if (!::mkdtemp(dir)) return 1;
    std::string err;

    const std::vector<uint8_t> kept = file(1), left = file(2);
    const ContentHash          kept_h = hash_content(kept), left_h = hash_content(left);
    {
        MediaCache before;
        check(before.open(dir, err, 10000), "a cache opens");
        check(before.store(kept_h, kept, err) && before.store(left_h, left, err), "two files are stored");
    }
    make_old(dir, kept_h, 1000);   // the first that would go
    make_old(dir, left_h, 2000);

    MediaCache now;
    check(now.open(dir, err, 10000), "and opens again, in another session");
    check(now.keep(kept_h), "a file offered is found");
    check(!now.keep(hash_content(file(99))), "one that is not there is not");
    for (uint8_t i = 10; i < 22; ++i) {
        const std::vector<uint8_t> f = file(i);
        now.store(hash_content(f), f, err);
    }
    std::vector<uint8_t> out;
    check(now.load(kept_h, out) && out == kept, "it is still there once the rest has gone past the budget");
    check(!now.has(left_h), "and what nobody was offered made room");

    const std::string clean = std::string("rm -rf ") + dir;
    if (std::system(clean.c_str()) != 0) return 1;
    std::printf(g_failures ? "FAILED: %d\n" : "all passed\n", g_failures);
    return g_failures ? 1 : 0;
}
