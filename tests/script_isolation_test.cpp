// Isolation, as a gate rather than a claim.
//
// DESIGN.md 8, M2 exit test: "un mod che va in loop infinito viene interrotto
// senza fermare il server". That sentence has two halves and only the first one
// is easy. This test asserts both: the runaway mod dies, and every other mod in
// the process keeps stepping afterwards -- as does the one that exhausted its
// memory quota's neighbour, and the one whose manifest was refused.
//
// No GPU, no window, no world: the host is a stub that records what mods do, so
// this runs anywhere ctest runs.

#include "script/mod_host.h"

#include <chrono>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

using namespace cnp;

namespace {

int g_failures = 0;

void check(bool cond, const char *what)
{
    std::printf(cond ? "  ok    %s\n" : "  FAIL  %s\n", what);
    if (!cond) ++g_failures;
}

// The stub host. It answers the same script_host the engine fills in, and it
// remembers everything, which is what the assertions read.
struct StubWorld {
    std::vector<std::string> log;
    int  blocks_set  = 0;
    int  good_ticks  = 0;   // the control mod writes its tick count as a block x
    int  next_id     = 1;
    std::vector<std::string> registered;
    ModHost *mods = nullptr;   // for the event hooks, which go through its bus
};

void h_set_block(void *ud, int x, int y, int z, int id)
{
    StubWorld *w = static_cast<StubWorld *>(ud);
    w->blocks_set++;

    // `good` writes at (ticks, 0, 0). Recording the highest x it reached is how
    // the test knows it was still running at the end.
    const ModManifest *m = mod_host_current();
    if (m && m->name == "good" && y == 0 && z == 0 && x > w->good_ticks) w->good_ticks = x;
}

int h_get_block(void *ud, int x, int y, int z) { return 0; }

// The three doors into the event bus, as the server fills them in
// (src/server/main.cpp): what is defined and listened to is the running mod's.
int h_event_define(void *ud, const char *event, const script_field *fields, int count,
                   int cancellable, char *err, size_t err_size)
{
    StubWorld  *w = static_cast<StubWorld *>(ud);
    EventSchema schema;
    schema.name        = event ? event : "";
    schema.cancellable = cancellable != 0;
    schema.owner       = mod_host_current() ? mod_host_current()->name : "core";
    for (int i = 0; i < count; ++i) schema.fields.push_back(EventField{fields[i].name, fields[i].type});
    std::string e;
    if (w->mods->events().define(schema, e)) return 1;
    std::snprintf(err, err_size, "%s", e.c_str());
    return 0;
}

int h_event_on(void *ud, const char *event, int priority, int handler_ref, char *err,
               size_t err_size)
{
    StubWorld        *w     = static_cast<StubWorld *>(ud);
    const std::string owner = mod_host_current() ? mod_host_current()->name : "core";
    std::string       e;
    if (w->mods->events().on(event ? event : "", priority, mod_host_current_vm(), handler_ref,
                             owner, e))
        return 1;
    std::snprintf(err, err_size, "%s", e.c_str());
    return 0;
}

int h_event_emit(void *ud, const char *event, script_field *fields, int count,
                 int *out_cancelled, char *err, size_t err_size)
{
    StubWorld  *w         = static_cast<StubWorld *>(ud);
    bool        cancelled = false;
    std::string e;
    if (!w->mods->events().emit(event ? event : "", fields, count, &cancelled, e)) {
        std::snprintf(err, err_size, "%s", e.c_str());
        return 0;
    }
    if (out_cancelled) *out_cancelled = cancelled ? 1 : 0;
    return 1;
}

void h_set_portal(void *ud, int index, double x, double y, double z) {}

void h_log(void *ud, const char *message)
{
    StubWorld *w = static_cast<StubWorld *>(ud);
    const ModManifest *m = mod_host_current();
    w->log.push_back(std::string(m ? m->name : "?") + ": " + (message ? message : ""));
}

int h_register_node(void *ud, const char *name, int r, int g, int b, int solid, int light,
                    const char *turn, int dig_level, double hardness, const char *material)
{
    StubWorld *w = static_cast<StubWorld *>(ud);
    w->registered.push_back(name ? name : "");
    return w->next_id++;
}

int h_node_id(void *ud, const char *name) { return 0; }

int log_index(const StubWorld &w, const char *needle)
{
    for (size_t i = 0; i < w.log.size(); ++i) {
        if (w.log[i].find(needle) != std::string::npos) return (int)i;
    }
    return -1;
}

bool log_contains(const StubWorld &w, const char *needle)
{
    return log_index(w, needle) >= 0;
}

const Mod *find_mod(const ModHost &host, const char *name)
{
    for (const Mod &m : host.mods()) {
        if (m.manifest.name == name) return &m;
    }
    return nullptr;
}

void test_manifest_parsing()
{
    std::printf("manifest\n");

    ModManifest m;
    std::string err;
    check(mod_manifest_parse("name = a\n# comment\ncapabilities = os, debug\nmemory_kb = 4096\n",
                             m, err),
          "parses a well-formed manifest");
    check(m.name == "a" && m.capabilities.size() == 2 && m.memory_limit_bytes == 4096u * 1024u,
          "reads name, capability list and memory quota");

    ModManifest bad;
    check(!mod_manifest_parse("capabilities = os\n", bad, err), "refuses a manifest with no name");
    check(!mod_manifest_parse("name = a\ncapabilties = os\n", bad, err),
          "refuses an unknown key instead of ignoring it");

    ModManifest every;
    check(mod_manifest_parse("name = a\nrooms = all\n", every, err) && every.every_room,
          "reads rooms = all");
    check(!m.every_room, "a mod that says nothing about rooms stays where it is given");
    check(every.rooms.empty(), "rooms = all names no room in particular");
    ModManifest named;
    check(mod_manifest_parse("name = a\nrooms = backrooms, \tpocket\n", named, err) && named.every_room &&
              named.rooms.size() == 2 && named.rooms[0] == "backrooms" && named.rooms[1] == "pocket",
          "reads a list of room names");
    check(!mod_manifest_parse("name = a\nrooms = backrooms,,pocket\n", bad, err), "refuses an empty room name");
    check(!mod_manifest_parse("name = a\nrooms = backrooms, all\n", bad, err), "refuses all inside a list");

    std::vector<std::string> keep;
    check(mod_capability_globals({"os"}, keep, err) && keep.size() == 1, "grants os");
    check(!mod_capability_globals({"native"}, keep, err), "refuses native");
    check(!mod_capability_globals({"fs:read"}, keep, err), "refuses fs:read");
    check(!mod_capability_globals({"telepathy"}, keep, err), "refuses an unknown capability");
}

void test_isolation(const char *mods_dir)
{
    std::printf("\nloading %s\n", mods_dir);

    StubWorld world;

    script_host host{};
    host.set_block     = h_set_block;
    host.get_block     = h_get_block;
    host.set_portal    = h_set_portal;
    host.log           = h_log;
    host.register_node = h_register_node;
    host.node_id       = h_node_id;
    host.event_define  = h_event_define;
    host.event_on      = h_event_on;
    host.event_emit    = h_event_emit;
    host.ud            = &world;

    ModHost mods;
    world.mods = &mods;
    mods.set_host(host);
    const int running = mods.load_dir(mods_dir);

    // dependent, good, hog, nested, parts, runaway, timekeeper and yesno load;
    // badcap, nomanifest, orphan and typo do not.
    check(running == 8, "eight mods loaded, four refused");

    const Mod *good    = find_mod(mods, "good");
    const Mod *runaway = find_mod(mods, "runaway");
    const Mod *hog     = find_mod(mods, "hog");
    const Mod *tk      = find_mod(mods, "timekeeper");
    const Mod *badcap  = find_mod(mods, "badcap");
    const Mod *typo    = find_mod(mods, "typo");
    const Mod *orphan  = find_mod(mods, "orphan");
    const Mod *dep     = find_mod(mods, "dependent");

    check(good && good->running,       "the control mod is running");
    check(tk && tk->running,           "the mod that declared os is running");
    check(badcap && !badcap->running && badcap->error.find("native") != std::string::npos,
          "the mod asking for `native` was refused, by name");
    check(typo && !typo->running && typo->error.find("capabilties") != std::string::npos,
          "the misspelled key was refused, by name");
    check(orphan && !orphan->running && orphan->error.find("ghost") != std::string::npos,
          "the mod depending on something absent was refused, naming it");
    check(!log_contains(world, "SHOULD NOT RUN"), "no refused mod executed a line");
    check(log_contains(world, "yesno: loaded"),
          "a yes-or-no call answers true/false under api 2 (and 1/0 under api 1: parts)");

    // require: files of the mod, each run once, none outside it (the mod
    // asserts each of these itself; loading is passing).
    const Mod *parts = find_mod(mods, "parts");
    check(parts && parts->running && log_contains(world, "parts: loaded"),
          "a mod in several files loads, and require keeps inside it");
    if (parts && !parts->running) std::printf("  parts: %s\n", parts->error.c_str());
    check(parts && parts->module_mtimes.size() == 8,
          "the files it required are watched for a reload");

    // Load order is the dependency order, not the directory order: `dependent`
    // sorts before `timekeeper` and must still load after it.
    const int i_tk  = log_index(world, "loaded, os.clock works");
    const int i_dep = log_index(world, "dependent: loaded");
    check(dep && dep->running, "the mod with a satisfied dependency is running");
    check(i_tk >= 0 && i_dep > i_tk, "a dependency loads before the mod that declared it");

    // Capability isolation: `timekeeper` asserts at load that it has os and not
    // debug, `good` that it has neither. Both loading is the assertion.
    check(log_contains(world, "loaded, os.clock works"),
          "os is present in the VM that declared it");

    // Two steps. One is enough for the runaway mod to be interrupted and for the
    // hog to hit its ceiling; the second proves the survivors survived it.
    mods.step(1.0 / 60.0);
    const int ticks_after_first = world.good_ticks;
    mods.step(1.0 / 60.0);

    check(runaway && !runaway->running, "the runaway mod was stopped");
    check(runaway && runaway->error.find("interrupt budget") != std::string::npos,
          "and stopped for the stated reason, not by accident");

    check(hog && !hog->running, "the memory hog was stopped");
    check(hog && (hog->error.find("memory") != std::string::npos ||
                  hog->error.find("not enough") != std::string::npos),
          "and stopped by its quota");

    check(good && good->running, "the control mod is still running after both died");
    check(tk && tk->running,     "so is the one that declared a capability");
    check(world.good_ticks == ticks_after_first + 1,
          "and it stepped again: the tick continued past the failures");
    check(good && good->step_calls == 2, "the control mod was called both ticks");
    check(dep && dep->step_calls == 2, "and so was the dependent mod");

    // Registration is attributed, which is what a reload will need in order to
    // drop one mod's entries and nobody else's.
    bool saw_good_block = false;
    for (const std::string &n : world.registered) saw_good_block |= (n == "good:block");
    check(saw_good_block, "the control mod's node reached the registry");

    // A handler that emits, then writes a string field: what it wrote is what
    // the emitter reads back. The inner event has one field and the outer two,
    // so a buffer shared between them is indexed past its end here -- an abort
    // under _GLIBCXX_ASSERTIONS, a read of freed memory without.
    {
        script_field fields[2] = {};
        fields[0].name = "n";
        fields[0].type = SCRIPT_V_NUMBER;
        fields[0].num  = 1.0;
        fields[1].name = "text";
        fields[1].type = SCRIPT_V_STRING;
        fields[1].str  = "before";
        std::string err;
        const bool  ok = mods.events().emit("nested:outer", fields, 2, nullptr, err);
        check(ok && fields[1].str != nullptr &&
                  std::strcmp(fields[1].str, "written after the inner emit") == 0,
              "a string written after an inner emit reaches whoever emitted the outer one");
    }

    check(mods.memory_used() > 0, "per-VM memory is measurable");

    mods.shutdown();
    check(mods.running_count() == 0, "shutdown closes every VM");
}

// Editing a file the mod required reloads it, as editing its entry does.
void test_reload_of_a_required_file()
{
    namespace fs = std::filesystem;
    std::printf("\nreload of a required file\n");

    const fs::path dir = fs::temp_directory_path() / "cnp_require_reload_test";
    std::error_code ec;
    fs::remove_all(dir, ec);
    fs::create_directories(dir / "split", ec);
    std::ofstream(dir / "split" / "mod.conf") << "name = split\nversion = 0.0.1\n";
    std::ofstream(dir / "split" / "init.luau") << "core.log(`value {require(\"./part\")}`)\n";
    std::ofstream(dir / "split" / "part.luau") << "return 1\n";

    StubWorld   world;
    script_host host{};
    host.log = h_log;
    host.ud  = &world;
    ModHost mods;
    mods.set_host(host);
    check(mods.load_dir(dir.string()) == 1 && log_contains(world, "value 1"), "the mod loads its part");
    check(mods.reload_changed() == 0, "nothing changed, nothing reloaded");

    const fs::path part = dir / "split" / "part.luau";
    std::ofstream(part, std::ios::trunc) << "return 2\n";
    fs::last_write_time(part, fs::last_write_time(part) + std::chrono::seconds(2), ec);
    check(mods.reload_changed() == 1 && log_contains(world, "value 2"), "editing the part reloads the mod");

    mods.shutdown();
    fs::remove_all(dir, ec);
}

} // namespace

int main(int argc, char **argv)
{
    const char *mods_dir = (argc > 1) ? argv[1] : "mods";

    test_manifest_parsing();
    test_isolation(mods_dir);
    test_reload_of_a_required_file();

    std::printf("\n%s\n", g_failures == 0 ? "all script isolation checks passed"
                                          : "SCRIPT ISOLATION CHECKS FAILED");
    return g_failures == 0 ? 0 : 1;
}
