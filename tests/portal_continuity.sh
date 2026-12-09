#!/bin/sh
# What a portal shows matches the world seen from the other side
# (cnp_client --verify), on a screen of exactly the size it measures.
#
# The comparison is sized by a 1920x1080 window, and since raylib 6.2 a window
# bigger than the space the desktop leaves is shrunk to fit it: on a 1920x1080
# monitor with a panel the window is 1920x1040 and the client refuses to
# measure (it would read a wrong rig as a broken renderer). So the run gets a
# display of its own, a 1920x1080 Xephyr with nothing else on it, when Xephyr
# is there and there is a display to open it on; otherwise it runs where it is,
# as before.
#
# usage: portal_continuity.sh <client binary>

set -u
CLIENT="$1"
W=1920
H=1080

if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
    echo "portal_continuity: no display to open a window on -- skipped"
    exit 77
fi

XEPHYR_PID=""
cleanup() {
    [ -n "$XEPHYR_PID" ] && kill "$XEPHYR_PID" 2>/dev/null && wait "$XEPHYR_PID" 2>/dev/null
}
trap cleanup EXIT INT TERM

if command -v Xephyr > /dev/null 2>&1; then
    # The first display number nobody has.
    N=50
    while [ -e "/tmp/.X11-unix/X$N" ] || [ -e "/tmp/.X$N-lock" ]; do N=$((N + 1)); done
    Xephyr ":$N" -screen "${W}x${H}" -ac -br -noreset > /dev/null 2>&1 &
    XEPHYR_PID=$!
    i=0
    while [ ! -e "/tmp/.X11-unix/X$N" ] && [ $i -lt 100 ]; do
        sleep 0.1
        i=$((i + 1))
    done
    if [ -e "/tmp/.X11-unix/X$N" ]; then
        echo "portal_continuity: on a ${W}x${H} Xephyr, display :$N"
        DISPLAY=":$N" "$CLIENT" --verify --watchdog 15
        exit $?
    fi
    echo "portal_continuity: Xephyr did not start -- on this display instead"
    cleanup
    XEPHYR_PID=""
fi

"$CLIENT" --verify --watchdog 15
