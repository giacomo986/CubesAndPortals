#!/bin/bash
# Borgo Campana (mods/villages, mods/ogre) seen in the game: a server on a new world and a client that a rig mod
# puts BACK nodes south of the borgo's square, UP over the ground, looking north at it; the client takes its
# picture (--shot) and leaves. Nearer than 28 nodes (BACK=20) the ogre sees the player and the fight starts.
#
#   tools/borgo_shot.sh                     # the ruins and the ogre dancing alone, picture at 40 s
#   tools/borgo_shot.sh 55                  # the picture at 55 s
#   BACK=20 UP=2 tools/borgo_shot.sh 50
#   XEPHYR=1 tools/borgo_shot.sh            # in a Xephyr window of its own
#   STEPS="3:resa;4:perdona;6:borgo problema well;7:give gravel:gravel 8;9:time 0.9"
#                                           # a step is an ogre:test word, "rebuild N" (villages:rebuild),
#                                           # "borgo WORDS" (borgo:test), "time T" or "give ITEM N"
#   USE_AT=405,24,-356 PLACE=12 tools/borgo_shot.sh
#                                           # a right click on that block (the client walks up to it),
#                                           # put near the borgo only at 12 s (3 by default)
#   AUDIO=/tmp/borgo.wav tools/borgo_shot.sh # and what the client heard, recorded (--record-audio)
#   STEPS="25:resa;31:perdona;33:rebuild 3" tools/borgo_shot.sh 45
#                                           # at those seconds: what /orco does (ogre:test), or a
#                                           # building of the borgo rebuilt (villages:rebuild)
#
# The picture goes to worlds/borgo_shot/borgo.png (ignored by git), the logs beside it. Uses build-release's
# binaries (BUILD=... for others) without building them. SEED picks the world (1 by default).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
AT="${1:-40}"
PORT="${PORT:-25399}"
SEED="${SEED:-1}"
BACK="${BACK:-34}"
UP="${UP:-6}"
STEPS="${STEPS:-}"
PLACE="${PLACE:-3}"
OUT="$ROOT/worlds/borgo_shot"
T="$(mktemp -d -t borgo_shot.XXXXXX)"
SERVER=""

cleanup() {
    [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null && wait "$SERVER" 2>/dev/null
    [ -n "${XPID:-}" ] && kill "$XPID" 2>/dev/null
    rm -rf "$T"
}
trap cleanup EXIT

mkdir -p "$T/mods/rig" "$T/run" "$OUT"
for d in "$ROOT"/mods/*/; do
    ln -s "$d" "$T/mods/$(basename "$d")"
done
cat > "$T/mods/rig/mod.conf" <<'EOF'
name = rig
version = 0.1.0
api = 2
depends = ogre, villages, borgo
entry = init.luau
capabilities =
EOF
sed "s/__BACK__/$BACK/g; s/__UP__/$UP/g; s/__STEPS__/$STEPS/g; s/__PLACE__/$PLACE/g" > "$T/mods/rig/init.luau" <<'LUAU'
--!strict
-- tools/borgo_shot.sh: the first player put south of Borgo Campana's square, looking at it.
local t, placed = 0.0, false
local steps: { { any } } = {}
for part in string.gmatch("__STEPS__", "[^;]+") do
    local at, what = string.match(part, "^(%d+):(.+)$")
    if at and what then table.insert(steps, { tonumber(at), what }) end
end
local X, Y, Z = 0, 0, 0
core.event.on("villages:borgo", function(ev)
    X, Y, Z = ev.x :: number, ev.y :: number, ev.z :: number
end)
core.event.on("core:tick", function(ev)
    t += ev.dt
    if t < 3 or X == 0 then return end
    local ps = core.players()
    if #ps == 0 then return end
    if not placed and t >= __PLACE__ then
        local y = math.max(core.terrain_height(X, Z + __BACK__), Y)
        core.set_block(X, y + __UP__ - 1, Z + __BACK__, core.node_id("rocks:cobblestone"))   -- something to stand on
        core.player_place(ps[1], X + 0.5, y + __UP__, Z + __BACK__ + 0.5, 0, -0.12 - __UP__ / 120, -1)
        placed = true
        core.log(`borgo_shot: placed at {X} {y + __UP__} {Z + __BACK__}`)
    end
    for _, s in steps do
        if s[1] and t >= s[1] then
            s[1] = nil
            local n = string.match(s[2], "^rebuild (-?%d+)$")
            local borgo = string.match(s[2], "^borgo (.+)$")
            local tod = string.match(s[2], "^time ([%d.]+)$")
            local give = string.match(s[2], "^give (%S+ %d+)$")
            if n then
                core.event.emit("villages:rebuild", { index = tonumber(n) :: number })
            elseif borgo then
                core.event.emit("borgo:test", { player = ps[1], what = borgo })
            elseif tod then
                core.set_time(tonumber(tod) :: number)
            elseif give then
                local item, count = string.match(give, "^(%S+) (%d+)$")
                core.give_item(ps[1], item :: string, tonumber(count) :: number)
            else
                core.event.emit("ogre:test", { player = ps[1], what = s[2] })
            end
            core.log(`borgo_shot: {s[2]}`)
        end
    end
end)
LUAU

if [ "${XEPHYR:-0}" = 1 ]; then
    Xephyr :7 -screen 1280x720 -ac -br -title "borgo_shot" > /dev/null 2>&1 &
    XPID=$!
    export DISPLAY=:7
    sleep 2
fi

"$BUILD/src/server/cnp_server" --listen "$PORT" --ticks 0 --seed "$SEED" --mods "$T/mods" \
    --world-file "$T/w.world" --key-file "$T/server.key" > "$T/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 100); do
    grep -q "listening on UDP" "$T/server.log" && break
    sleep 0.3
done
grep -q "listening on UDP" "$T/server.log" || { echo "borgo_shot.sh: the server does not start:"; tail -20 "$T/server.log"; exit 1; }

cd "$T/run"
timeout $((AT + 60)) "$BUILD/src/client/cnp_client" --connect 127.0.0.1 --port "$PORT" --name borgo_shot \
    --player-key "$T/player.key" ${USE_AT:+--use-at "$USE_AT"} ${AUDIO:+--record-audio "$AUDIO"} --shot "$AT" --play-seconds "$(awk "BEGIN{print $AT + 3}")" > "$T/client.log" 2>&1 || true
cp "$T/server.log" "$T/client.log" "$OUT/"
grep -q "borgo_shot: placed" "$T/server.log" || { echo "borgo_shot.sh: never placed:"; grep -iE "borgo|ogre|error" "$T/server.log" | tail; exit 1; }
[ -f bench/play.png ] || { echo "borgo_shot.sh: no picture:"; tail -20 "$T/client.log"; exit 1; }
cp bench/play.png "$OUT/borgo.png"
echo "$OUT/borgo.png"
