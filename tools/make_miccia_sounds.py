#!/usr/bin/env python3
# mods/miccia's sounds: Pepe's cake going off, and what his other bombs do. Needs numpy, soundfile and ffmpeg.
#   uv run --no-project --with numpy --with soundfile python tools/make_miccia_sounds.py
# the cake: a soft wet burst, and a few bits falling
import os, subprocess, numpy as np, soundfile as sf
sr=48000; r=np.random.default_rng(7); n=int(sr*.95); t=np.arange(n)/sr
def band(x,lo,hi):
    f=np.fft.rfft(x); w=np.fft.rfftfreq(len(x),1/sr); f*=1/(1+(lo/np.maximum(w,1))**6)/(1+(w/hi)**6); return np.fft.irfft(f,len(x))
out=np.sin(2*np.pi*np.cumsum(55+95*np.exp(-t*26))/sr)*np.exp(-t*15)*.9
out+=band(r.normal(size=n),250,1700)*np.exp(-t*20)*np.minimum(t/.004,1)*1.5
wet=band(r.normal(size=n),500,2600)*(.5+.5*np.sin(2*np.pi*(38*t+6*t*t)))**3*np.exp(-t*10); out+=wet*1.3
for at in (.21,.29,.36,.47,.55,.68):
    k=int(sr*at); m=int(sr*.06); u=np.arange(m)/sr; f=r.uniform(170,420)
    out[k:k+m]+=(np.sin(2*np.pi*f*u*(1-2*u))+band(r.normal(size=m),300,1800)*1.2)*np.exp(-u*75)*r.uniform(.14,.3)
out*=np.minimum(1,(n-np.arange(n))/(sr*.05)); out/=np.abs(out).max()
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'mods', 'miccia')
def write(name, out, gain=.8):
    n = len(out); out = out * np.minimum(1, (n - np.arange(n)) / (sr * .05)); out = out / np.abs(out).max() * gain
    to = os.path.join(HERE, name)
    sf.write(to + '.wav', out.astype('float32'), sr)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', to + '.wav', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '5', to + '.ogg'], check=True)
    os.remove(to + '.wav')
write('splat', out)

def times(secs): return np.arange(int(sr * secs)) / sr
def noise(t, lo, hi): return band(r.normal(size=len(t)), lo, hi)
def slide(t, f): return np.sin(2 * np.pi * np.cumsum(f) / sr)
def smooth(x, a, b): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)

# a thump, a long way down a hole
t = times(.7)
write('tonfo', slide(t, 38 + 50 * np.exp(-t * 30)) * np.exp(-t * 9) + noise(t, 60, 300) * np.exp(-t * 16) * 2, .7)
# the ground shaking, then all the oil at once
t = times(6.6)
up = smooth(t, 1.9, 2.3) * (1 - smooth(t, 5.2, 6.5))
shake = smooth(t, 0, 1.8) * (1 - smooth(t, 2.0, 3.2) * .5) * (1 - smooth(t, 5, 6.4))
out = noise(t, 25, 90) * 5 * shake * (.7 + .3 * np.sin(2 * np.pi * 9 * t)) + noise(t, 180, 1500) * up * (.8 + .2 * noise(t, 2, 14) * 6) * 1.5
for at in np.arange(2.6, 6.3, .11):          # drops, coming down
    k = int(sr * (at + r.uniform(0, .1))); m = min(int(sr * .05), len(t) - k); u = np.arange(m) / sr
    out[k:k + m] += np.sin(2 * np.pi * r.uniform(160, 520) * u * (1 - 3 * u)) * np.exp(-u * 80) * r.uniform(.2, .7)
write('geyser', out)
# flowers: a soft puff, and a few glass notes falling through one another
t = times(3.6)
out = noise(t, 200, 2600) * np.exp(-t * 7) * np.minimum(t / .01, 1) * .8 + slide(t, 60 + 60 * np.exp(-t * 20)) * np.exp(-t * 10) * .6
for i, f in enumerate((1318.5, 1174.7, 987.8, 880, 784, 659.3, 587.3, 659.3, 784)):
    k = int(sr * (.12 + i * .26 + r.uniform(-.03, .03))); u = np.arange(len(t) - k) / sr
    out[k:] += (np.sin(2 * np.pi * f * u) + .35 * np.sin(2 * np.pi * f * 2.76 * u) * np.exp(-u * 6)) * np.exp(-u * 3.2) * .2
write('petali', out, .7)
# everything going in, and it shuts
t = times(3.5)
k = np.clip(t / 2.8, 0, 1); on = (t < 2.8)
out = (noise(t, 150, 900) * (1 - k) + noise(t, 700, 4200) * k) * k ** 1.6 * on * 1.6 + slide(t, 45 + 420 * k ** 3) * k ** 2 * on * .5
u = np.maximum(t - 2.8, 0); out += (t >= 2.8) * (slide(t, np.where(t >= 2.8, 48 + 130 * np.exp(-u * 40), 0)) * np.exp(-u * 11) * 1.6 + noise(t, 800, 5000) * np.exp(-u * 60))
write('risucchio', out)
# wet powder
t = times(4.4)
out = noise(t, 2200, 9000) * (np.exp(-t * 1.1) * .9 + .1) * np.minimum(t / .03, 1) * (1 - smooth(t, 3.6, 4.4)) * (.75 + .25 * noise(t, 3, 20) * 5)
write('vapore', out, .5)
# an iron door flung open
t = times(1.0)
out = noise(t, 300, 2400) * np.exp(-t * 34)
for f, d, g in ((132, 5, .8), (311, 7, .5), (547, 9, .4), (893, 13, .3)): out += np.sin(2 * np.pi * f * t) * np.exp(-t * d) * g
u = np.maximum(t - .22, 0); out += (t > .22) * (noise(t, 200, 1800) * np.exp(-u * 30) * .7 + np.sin(2 * np.pi * 98 * t) * np.exp(-u * 12) * .8)
write('anta', out, .7)
# knuckles on it, from inside
t = times(1.1); out = np.zeros(len(t))
for at, g in ((.02, 1), (.24, .8), (.46, 1)):
    k = int(sr * at); u = np.arange(len(t) - k) / sr
    out[k:] += (np.sin(2 * np.pi * 148 * u) * np.exp(-u * 26) + np.sin(2 * np.pi * 402 * u) * np.exp(-u * 34) * .5 + noise(u, 300, 1500) * np.exp(-u * 70)) * g
write('bussa', out, .75)
# a rope paid out and pulled tight
t = times(.6)
out = noise(t, 900, 5200) * smooth(t, 0, .05) * (1 - smooth(t, .2, .32)) * .7 + (t > .28) * np.sin(2 * np.pi * 170 * t) * np.exp(-np.maximum(t - .28, 0) * 18)
write('corda', out, .6)
# a bomb falling away, and then the same whistle coming back
t = times(1.5)
write('fischio', slide(t, 520 + 900 * smooth(t, 0, 1.5)) * smooth(t, 0, .5) * (1 - smooth(t, 1.2, 1.5)) + noise(t, 700, 2400) * smooth(t, 0, 1.2) * .4, .4)
# clods heaved up
t = times(.8)
out = np.zeros(len(t))
for at in np.arange(0, .6, .045):
    k = int(sr * (at + r.uniform(0, .03))); u = np.arange(len(t) - k) / sr; out[k:] += noise(u, 90, 900) * np.exp(-u * 42) * r.uniform(.3, 1)
write('terra', out, .55)
# the turbo: it catches, and is gone
t = times(4.6)
go = 1 / (1 + (np.maximum(t - .5, 0) / 1.6) ** 2)
out = (noise(t, 90, 1400) * 1.4 + slide(t, 70 + 130 * smooth(t, 0, 1.6) - 60 * smooth(t, 2, 4.4)) * .7) * smooth(t, 0, .12) * go * (1 - smooth(t, 3.6, 4.6))
write('turbo', out)
# into black water
t = times(1.0)
out = slide(t, 70 + 160 * np.exp(-t * 9)) * np.exp(-t * 11) * .7 + noise(t, 300, 3600) * np.exp(-t * 9) * np.minimum(t / .01, 1)
for at in (.3, .38, .5, .62):
    k = int(sr * at); u = np.arange(int(sr * .07)) / sr; out[k:k + len(u)] += np.sin(2 * np.pi * r.uniform(240, 620) * u * (1 + 4 * u)) * np.exp(-u * 60) * .35
write('tuffo', out, .65)
# and far out: a dull burst under it, and the water coming down
t = times(3.4)
out = slide(t, 32 + 34 * np.exp(-t * 6)) * np.exp(-t * 2.4) * 1.1 + noise(t, 150, 1300) * smooth(t, .1, .7) * np.exp(-np.maximum(t - .6, 0) * 1.6) * .7
write('onda', out, .7)
# number one hundred: its fuse, hissing up to the end
t = times(2.7)
out = noise(t, 1800, 9000) * (.35 + .65 * smooth(t, 0, 2.6)) * (.75 + .25 * noise(t, 4, 30) * 5) * smooth(t, 0, .08)
for at in np.arange(.1, 2.6, .09):
    k = int(sr * (at + r.uniform(0, .05))); u = np.arange(min(int(sr * .02), len(t) - k)) / sr; out[k:k + len(u)] += noise(u, 1500, 9000) * np.exp(-u * 300) * r.uniform(.5, 2)
write('miccia', out, .45)
# and it glues (cento_fx.luau has the same seconds): everything held in; the world apart; a piece home every .52, each a
# stone shut and a note higher than the last; and all the notes at once
t = times(12.5)
def bell(k, f, long, g):
    u = np.arange(len(t) - k) / sr
    out[k:] += sum(np.sin(2 * np.pi * f * m * u) * np.exp(-u * d / long) * a for m, d, a in ((1, 1, 1), (2.01, 1.7, .45), (2.98, 2.6, .25), (5.4, 6, .12))) * np.minimum(u / .004, 1) * g
out = noise(t, 300, 5000) * smooth(t, 0, .5) ** 3 * (t < .5) * .5
u = np.maximum(t - .5, 0); on = t >= .5
out += on * (slide(t, np.where(on, 34 + 80 * np.exp(-u * 9), 0)) * np.exp(-u * 1.5) * 1.5 + noise(t, 40, 700) * np.exp(-u * 3.2) * 1.4)
gap = smooth(t, .7, 2.2) * (1 - smooth(t, 7.2, 8.1))          # the gaps, and what blows in them
out += gap * (noise(t, 60, 420) * .7 * (.7 + .3 * np.sin(2 * np.pi * .31 * t)) + (np.sin(2 * np.pi * 73.4 * t) + np.sin(2 * np.pi * 77.8 * t)) * .10)
notes = (261.63, 329.63, 392, 440, 523.25, 587.33, 659.26, 783.99)
for i, f in enumerate(notes):
    at = 3.8 + i * .52
    k, home = int(sr * at), int(sr * (at + .55)); m = home - k; w = np.arange(m) / m      # it comes in
    out[k:home] += noise(np.arange(m) / sr, 400, 3800) * w ** 3 * .45
    v = np.arange(len(t) - home) / sr
    out[home:] += (np.sin(2 * np.pi * (62 + 90 * np.exp(-v * 40)) * v) * np.exp(-v * 13) * 1.1 + noise(v, 200, 2600) * np.exp(-v * 55) * 1.1) * (.8 + i * .05)
    bell(home, f, 1.5, .26)
k = int(sr * 8.1)
v = np.arange(len(t) - k) / sr
out[k:] += np.sin(2 * np.pi * (40 + 50 * np.exp(-v * 12)) * v) * np.exp(-v * 1.7) * 1.2
for f, g in ((130.81, .5), (196, .35), (261.63, .4), (329.63, .35), (392, .3), (523.25, .26), (659.26, .2), (1046.5, .12)): bell(k, f, 3.2, g * .8)
for i in range(16):                                           # it goes up, and stays
    bell(int(sr * (9.3 + i * .17)), notes[i % 8] * (2 if i < 8 else 4), .5, .045)
write('incolla', out * (1 - smooth(t, 11.6, 12.5)), .85)
