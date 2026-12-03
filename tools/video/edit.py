# Il montaggio: ogni voce di SEGS è (clip, inizio in secondi, durata, voce,
# titolo). clip è un file in $CNP_VIDEO_DIR/raw/ senza .mkv (None: fondo nero
# col titolo al centro); la voce è voice/v_ID.wav di voice.py; il titolo va in
# basso a sinistra, "END" fa la chiusura. Ogni segmento ha dissolvenze di 0.4 s
# e l'audio del gioco al 30% sotto la voce, che parte dopo mezzo secondo.
# Esce $CNP_VIDEO_DIR/CubesAndPortals-overview.mp4.
#   python3 tools/video/edit.py
import subprocess, os
V = os.environ.get("CNP_VIDEO_DIR", os.path.expanduser("~/Video/CubesAndPortals-video"))
os.makedirs(f"{V}/seg", exist_ok=True)
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
# (clip, start, seconds, voice, title)
SEGS = [
    (None, 0, 4.0, "00", "CUBES AND PORTALS"),
    ("13_sandbox_fly", 2.0, 12.0, "01", ""),
    ("01_plaza_to_track", 1.5, 8.0, "02", "The plaza"),
    ("02_track_race", 15.0, 22.0, "03", "The track"),
    ("02_track_race", 120.5, 12.0, "04", ""),
    ("04_inferno", 1.0, 9.0, "05", "The Inferno"),
    ("03_arena", 0.5, 8.5, "06", "The base"),
    ("10_arpg", 1.0, 14.0, "07", "The wastes"),
    ("05_chambers", 1.0, 8.5, "08", "The test chambers"),
    ("06_backrooms", 1.0, 10.0, "09", "The backrooms"),
    ("07_parkour", 1.0, 7.0, "10", "The parkour course"),
    ("08_platformer", 0.5, 12.0, "11", "The platform game"),
    ("09_shmup", 0.5, 5.0, "12", "The arcade shooter"),
    ("11_defense", 0.5, 8.0, "13", "Tower defense"),
    ("12_skies", 1.0, 13.0, "14", "The cloud world"),
    ("13_sandbox_fly", 7.5, 12.5, "15", "END"),
]
def esc(t): return t.replace(":", "\\:").replace("'", "\\'")
parts = []
for i, (clip, start, dur, voice, title) in enumerate(SEGS):
    out = f"{V}/seg/{i:02d}.mp4"
    vo = f"{V}/voice/v_{voice}.wav"
    fade = f"fade=t=in:st=0:d=0.4,fade=t=out:st={dur-0.4}:d=0.4"
    if clip is None:
        src = ["-f", "lavfi", "-i", f"color=c=black:s=1920x1080:r=30:d={dur}",
               "-f", "lavfi", "-i", f"anullsrc=r=48000:cl=stereo:d={dur}"]
        vf = (f"[0:v]drawtext=fontfile={FONT}:text='{esc(title)}':fontsize=110:fontcolor=white:"
              f"x=(w-tw)/2:y=(h-th)/2,{fade},format=yuv420p[v]")
        ga = "[1:a]"
    else:
        src = ["-ss", str(start), "-t", str(dur), "-i", f"{V}/raw/{clip}.mkv"]
        vf = "[0:v]scale=1920:1080,setsar=1"
        if title == "END":
            vf += (f",drawtext=fontfile={FONT}:text='CUBES AND PORTALS':fontsize=96:fontcolor=white:"
                   f"shadowcolor=black@0.7:shadowx=4:shadowy=4:x=(w-tw)/2:y=h/2-120:enable='gte(t,5)',"
                   f"drawtext=fontfile={FONT}:text='0.21.0-alpha.5  ·  open source  ·  github.com':fontsize=40:"
                   f"fontcolor=white:shadowcolor=black@0.7:shadowx=3:shadowy=3:x=(w-tw)/2:y=h/2+10:enable='gte(t,6)'")
        elif title:
            vf += (f",drawtext=fontfile={FONT}:text='{esc(title)}':fontsize=60:fontcolor=white:"
                   f"shadowcolor=black@0.8:shadowx=3:shadowy=3:x=90:y=h-170:"
                   f"alpha='if(lt(t,0.6),t/0.6,if(lt(t,3.6),1,max(0,(4.4-t)/0.8)))'")
        vf += f",{fade},format=yuv420p[v]"
        ga = "[0:a]"
    fc = (vf + f";{ga}volume=0.3,afade=t=in:d=0.4,afade=t=out:st={dur-0.5}:d=0.5[g];"
          f"[{2 if clip is None else 1}:a]adelay=500|500,apad[vo];[g][vo]amix=inputs=2:duration=first:normalize=0[a]")
    cmd = ["ffmpeg", "-loglevel", "error", "-y", *src, "-i", vo, "-filter_complex", fc, "-map", "[v]", "-map", "[a]",
           "-t", str(dur), "-r", "30", "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-c:a", "aac", "-b:a", "192k",
           "-ar", "48000", out]
    subprocess.run(cmd, check=True)
    parts.append(out)
    print("ok", i, clip, title)
with open(f"{V}/seg/list.txt", "w") as f:
    for p in parts: f.write(f"file '{p}'\n")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{V}/seg/list.txt",
                "-c", "copy", f"{V}/CubesAndPortals-overview.mp4"], check=True)
print("done")
