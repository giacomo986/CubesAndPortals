cmake_minimum_required(VERSION 3.25)   # add_subdirectory(... SYSTEM) asks for 3.25
project(cubes_and_portals LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_C_STANDARD 11)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type" FORCE)
endif()

# On by default in a git checkout, the tree being worked on: the CI builds with
# it, and a build here without it printed the warning CI then failed on, for
# five pushes nobody saw it (lang.cpp, -Wmissing-declarations, 2026-11-29).
# Off for a tree from a source package and for a cross build, whose compiler
# may say what ours never did. An existing build dir keeps what its cache says:
# cmake -DCNP_WERROR=ON there once.
if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/.git" AND NOT CMAKE_CROSSCOMPILING)
    set(CNP_WERROR_DEFAULT ON)
else()
    set(CNP_WERROR_DEFAULT OFF)
endif()
option(CNP_WERROR "Treat our own warnings as errors" ${CNP_WERROR_DEFAULT})

# A build meant to run on a machine that is not this one (DESIGN.md M10). The
# C++ runtime goes INTO the binaries, because libstdc++ is the one library a
# distribution cannot assume: a program built against a newer one dies at
# startup on an older machine with a message about a GLIBCXX version, and
# nothing about that message says which program or which library.
#
# What stays dynamic is the system's: libc, and the GL and X11 the driver owns.
# Linking those statically is not portability, it is a program carrying its own
# graphics driver.
option(CNP_PORTABLE "Link the C++ runtime into the binaries, for a build that travels" OFF)

add_library(cnp_portable INTERFACE)
if(CNP_PORTABLE)
    target_link_options(cnp_portable INTERFACE -static-libstdc++ -static-libgcc)
endif()

# ---------------------------------------------------------------------------
# third_party
# ---------------------------------------------------------------------------
# raylib is pinned to 6.0. GL 3.3 core is the floor the design targets: it is
# what gl_ClipDistance needs, and staying on it keeps the GLES/Web fallback
# (DESIGN.md 2.4, "strada B") a shader #ifdef rather than a port.
#
# Android (docs/ANDROID.md) is the one build on GLES 3.0: raylib's own Android
# platform, whose default would be GLES 2.
if(ANDROID)
    set(PLATFORM "Android" CACHE STRING "" FORCE)
    set(OPENGL_VERSION "ES 3.0" CACHE STRING "" FORCE)
else()
    set(PLATFORM "Desktop" CACHE STRING "" FORCE)
    set(OPENGL_VERSION "3.3" CACHE STRING "" FORCE)
endif()
set(BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(GLFW_BUILD_WAYLAND OFF CACHE BOOL "" FORCE)
set(GLFW_BUILD_X11 ON CACHE BOOL "" FORCE)
# SYSTEM: its headers are included from our code, and what our warnings say
# about raylib.h is raylib's business.
add_subdirectory(third_party/raylib EXCLUDE_FROM_ALL SYSTEM)
# The device at 48 kHz rather than whatever the machine's default is: miniaudio
# converts to the real one either way, and a recording of the mix
# (--record-audio) then has a rate known without asking raylib, which has no
# call for it.
target_compile_definitions(raylib PRIVATE AUDIO_DEVICE_SAMPLE_RATE=48000)
# Off by default there, and a photograph as a PNG is over kMaxMediaBytes.
target_compile_definitions(raylib PRIVATE SUPPORT_FILEFORMAT_JPG=1)

# ENet 1.3.18. UDP with reliable and unreliable channels, fragmentation,
# sequencing and congestion control, in 6.5k lines of C with no dependencies of
# its own (DESIGN.md 3.2). Pinned to a release tag, not to master.
add_subdirectory(third_party/enet EXCLUDE_FROM_ALL)

# zstd 1.5.7, for chunks on the wire and in the database (DESIGN.md 3.2). Its
# own CMake builds the command line tools and the test suite by default; none of
# that is wanted here, and the legacy decoder for formats from 2015 even less.
set(ZSTD_BUILD_PROGRAMS OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_TESTS    OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_SHARED   OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_STATIC   ON  CACHE BOOL "" FORCE)
set(ZSTD_LEGACY_SUPPORT OFF CACHE BOOL "" FORCE)
add_subdirectory(third_party/zstd/build/cmake EXCLUDE_FROM_ALL)

# SQLite 3.54.1, the amalgamation, compiled here rather than as a subproject
# because it is one C file. See third_party/sqlite/README.md for why this one is
# a copy and the others are submodules.
#
# The defines are the ones worth having off: no shared-cache (deprecated and a
# footgun), no deprecated APIs, and no loadable extensions -- a database file is
# something a server may one day be handed, and an extension load is arbitrary
# code execution from a file.
add_library(cnp_sqlite STATIC third_party/sqlite/sqlite3.c)
target_include_directories(cnp_sqlite SYSTEM PUBLIC third_party/sqlite)   # its header, its warnings
target_compile_definitions(cnp_sqlite PRIVATE
    SQLITE_OMIT_LOAD_EXTENSION=1
    SQLITE_OMIT_DEPRECATED=1
    SQLITE_OMIT_SHARED_CACHE=1
    SQLITE_DQS=0
    SQLITE_THREADSAFE=1
    SQLITE_DEFAULT_MEMSTATUS=0
    SQLITE_ENABLE_MATH_FUNCTIONS=1)
target_compile_options(cnp_sqlite PRIVATE -w)   # not our code; not our warnings

# Monocypher 4.0.3: X25519, XChaCha20-Poly1305, BLAKE2b and EdDSA, in two files
# of C99 with no dependencies and no build system of its own to inherit.
#
# DESIGN.md 3.2 names libsodium, and this is a deliberate departure from it,
# recorded here rather than in a commit nobody rereads. The reason is the
# constraint behind that line rather than the line itself: libsodium builds with
# autotools, and adding it as a submodule would put autoconf and libtool on the
# list of things somebody needs installed to compile this game -- exactly the
# kind of toolchain growth DESIGN.md 3.1 rules out. Monocypher offers the same
# primitives the design asks for, including the ed25519 that M6's signed tickets
# will need, and compiles as two source files.
#
# What it costs: libsodium has had far more eyes and more formal review.
# Monocypher's answer to that is a test suite verified against TIS-Interpreter
# and a set of vectors from libsodium itself -- good, but not the same thing.
# The swap back is a build change and not a protocol change, because nothing
# above core/net/crypto.h knows which library is underneath.
add_library(cnp_monocypher STATIC
    third_party/monocypher/src/monocypher.c
    third_party/monocypher/src/optional/monocypher-ed25519.c)
target_include_directories(cnp_monocypher PUBLIC
    third_party/monocypher/src
    third_party/monocypher/src/optional)
target_compile_options(cnp_monocypher PRIVATE -w)   # not our code; not our warnings

# Flecs 4.2.0: the ECS DESIGN.md 6.1 names, vendored the way sqlite and
# monocypher are -- from its own single-file distribution rather than through its
# build system.
#
# Why not add_subdirectory: flecs builds a shared library by default, installs
# targets, and carries a test suite and an examples tree. None of that is wanted
# here, and inheriting a build system to switch all of it off is how a
# dependency starts deciding things about this one. distr/flecs.c is the
# amalgamation the project ships for exactly this, and it is two files.
#
# FLECS_CUSTOM_BUILD with nothing enabled would cut it down further; it is left
# whole on purpose for now, because the addons this will want -- queries,
# hierarchies, and the REST explorer DESIGN.md 6.1 asks for -- are in there, and
# trimming before knowing which is a saving measured against a guess.
add_library(cnp_flecs STATIC third_party/flecs/distr/flecs.c)
target_include_directories(cnp_flecs SYSTEM PUBLIC third_party/flecs/distr)   # its header, its warnings
# flecs.h defines flecs_STATIC itself when nothing asks for a shared build.
target_compile_options(cnp_flecs PRIVATE -w)   # not our code; not our warnings

set(LUAU_BUILD_CLI OFF CACHE BOOL "" FORCE)
set(LUAU_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(LUAU_BUILD_WEB OFF CACHE BOOL "" FORCE)
# SYSTEM, as raylib: lualib.h's luaL_error is `, ##__VA_ARGS__`, which Apple's
# clang calls a GNU extension, and with CNP_WERROR on in a checkout the macOS
# package failed on it in cnp_api_gen (0.21.0-alpha.5's first run).
add_subdirectory(third_party/luau EXCLUDE_FROM_ALL SYSTEM)

# Jolt Physics 5.7.0, for the bodies that are vehicles (core/physics/vehicle.h):
# wheels, suspension and tyres that grip and slide, which the player's own box
# resolver has no business growing. The player stays on that resolver -- it is
# the same rule the server validates with.
#
# Deterministic across platforms from the start, because the server will run
# the same vehicle to check a driver's input (TODO.md OPEN-47), and a server
# whose kart ends a lap somewhere else than the client's corrects every lap.
# No AVX, FMA, F16C or the bit-count instructions: a CNP_PORTABLE build has to
# start on a machine that lacks them, and the determinism turns FMA off anyway.
# Jolt's own flags stay in its own directory; OVERRIDE_CXX_FLAGS would have set
# ours too. No debug renderer, profiler, object streams, compute backends or
# install rules: nothing here draws Jolt, profiles it or saves it.
set(CROSS_PLATFORM_DETERMINISTIC        ON  CACHE BOOL "" FORCE)
# Bodies in doubles, like every other position here: a kart a million nodes
# out would otherwise move by sixteenths. Shapes stay float, round their body.
set(DOUBLE_PRECISION                    ON  CACHE BOOL "" FORCE)
set(OVERRIDE_CXX_FLAGS                  OFF CACHE BOOL "" FORCE)
set(INTERPROCEDURAL_OPTIMIZATION        OFF CACHE BOOL "" FORCE)
set(FLOATING_POINT_EXCEPTIONS_ENABLED   OFF CACHE BOOL "" FORCE)
set(ENABLE_ALL_WARNINGS                 OFF CACHE BOOL "" FORCE)
set(ENABLE_OBJECT_STREAM                OFF CACHE BOOL "" FORCE)
set(ENABLE_INSTALL                      OFF CACHE BOOL "" FORCE)
set(DEBUG_RENDERER_IN_DEBUG_AND_RELEASE OFF CACHE BOOL "" FORCE)
set(PROFILER_IN_DEBUG_AND_RELEASE       OFF CACHE BOOL "" FORCE)
foreach(opt USE_AVX USE_AVX2 USE_LZCNT USE_TZCNT USE_F16C USE_FMADD
            JPH_USE_DX12 JPH_USE_VK JPH_USE_MTL JPH_USE_CPU_COMPUTE)
    set(${opt} OFF CACHE BOOL "" FORCE)
endforeach()
add_subdirectory(third_party/JoltPhysics/Build EXCLUDE_FROM_ALL)

# ---------------------------------------------------------------------------
# our code
# ---------------------------------------------------------------------------
# Every warning that finds something and costs nothing to keep. Measured on the
# whole tree before turning on (GCC 13): each one below reported nothing in our
# code, or a handful that were fixed, so from here they only ever speak about a
# line somebody just wrote.
#
# Left off on purpose, with what they said when tried:
#   -Wconversion, -Wsign-conversion  ~220, nearly all an int block coordinate
#                                    into a float, exact below 2^24
#   -Wformat-truncation=2            ~50, a %f of a double that could in theory
#                                    be 300 digits, into a buffer snprintf
#                                    truncates safely anyway
#   -Wold-style-cast, -Wuseless-cast ~7000, the house style is (T)x
#   -Wfloat-equal, -Wdouble-promotion, -Wswitch-enum  style, not bugs
#   -Wnull-dereference               false positives inside libstdc++'s own
#                                    streams at -O2
# Turning one on is a matter of fixing what it says, not of adding it here.
#
# GCC only: Clang (the Windows build, through zig) does not know these.
set(CNP_GCC_WARNINGS
    -Wduplicated-cond -Wduplicated-branches -Wlogical-op
    -Wstrict-null-sentinel -Wctor-dtor-privacy -Wcomma-subscript
    -Wtrampolines -Walloca -Wformat-signedness
    -Wshift-overflow=2 -Wformat-overflow=2 -Wstringop-overflow=4 -Warray-bounds=2)
add_library(cnp_warnings INTERFACE)
target_compile_options(cnp_warnings INTERFACE
    -Wall -Wextra -Wpedantic -Wshadow -Wno-unused-parameter
    # classes and overloads
    -Wnon-virtual-dtor -Woverloaded-virtual -Wsuggest-override
    -Wdeprecated-copy-dtor -Wmismatched-tags
    # casts and pointers
    -Wcast-align -Wcast-qual -Wzero-as-null-pointer-constant
    # moves and loops that copy without meaning to
    -Wpessimizing-move -Wredundant-move -Wrange-loop-construct
    # printf-style formats, fall-throughs, the stack
    -Wformat=2 -Wimplicit-fallthrough -Wvla
    # declarations: a function nobody declared is one that should be static
    -Wmissing-declarations -Wredundant-decls -Wundef -Wextra-semi -Wunused
    -Wmisleading-indentation
    "$<$<CXX_COMPILER_ID:GNU>:${CNP_GCC_WARNINGS}>"
    $<$<BOOL:${CNP_WERROR}>:-Werror>)

# And in a Debug build the standard library checks itself: operator[] on a
# vector, front() of an empty one, an iterator past the end -- an abort with
# the line, where Release reads whatever is there. Free in Release, where it is
# off.
target_compile_definitions(cnp_warnings INTERFACE $<$<CONFIG:Debug>:_GLIBCXX_ASSERTIONS>)

add_subdirectory(tools)
add_subdirectory(src/core)
add_subdirectory(src/modpack)
add_subdirectory(src/script)
add_subdirectory(src/server)
add_subdirectory(src/client)
add_subdirectory(src/launcher)

enable_testing()
add_subdirectory(tests)
