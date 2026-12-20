#include "launcher/fetch.h"

#include "launcher/mods.h"

#include "core/os.h"
#include "core/paths.h"
#include "core/release.h"
#include "core/update_check.h"
#include "core/version.h"

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iterator>

namespace cnp::launcher {

namespace fs = std::filesystem;

std::string g_download_base = std::string(kReleasesPage) + "/download";
std::string g_releases_api  = "https://api.github.com/repos/giacomo986/CubesAndPortals/releases?per_page=30";
std::string g_addons_archive = std::string(kAddonsRepo) + "/archive/";
std::string g_addons_api     = "https://api.github.com/repos/giacomo986/CubesAndPortals-addons/commits/main";

namespace {

#ifdef _WIN32
constexpr const char *kNull = "NUL";
#else
constexpr const char *kNull = "/dev/null";
#endif

// A version that goes into a URL, a path and a shell line: digits, letters,
// dots and dashes only. What the releases page says is not trusted further.
bool plain_version(const std::string &v)
{
    return !v.empty() && v.size() < 40 && v[0] != '.' && v[0] != '-' &&
           std::all_of(v.begin(), v.end(), [](unsigned char c) {
               return std::isalnum(c) || c == '.' || c == '-';
           });
}

std::string in_quotes(const std::string &s) { return "\"" + s + "\""; }

bool run(const std::string &cmd) { return run_shell(cmd) == 0; }

bool fetch_to(const std::string &url, const std::string &path)
{
    return run("curl -fsSL --max-time 900 -o " + in_quotes(path) + " " + in_quotes(url) + " 2>" + kNull);
}

std::string versions_dir() { return user_data_dir() + "/versions"; }

} // namespace

std::vector<std::string> remote_versions()
{
    const std::string cmd = "curl -fsSL --max-time 8 -H \"Accept: application/vnd.github+json\" " +
                            in_quotes(g_releases_api) + " 2>" + kNull;
    std::vector<std::string> out;
    std::string json;
    if (run_shell(cmd, &json) != 0) return out;

    for (size_t at = json.find("\"tag_name\""); at != std::string::npos;
         at = json.find("\"tag_name\"", at + 1)) {
        const size_t open  = json.find('"', json.find(':', at));
        const size_t close = open == std::string::npos ? open : json.find('"', open + 1);
        if (close == std::string::npos) break;
        std::string v = json.substr(open + 1, close - open - 1);
        if (!v.empty() && v[0] == 'v') v.erase(0, 1);
        if (plain_version(v) && std::find(out.begin(), out.end(), v) == out.end()) out.push_back(v);
    }
    std::sort(out.begin(), out.end(),
              [](const std::string &a, const std::string &b) { return update::compare(a, b) > 0; });
    return out;
}

std::string package_name(const std::string &version)
{
#if defined(_WIN32)
    return "cubes-and-portals-" + version + "-windows-x86_64.zip";
#elif defined(__APPLE__)
    (void)version;
    return "";   // ponytail: a .dmg wants hdiutil and an .app; add when macOS is played
#elif defined(__aarch64__)
    return "cubes-and-portals-" + version + "-linux-aarch64.tar.gz";
#else
    return "cubes-and-portals-" + version + "-linux-x86_64.tar.gz";
#endif
}

std::string install(const std::string &version, Progress &progress)
{
    if (!plain_version(version)) return "not a version: " + version;
    const std::string package = package_name(version);
    if (package.empty()) return "this system's packages are not installed by the launcher yet";

    std::error_code ec;
    const fs::path  stage = fs::path(versions_dir()) / (".fetch-" + version);
    const fs::path  final = fs::path(versions_dir()) / version;
    if (fs::exists(final, ec)) return version + " is already here";
    fs::remove_all(stage, ec);
    fs::create_directories(stage, ec);
    if (ec) return "cannot make " + stage.string();
    struct Clean {
        fs::path p;
        ~Clean() { std::error_code e; fs::remove_all(p, e); }
    } clean{stage};

    // The manifest first, and the package only if the manifest is the release
    // key's and names it: nothing unsigned is downloaded past this point.
    const std::string base = g_download_base + "/v" + version + "/";
    const fs::path    manifest_path = stage / release::kManifestName;
    if (!fetch_to(base + release::kManifestName, manifest_path.string()))
        return version + " has no signed manifest";   // a release from before the launcher
    std::ifstream     in(manifest_path, std::ios::binary);
    const std::string text((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
    in.close();
    uint8_t key[net::kSignPublicBytes];
    release::Manifest m;
    std::string       err;
    if (!release::release_key(key) || !release::read(text, key, m, err)) return "refused: " + err;
    if (m.version != version) return "refused: the manifest is for " + m.version;
    const auto file = std::find_if(m.files.begin(), m.files.end(),
                                   [&](const release::File &f) { return f.name == package; });
    if (file == m.files.end()) return "refused: the release has no " + package;

    const fs::path archive = download_path(version);
    progress.size = file->size;
    if (!fetch_to(base + package, archive.string())) return "the download of " + package + " failed";
    if (!release::check_file(*file, archive.string(), err)) return "refused: " + err;

    // Unpacked into the stage, then moved whole: a half-unpacked build is never
    // in versions/. tar refuses members that climb out with "..", and the
    // archive is the one the release key signed.
    const fs::path out = stage / "out";
    fs::create_directories(out, ec);
    if (!run("tar -xf " + in_quotes(archive.string()) + " -C " + in_quotes(out.string()) + " 2>" + kNull))
        return "could not unpack " + package;
    fs::path top = out / package.substr(0, package.find(".tar.gz") != std::string::npos
                                               ? package.size() - 7
                                               : package.size() - 4);
    if (!fs::is_directory(top, ec)) return package + " does not hold the folder it should";
    fs::rename(top, final, ec);
    if (ec) return "cannot move it into " + final.string();
    // Kept beside the build: what it says of the mod API is what the mods page
    // checks mods against (launcher/mods.h, api_range).
    fs::copy_file(manifest_path, final / release::kManifestName, ec);
    return "";
}

std::string download_path(const std::string &version)
{
    return (fs::path(versions_dir()) / (".fetch-" + version) / package_name(version)).string();
}

std::vector<std::string> worlds_made_with(const std::string &version)
{
    std::vector<std::string> out;
    std::error_code          ec;
    for (const fs::directory_entry &e : fs::directory_iterator(user_data_dir() + "/worlds", ec)) {
        std::ifstream in(e.path() / "version");
        std::string   v;
        if (std::getline(in, v) && v == version) out.push_back(e.path().filename().string());
    }
    return out;
}

std::vector<World> list_worlds()
{
    std::vector<World> out;
    std::error_code    ec;
    for (const fs::directory_entry &e : fs::directory_iterator(user_data_dir() + "/worlds", ec)) {
        if (!e.is_directory(ec)) continue;
        World w;
        w.name = e.path().filename().string();
        std::ifstream a(e.path() / "version"), b(e.path() / "launcher_last");
        std::getline(a, w.made_with);
        std::getline(b, w.last_opened);
        const auto t = fs::last_write_time(e.path() / "seed", ec);
        w.played     = ec ? 0 : (long long)t.time_since_epoch().count();
        out.push_back(std::move(w));
    }
    std::sort(out.begin(), out.end(), [](const World &a, const World &b) { return a.played > b.played; });
    return out;
}

std::string save_line(const std::string &version)
{
    const size_t a = version.find('.');
    const size_t b = a == std::string::npos ? a : version.find('.', a + 1);
    return version.substr(0, b);
}

std::string backup_world(const std::string &name, const std::string &tag)
{
    std::error_code ec;
    const fs::path  from = fs::path(user_data_dir()) / "worlds" / name;
    const fs::path  to   = fs::path(user_data_dir()) / "backups" / (name + "-" + tag);
    if (fs::exists(to, ec)) return "";
    const fs::path stage = to.string() + ".part";
    fs::remove_all(stage, ec);
    for (const fs::directory_entry &e : fs::recursive_directory_iterator(from, ec)) {
        const fs::path rel = fs::relative(e.path(), from, ec);
        if (e.is_directory(ec)) {
            fs::create_directories(stage / rel, ec);
        } else if (e.path().extension() != ".lock") {
            fs::create_directories((stage / rel).parent_path(), ec);
            fs::copy_file(e.path(), stage / rel, fs::copy_options::overwrite_existing, ec);
        }
        if (ec) return "the copy of " + name + " failed: " + ec.message();
    }
    fs::rename(stage, to, ec);
    return ec ? "the copy of " + name + " failed: " + ec.message() : "";
}

void opened_with(const std::string &name, const std::string &version)
{
    const fs::path p = fs::path(user_data_dir()) / "worlds" / name / "launcher_last";
    std::ifstream  in(p);
    std::string    was;
    std::getline(in, was);
    in.close();
    if (was.empty() || update::compare(version, was) > 0) std::ofstream(p) << version << "\n";
}

namespace {

fs::path addons_dir() { return fs::path(user_data_dir()) / "addons"; }
fs::path addons_stage() { return fs::path(user_data_dir()) / ".fetch-addons"; }

// Beside the mods in <data>/addons: the commit they are, and that the examples
// were asked for (the Mods page's button), which an update then keeps.
constexpr const char *kAddonsCommit = ".commit";
constexpr const char *kAddonsAll    = ".all";

// The add-ons' newest commit, or empty when GitHub could not be asked.
std::string addons_commit()
{
    std::string sha;
    if (run_shell("curl -fsSL --max-time 8 -H \"Accept: application/vnd.github.sha\" " + in_quotes(g_addons_api) +
                      " 2>" + kNull,
                  &sha) != 0)
        return "";
    while (!sha.empty() && std::isspace((unsigned char)sha.back())) sha.pop_back();
    const bool hex = sha.size() == 40 &&
                     std::all_of(sha.begin(), sha.end(), [](unsigned char c) { return std::isxdigit(c) != 0; });
    return hex ? sha : "";
}

} // namespace

std::string fetch_addons(bool examples)
{
    // Not signed as a release is: each mod still shows what it asks for
    // (capabilities) on the Mods page before it is played.
    std::error_code   ec;
    const fs::path    final  = addons_dir();
    const fs::path    stage  = addons_stage();
    const std::string commit = addons_commit();
    const bool        here   = fs::is_directory(final, ec);
    if (!examples) {
        if (commit.empty()) return "";   // offline: what is here is played
        if (here) {
            // Taken off the Paths page: not wanted, not brought back.
            const std::vector<std::string> paths = read_mod_paths();
            const std::string              abs   = fs::weakly_canonical(final, ec).string();
            if (std::find(paths.begin(), paths.end(), abs) == paths.end()) return "";
            std::ifstream in(final / kAddonsCommit);
            std::string   was;
            if (std::getline(in, was) && was == commit) return "";
            // Without a commit it came from a launcher that fetched everything:
            // a world may have an example's blocks in it.
            examples = was.empty() || fs::exists(final / kAddonsAll, ec);
        }
    }
    fs::remove_all(stage, ec);
    fs::create_directories(stage, ec);
    const auto fail = [&](const char *why) {
        fs::remove_all(stage, ec);
        return std::string(why);
    };
    const fs::path archive = stage / "addons.tar.gz", out = stage / "out";
    fs::create_directories(out, ec);
    const std::string url = g_addons_archive + (commit.empty() ? "refs/heads/main" : commit) + ".tar.gz";
    if (!fetch_to(url, archive.string())) return fail("the download of the add-ons failed");
    if (!run("tar -xzf " + in_quotes(archive.string()) + " -C " + in_quotes(out.string()) + " 2>" + kNull))
        return fail("could not unpack the add-ons");
    fs::path top;
    for (const fs::directory_entry &e : fs::directory_iterator(out, ec))
        if (e.is_directory(ec)) top = e.path();
    if (top.empty()) return fail("the add-ons archive holds no folder");
    if (examples) {
        std::ofstream(top / kAddonsAll) << "\n";
    } else {
        // `examples`, at the repository's root: the folders made to be copied
        // or to try something, one a line, `#` a comment.
        std::ifstream in(top / "examples");
        for (std::string line; std::getline(in, line);) {
            while (!line.empty() && std::isspace((unsigned char)line.back())) line.pop_back();
            if (line.empty() || line[0] == '.' || line.find_first_of("#/\\:") != std::string::npos) continue;
            fs::remove_all(top / line, ec);
        }
    }
    if (!commit.empty()) std::ofstream(top / kAddonsCommit) << commit << "\n";
    // Whole from here on: what place_addons looks for.
    fs::rename(top, stage / "ready", ec);
    return ec ? fail("could not unpack the add-ons") : "";
}

bool place_addons(std::string &err)
{
    err.clear();
    std::error_code ec;
    const fs::path  final = addons_dir(), stage = addons_stage();
    if (!fs::is_directory(stage / "ready", ec)) return false;
    fs::remove_all(final, ec);
    fs::rename(stage / "ready", final, ec);
    if (ec) {
        err = "cannot move them into " + final.string();
        return false;
    }
    fs::remove_all(stage, ec);
    err = add_mod_path(final.string());
    if (err == "that folder is here already") err.clear();
    return err.empty();
}

std::string remove(const std::string &version)
{
    if (!plain_version(version)) return "not a version: " + version;
    std::error_code ec;
    fs::remove_all(fs::path(versions_dir()) / version, ec);
    return ec ? ec.message() : "";
}

} // namespace cnp::launcher
