// Android only (docs/ANDROID.md): what a desktop build has from its directory
// and its environment, made before main does anything else.
//
// The game reads mods/, games/ and assets/ with std::filesystem, walking
// directories, and an APK's assets cannot be walked (AAssetDir lists files and
// no subdirectories). So they ship in the APK under data/, with data/files.txt
// listing every one after a first line naming the APK (a file shared with
// another as "path<TAB>its twin", made a hard link), and are copied out to the app's own storage the first
// time -- and again whenever files.txt differs, which is every new APK.
// CNP_DATA_ROOT then points core/paths.h at the copy; HOME at the app's
// storage gives the worlds, the options and the player's mods a place. Both
// are inherited by the cnp_server the client starts.
#ifdef __ANDROID__

#include <android/asset_manager.h>
#include <android/log.h>
#include <android/window.h>
#include <android_native_app_glue.h>

#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <pthread.h>
#include <unistd.h>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>

extern "C" struct android_app *GetAndroidApp(void);   // raylib's rcore_android.c

namespace cnp {

void android_boot();   // main.cpp's, which has no header for it

namespace {

namespace fs = std::filesystem;

std::string read_asset(AAssetManager *am, const char *name)
{
    AAsset *a = AAssetManager_open(am, name, AASSET_MODE_STREAMING);
    if (!a) return "";
    std::string out;
    char        buf[1 << 16];
    for (int n; (n = AAsset_read(a, buf, sizeof buf)) > 0;) out.append(buf, (size_t)n);
    AAsset_close(a);
    return out;
}

bool copy_asset(AAssetManager *am, const std::string &name, const fs::path &to)
{
    AAsset *a = AAssetManager_open(am, name.c_str(), AASSET_MODE_STREAMING);
    if (!a) return false;
    std::error_code ec;
    fs::create_directories(to.parent_path(), ec);
    std::ofstream out(to, std::ios::binary);
    char          buf[1 << 16];
    for (int n; (n = AAsset_read(a, buf, sizeof buf)) > 0;) out.write(buf, n);
    AAsset_close(a);
    return (bool)out;
}

// stdout and stderr go nowhere in an app, and this program's log is printf:
// both become a pipe whose lines a thread hands to logcat, tag "cnp".
void log_to_logcat()
{
    static int fds[2];
    if (pipe(fds) != 0) return;
    setvbuf(stdout, nullptr, _IOLBF, 0);
    setvbuf(stderr, nullptr, _IONBF, 0);
    dup2(fds[1], STDOUT_FILENO);
    dup2(fds[1], STDERR_FILENO);
    pthread_t t;
    pthread_create(&t, nullptr, [](void *) -> void * {
        char        buf[1024];
        std::string line;
        for (ssize_t n; (n = read(fds[0], buf, sizeof buf)) > 0;)
            for (ssize_t i = 0; i < n; ++i) {
                if (buf[i] != '\n') { line += buf[i]; continue; }
                __android_log_write(ANDROID_LOG_INFO, "cnp", line.c_str());
                line.clear();
            }
        return nullptr;
    }, nullptr);
    pthread_detach(t);
}

// main.cpp's globals ask core/paths for their folders while the .so loads,
// before android_main has the activity to say where its storage is. So the two
// variables are set first, from what the activity will say: Android's
// /data/user/<user>/<package>/files. Priority 101 runs before every C++
// global of this library.
__attribute__((constructor(101))) void early_env()
{
    // open and not fopen: raylib wraps fopen (--wrap=fopen) with code that
    // needs the activity, which is not there yet.
    char      pkg[256] = {};
    const int fd       = open("/proc/self/cmdline", O_RDONLY);
    if (fd < 0) return;
    const ssize_t n = read(fd, pkg, sizeof pkg - 1);
    close(fd);
    if (n <= 0) return;
    const std::string home = "/data/user/" + std::to_string(getuid() / 100000) + "/" + pkg + "/files";
    setenv("HOME", home.c_str(), 1);
    setenv("CNP_DATA_ROOT", (home + "/data").c_str(), 1);
}

} // namespace

void android_boot()
{
    log_to_logcat();
    android_app *app = GetAndroidApp();
    // The screen stays on while the game is open. Without it the phone dimmed
    // it after a minute without a touch -- a world watched, a page read -- and
    // the touch that woke it was the system's, not the game's: "Play has to
    // be tapped twice" (2026-12-08, MiInputDispatcher "dim state").
    ANativeActivity_setWindowFlags(app->activity, AWINDOW_FLAG_KEEP_SCREEN_ON, 0);
    const std::string home = app->activity->internalDataPath;
    const fs::path    root = fs::path(home) / "data";
    if (const char *was = std::getenv("HOME"); was == nullptr || home != was)
        __android_log_print(ANDROID_LOG_ERROR, "cnp", "storage is %s, not %s as guessed at load",
                            home.c_str(), was ? was : "(none)");
    setenv("HOME", home.c_str(), 1);
    setenv("CNP_DATA_ROOT", root.c_str(), 1);

    AAssetManager    *am   = app->activity->assetManager;
    const std::string list = read_asset(am, "data/files.txt");
    if (list.empty()) {
        __android_log_print(ANDROID_LOG_ERROR, "cnp", "no data/files.txt in the APK");
        return;
    }
    const fs::path stamp = root / "files.txt";
    {
        std::ifstream     in(stamp, std::ios::binary);
        std::stringstream had;
        had << in.rdbuf();
        if (had.str() == list) return;   // this APK's data is already out
    }

    // A different APK: what the old one left goes, its files may be gone now.
    // ponytail: copies everything again on every update, ~2-3 s a 100 MB;
    // per-file hashes in files.txt if that grows.
    __android_log_print(ANDROID_LOG_INFO, "cnp", "copying the game's data out of the APK");
    std::error_code ec;
    fs::remove_all(root, ec);
    std::istringstream lines(list);
    for (std::string line; std::getline(lines, line);) {
        if (line.empty() || line[0] == '#') continue;   // the first line says which APK
        // "path<TAB>path": the same file as one already out (package-android.sh
        // keeps one copy of each in the APK), made a hard link to it. Not a
        // symlink: a world's server refuses to offer a mod's code to clients
        // when the mod holds a link out of it, and yafps' fire stopped on the
        // phone. A copy where a hard link is refused.
        if (const size_t tab = line.find('\t'); tab != std::string::npos) {
            const fs::path at = root / line.substr(0, tab), to = root / line.substr(tab + 1);
            fs::create_directories(at.parent_path(), ec);
            fs::create_hard_link(to, at, ec);
            if (ec) {
                ec.clear();
                fs::copy_file(to, at, fs::copy_options::overwrite_existing, ec);
            }
            if (ec) __android_log_print(ANDROID_LOG_ERROR, "cnp", "could not link %s", line.c_str());
            continue;
        }
        if (!copy_asset(am, "data/" + line, root / line))
            __android_log_print(ANDROID_LOG_ERROR, "cnp", "could not copy %s", line.c_str());
    }
    std::ofstream(stamp, std::ios::binary) << list;   // last: a copy cut short starts over
}

} // namespace cnp

#endif
