# Joins whole clips one after the other, with a 1 s transition between them
# (xfade on the picture, acrossfade on the sound) and a fade at both ends.
# No titles, no voice: for that, edit.py. Clips must be 60 fps with sound,
# as rec.sh records them.
#   python3 tools/video/join.py OUT.mp4 clip1.mkv clip2.mkv ...
import subprocess, sys
T = 1.0
TRANS = ["fade", "smoothleft", "circleopen", "fadeblack", "dissolve"]
out, clips = sys.argv[1], sys.argv[2:]
dur = [float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration",
       "-of", "csv=p=0", c])) - 0.1 for c in clips]
f, v, a, off = [], "[v0]", "[a0]", 0.0
for i in range(len(clips)):
    f.append(f"[{i}:v]fps=60,settb=AVTB,format=yuv420p[v{i}];[{i}:a]aresample=48000[a{i}]")
for i in range(1, len(clips)):
    off += dur[i-1] - T
    f.append(f"{v}[v{i}]xfade=transition={TRANS[(i-1) % len(TRANS)]}:duration={T}:offset={off:.3f}[x{i}]")
    f.append(f"{a}[a{i}]acrossfade=d={T}[y{i}]")
    v, a = f"[x{i}]", f"[y{i}]"
total = sum(dur) - T * (len(clips) - 1)
f.append(f"{v}fade=t=in:d=0.6,fade=t=out:st={total-1:.3f}:d=1[v]")
f.append(f"{a}afade=t=in:d=0.6,afade=t=out:st={total-1:.3f}:d=1[a]")
cmd = ["ffmpeg", "-loglevel", "error", "-stats", "-y"]
for c in clips: cmd += ["-i", c]
cmd += ["-filter_complex", ";".join(f), "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-preset", "medium",
        "-crf", "18", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out]
subprocess.run(cmd, check=True)
print(f"done {total:.1f}s -> {out}")
