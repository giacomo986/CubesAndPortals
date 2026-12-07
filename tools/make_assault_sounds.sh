#!/bin/bash
# The assault's own sounds (games/assault/mods/assault_game), the ones the
# front does not have: Basoalth, his core and dimension, the shop and the
# ziplines. The guns and engines stay the front's (tools/make_front_sounds.py).
#
# Made 2026-12-07 with Stable Audio Open on this machine (the sfx-gen MCP: 40
# steps, cfg 7), the raw takes kept in ~/dev/CubesAndPortals-extra/sound/assault.
# This turns those takes into the game's files: mono, 44.1 kHz, the silence at
# the end cut, peak at -3 dBFS, 80 ms faded out, Vorbis q4.
#
#   name         seconds  seed        prompt
#   giant_roar   3        2137279818  enormous monster giant roaring in pain, deep guttural bellow, huge creature, cinematic
#   giant_step   2        168562108   giant footstep impact, heavy stomp on rock floor, ground shaking thud with rumble
#   collapse     5        1581291722  massive stone ceiling collapsing, rocks crumbling and falling, deep rumble, cave-in
#   pylon_down   2        275379231   electric energy pylon destroyed, high voltage zap and sparks, electrical explosion with crackle, sci-fi
#   shield_down  2.5      2023101022  energy shield powering down, sci-fi force field collapsing, descending electric whine
#   orb          1.5      693855847   dark magic energy orb thrown, whooshing fireball of purple energy flying past, sci-fi
#   taken        3        82295133    military war horn and brass fanfare, short victory call, battle position captured
#   buy          1        284991669   cash register purchase, coins clinking and drawer ching, short
#   zip          2.5      1034603625  metal pulley sliding fast down a steel zipline cable, whirring zip
#   portal_open  4        1143288664  huge interdimensional portal opening, deep swelling whoosh with shimmering energy, epic sci-fi
#
# (each prompt ended in ", high quality"; giant_roar was the first of two takes.)
#
#   tools/make_assault_sounds.sh [RAW_DIR]
set -eu
RAW="${1:-$HOME/dev/CubesAndPortals-extra/sound/assault}"
OUT="$(cd "$(dirname "$0")/.." && pwd)/games/assault/mods/assault_game"
TMP="$(mktemp --suffix .wav)"
trap 'rm -f "$TMP"' EXIT
for name in giant_roar giant_step collapse pylon_down shield_down orb taken buy zip portal_open; do
    ffmpeg -hide_banner -loglevel error -y -i "$RAW/$name.wav" -ac 1 -ar 44100 \
        -af "silenceremove=stop_periods=-1:stop_threshold=-50dB:stop_duration=0.25" "$TMP"
    peak=$(ffmpeg -hide_banner -i "$TMP" -af volumedetect -f null - 2>&1 | awk '/max_volume/ {print $5}')
    dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$TMP")
    gain=$(python3 -c "print(-3 - ($peak))")
    fade=$(python3 -c "print(max(0, $dur - 0.08))")
    ffmpeg -hide_banner -loglevel error -y -i "$TMP" -af "volume=${gain}dB,afade=t=out:st=$fade:d=0.08" \
        -c:a libvorbis -q:a 4 "$OUT/$name.ogg"
    echo "$name.ogg  ${dur}s"
done
