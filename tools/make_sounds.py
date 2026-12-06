# Makes the app's little sounds from scratch (no recordings, no licences): python3 tools/make_sounds.py
# purr.wav: a soft purr that loops cleanly. crunch.wav: a short munch for treats.
import wave, numpy as np, os
RATE = 22050
out = os.path.join(os.path.dirname(__file__), "..", "App", "Resources", "Sounds")
rng = np.random.default_rng(7)

def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.zeros_like(x); prev = 0.0
    for i, v in enumerate(x):
        prev = (1 - a) * v + a * prev; y[i] = prev
    return y

def save(name, x, peak=0.6):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    with wave.open(os.path.join(out, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

# Purr: rumbling noise pulsed about 25 times a second, breathing in and out over two seconds.
n = RATE * 2
t = np.arange(n) / RATE
noise = lowpass(lowpass(rng.standard_normal(n), 220), 220)
pulse = (0.5 + 0.5 * np.cos(2 * np.pi * 25 * t)) ** 3
breath = 0.55 + 0.45 * np.abs(np.sin(np.pi * t / 1.0))          # louder breathing out
hum = 0.35 * np.sin(2 * np.pi * 25 * t) * pulse
purr = (noise * 6 + hum) * pulse * breath
fade = np.minimum(1, np.minimum(t, t[::-1]) / 0.05)                # no click at the loop point
save("purr.wav", purr * fade, 0.5)

# Crunch: three quick bites of bright noise.
n = int(RATE * 0.7)
t = np.arange(n) / RATE
crunch = np.zeros(n)
for start in (0.0, 0.22, 0.44):
    k = (t >= start) & (t < start + 0.12)
    env = np.exp(-(t[k] - start) * 40)
    crunch[k] += rng.standard_normal(k.sum()) * env
crunch = crunch - lowpass(crunch, 600)
save("crunch.wav", crunch, 0.45)
print("made purr.wav and crunch.wav")
