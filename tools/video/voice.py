# La voce fuori campo: ogni riga di script.tsv (ID<TAB>testo) diventa
# $CNP_VIDEO_DIR/voice/v_ID.wav, con Piper (voce en_US ryan, rallentata),
# poi abbassata di tono e normalizzata. Stampa la durata di ogni pezzo:
# un segmento di edit.py deve durare almeno la sua voce più mezzo secondo.
#   python3 tools/video/voice.py
import subprocess, os
HERE = os.path.dirname(os.path.abspath(__file__))
V = os.environ.get("CNP_VIDEO_DIR", os.path.expanduser("~/Video/CubesAndPortals-video"))
P = os.path.expanduser("~/.local/share/piper")
os.makedirs(f"{V}/voice", exist_ok=True)
os.chdir(f"{V}/voice")
for line in open(f"{HERE}/script.tsv"):
    id_, text = line.rstrip("\n").split("\t", 1)
    subprocess.run([f"{P}/venv/bin/piper", "-m", f"{P}/voices/en_US-ryan-high.onnx", "--length-scale", "1.2",
                    "--sentence-silence", "0.5", "-f", f"raw_{id_}.wav"], input=text.encode(), check=True,
                   stderr=subprocess.DEVNULL)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"raw_{id_}.wav", "-af",
                    "rubberband=pitch=0.9:formant=preserved,equalizer=f=120:t=q:w=1:g=3,highpass=f=60,loudnorm=I=-18:TP=-2",
                    "-ar", "48000", "-ac", "2", f"v_{id_}.wav"], check=True)
    d = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f"v_{id_}.wav"],
                       capture_output=True, text=True).stdout.strip()
    print(id_, d)
