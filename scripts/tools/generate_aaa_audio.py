"""Stage 1: synthesize crisp PCM WAV SFX for the DMC Gothic game.

Usage: python scripts/tools/generate_aaa_audio.py
Writes 10 .wav files into assets/audio/sfx/.
"""
import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")
SR = 44100
rng = np.random.default_rng(1337)


def env(n, attack=0.01, decay=0.3, power=2.0):
    t = np.linspace(0.0, 1.0, n, endpoint=False)
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    d = np.exp(-t / max(decay, 1e-4))
    return (a * d) ** power


def noise(n):
    return rng.uniform(-1.0, 1.0, n)


def lowpass(x, a):
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def band(x, lo, hi):
    return lowpass(x, hi) - lowpass(x, lo)


def sine_sweep(n, f0, f1, shape=1.0):
    t = np.linspace(0.0, 1.0, n, endpoint=False)
    f = f0 * (1.0 - t) + f1 * t
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) ** shape


def normalize(x, peak=0.89):
    m = float(np.max(np.abs(x))) or 1.0
    return x / m * peak


def write(name, data, stereo=False):
    if stereo:
        pcm = np.stack([data, data * 0.96], axis=-1)
    else:
        pcm = data
    pcm = np.clip(pcm, -1.0, 1.0)
    ints = (pcm * 32767.0).astype(np.int16)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(ints.tobytes())
    print("%-28s %.2fs %s" % (name, len(data) / SR, os.path.getsize(path)))


def slash(dur=0.42, heavy=False):
    n = int(SR * dur)
    whoosh = band(noise(n), 0.02, 0.35) * env(n, 0.06, 0.28 if not heavy else 0.36, 1.6)
    ring = sine_sweep(n, 4200 if not heavy else 2900, 1500) * env(n, 0.004, 0.10, 2.2) * 0.35
    metal = band(noise(n), 0.10, 0.6) * env(n, 0.002, 0.05, 3.0) * 0.5
    out = whoosh * 0.8 + ring + metal
    if heavy:
        out += sine_sweep(n, 140, 55) * env(n, 0.01, 0.2, 1.5) * 0.4
    return normalize(out)


def pistol():
    n = int(SR * 0.30)
    crack = band(noise(n), 0.12, 0.9) * env(n, 0.001, 0.035, 3.0)
    thump = sine_sweep(n, 160, 60) * env(n, 0.001, 0.08, 2.0)
    tail = band(noise(n), 0.03, 0.2) * env(n, 0.02, 0.18, 1.4) * 0.25
    return normalize(crack + thump * 0.8 + tail)


def impact():
    n = int(SR * 0.38)
    thud = sine_sweep(n, 120, 48) * env(n, 0.001, 0.09, 1.8)
    clang = (sine_sweep(n, 2600, 900) * 0.4 + sine_sweep(n, 3900, 1400) * 0.2) * env(n, 0.001, 0.12, 2.0)
    grit = band(noise(n), 0.15, 0.8) * env(n, 0.001, 0.05, 3.0)
    return normalize(thud + clang + grit * 0.6)


def whoosh(dur=0.34, low=False):
    n = int(SR * dur)
    x = band(noise(n), 0.03 if low else 0.08, 0.28 if low else 0.5)
    return normalize(x * env(n, 0.08, 0.5, 1.4))


def footstep():
    n = int(SR * 0.18)
    click = band(noise(n), 0.25, 0.9) * env(n, 0.001, 0.02, 3.0)
    body = sine_sweep(n, 190, 90) * env(n, 0.001, 0.05, 2.0)
    return normalize(click * 0.7 + body)


def demon_defeat():
    n = int(SR * 1.1)
    growl = sine_sweep(n, 220, 55) * env(n, 0.02, 0.4, 1.2)
    rasp = band(noise(n), 0.05, 0.3) * env(n, 0.05, 0.5, 1.0)
    shimmer = np.sin(2 * np.pi * 1400 * np.linspace(0, 1, n) * (1 + np.linspace(0, 3, n))) * env(n, 0.2, 0.6, 1.5) * 0.2
    return normalize(growl + rasp * 0.6 + shimmer)


def ambience(dur=12.0):
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    breeze = band(noise(n), 0.002, 0.05)
    breeze_env = 0.5 + 0.35 * np.sin(2 * np.pi * t / dur * 2.0) + 0.15 * np.sin(2 * np.pi * t / dur * 7.0)
    water = band(noise(n), 0.05, 0.22) * (0.35 + 0.3 * np.sin(2 * np.pi * t / dur * 3.0 + 1.3))
    birds = np.zeros(n)
    for _ in range(6):
        s = int(rng.uniform(0.5, dur - 1.2) * SR)
        m = int(SR * 0.18)
        chirp = np.sin(2 * np.pi * np.cumsum(np.linspace(2200, 3400, m)) / SR) * env(m, 0.05, 0.25, 2.0) * 0.12
        birds[s:s + m] += chirp[:n - s]
    x = breeze * breeze_env * 0.6 + water * 0.5 + birds
    # Loop-safe crossfade of the head/tail.
    fade = int(SR * 1.0)
    head = x[:fade].copy()
    x[:fade] = x[:fade] * np.linspace(0, 1, fade) + x[-fade:] * np.linspace(1, 0, fade)
    x = x[:-fade]
    return normalize(x, 0.55)


def main():
    os.makedirs(OUT, exist_ok=True)
    write("sword_slash_1.wav", slash(0.40))
    write("sword_slash_2.wav", slash(0.36))
    write("sword_slash_heavy.wav", slash(0.52, heavy=True))
    write("pistol_shot.wav", pistol())
    write("hit_impact.wav", impact())
    write("dash_whoosh.wav", whoosh(0.30, low=True))
    write("jump_whoosh.wav", whoosh(0.26))
    write("footstep_stone.wav", footstep())
    write("demon_defeat.wav", demon_defeat())
    write("daylight_city_ambience.wav", ambience(12.0), stereo=True)
    print("AUDIO_DONE")


if __name__ == "__main__":
    main()
