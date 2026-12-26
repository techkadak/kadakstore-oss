#!/usr/bin/env python3
"""KadakStore OSS v3.12.0 — winter opening sound, fully procedural.

No samples, no sample libraries: every sample is synthesised here from a
fixed seed, so the sound is reproducible and auditable (provenance entry in
ASSETS_LICENSE.md). Design follows REQUIREMENTS.md §8 of the v3.12.0
winter-opening spec (2.4s, synced to the frost-fern reveal beats):

  * 0.40-1.70s  frost crackle: granular micro-clicks (2-8ms band-passed
                noise bursts), density following fern growth, peaking
                ~1.5s, then thinning.
  * 1.80s       ice chime (logo reveal hit): additive inharmonic bell
                partials (ratios 1, 2.76, 5.4, 8.93 of a 2093Hz base,
                slight detune, higher partials decay faster) + a soft
                784Hz sine fundamental for warmth. One hit, no melody.
  * 1.80-2.40s  resolve tail: chime decay + faint filtered-noise breath.
  * Peak normalised to -6 dBFS in file (master volume is applied at
    playback); 8ms fades at both ends so there is no click.

Usage:
    python3 tools/generate_winter_intro_sound.py [--out-dir DIR]

Writes winter_intro.ogg (Vorbis mono 44.1kHz, needs ffmpeg with
libvorbis) and winter_intro_base64.txt (wrapped Dart string literals)
into the output dir (default: current directory). The base64 is embedded
in app/lib/features/splash_onboarding/intro_sound.dart because the repo
is pushed through a text-only snapshot flow that cannot carry binaries.
Verify levels after rendering:  ffmpeg -i winter_intro.ogg -af
volumedetect -f null -
"""

import argparse
import base64
import math
import os
import subprocess
import sys
import wave

import numpy as np

SEED = 20261226
SAMPLE_RATE = 44100
DURATION_S = 2.4
PEAK_DBFS = -6.0


def biquad_bandpass(x, freq, q, sr):
    """RBJ band-pass (constant 0 dB peak gain), applied sample by sample."""
    w0 = 2 * math.pi * freq / sr
    alpha = math.sin(w0) / (2 * q)
    b0, b1, b2 = alpha, 0.0, -alpha
    a0 = 1 + alpha
    a1 = -2 * math.cos(w0)
    a2 = 1 - alpha
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for i in range(len(x)):
        xi = x[i]
        yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        y[i] = yi
        x2, x1 = x1, xi
        y2, y1 = y1, yi
    return y


def one_pole_lowpass(x, freq, sr):
    a = 1 - math.exp(-2 * math.pi * freq / sr)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def crackle_envelope(t):
    """Grain density 0..1: swell from 0.4s, peak ~1.5s, thin by 1.7s."""
    if t < 0.40 or t > 1.72:
        return 0.0
    if t < 1.50:
        return ((t - 0.40) / 1.10) ** 1.4
    return max(0.0, 1.0 - (t - 1.50) / 0.22)


def render():
    rng = np.random.default_rng(SEED)
    n = int(SAMPLE_RATE * DURATION_S)
    t = np.arange(n) / SAMPLE_RATE
    mix = np.zeros(n)

    # --- Frost crackle: granular micro-clicks ---------------------------
    crackle = np.zeros(n)
    grains = 520
    placed = 0
    attempts = 0
    while placed < grains and attempts < grains * 40:
        attempts += 1
        start_s = rng.uniform(0.40, 1.72)
        if rng.uniform() > crackle_envelope(start_s):
            continue
        dur_ms = rng.uniform(2.0, 8.0)
        length = max(8, int(SAMPLE_RATE * dur_ms / 1000))
        start = int(start_s * SAMPLE_RATE)
        if start + length >= n:
            continue
        burst = rng.standard_normal(length)
        # Fast attack, exponential decay: a click, not a hiss.
        env = np.exp(-np.arange(length) / (length * 0.32))
        env[:3] *= np.linspace(0.2, 1.0, 3)
        amp = rng.uniform(0.25, 1.0) * (0.35 + 0.65 * crackle_envelope(start_s))
        crackle[start:start + length] += burst * env * amp
        placed += 1
    # "Ice forming", not static: band-pass high, then a gentle high shelf
    # via differencing blend.
    crackle = biquad_bandpass(crackle, 4600, 0.7, SAMPLE_RATE)
    crackle = biquad_bandpass(crackle, 7200, 0.9, SAMPLE_RATE) * 0.6 + crackle * 0.7
    peak = np.max(np.abs(crackle)) or 1.0
    mix += crackle / peak * 0.16

    # --- Ice chime at 1.80s (logo reveal) -------------------------------
    chime_start = int(1.80 * SAMPLE_RATE)
    ct = t[chime_start:] - 1.80
    chime = np.zeros_like(ct)
    base = 2093.0  # ~C7, bright ice partials above it
    partials = [
        # (ratio, amplitude, decay tau seconds, detune cents)
        (1.00, 0.55, 0.42, 0.0),
        (2.76, 0.34, 0.26, 4.0),
        (5.40, 0.20, 0.15, -6.0),
        (8.93, 0.10, 0.08, 9.0),
    ]
    for ratio, amp, tau, cents in partials:
        freq = base * ratio * (2 ** (cents / 1200))
        if freq >= SAMPLE_RATE / 2:
            continue
        chime += amp * np.sin(2 * math.pi * freq * ct) * np.exp(-ct / tau)
    # Warm lower fundamental so it never reads as a phone notification.
    chime += 0.30 * np.sin(2 * math.pi * 784.0 * ct) * np.exp(-ct / 0.50)
    chime += 0.12 * np.sin(2 * math.pi * 1568.0 * ct) * np.exp(-ct / 0.30)
    # 3ms attack ramp, no click.
    attack = min(len(chime), int(0.003 * SAMPLE_RATE))
    chime[:attack] *= np.linspace(0.0, 1.0, attack)
    mix[chime_start:] += chime * 0.85

    # --- Resolve breath 1.80-2.40s --------------------------------------
    breath = rng.standard_normal(n)
    breath = one_pole_lowpass(breath, 900, SAMPLE_RATE)
    breath_env = np.zeros(n)
    seg = (t >= 1.80) & (t <= 2.40)
    breath_env[seg] = np.sin(np.pi * (t[seg] - 1.80) / 0.60) ** 2
    bpeak = np.max(np.abs(breath)) or 1.0
    mix += breath / bpeak * breath_env * 0.035

    # --- End fades + peak normalise to -6 dBFS --------------------------
    fade = int(0.008 * SAMPLE_RATE)
    mix[:fade] *= np.linspace(0.0, 1.0, fade)
    mix[-fade:] *= np.linspace(1.0, 0.0, fade)
    peak = np.max(np.abs(mix)) or 1.0
    mix *= (10 ** (PEAK_DBFS / 20)) / peak
    return mix


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", default=".")
    args = parser.parse_args()
    os.makedirs(args.out_dir, exist_ok=True)

    samples = render()
    wav_path = os.path.join(args.out_dir, "winter_intro.wav")
    pcm = (np.clip(samples, -1, 1) * 32767).astype("<i2")
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm.tobytes())

    ogg_path = os.path.join(args.out_dir, "winter_intro.ogg")
    result = subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", wav_path,
         "-c:a", "libvorbis", "-q:a", "3", "-ac", "1", "-ar", str(SAMPLE_RATE),
         ogg_path],
        capture_output=True, text=True,
    )
    if result.returncode != 0:
        print(f"ffmpeg failed:\n{result.stderr}", file=sys.stderr)
        return 1

    with open(ogg_path, "rb") as f:
        ogg = f.read()
    b64 = base64.b64encode(ogg).decode()
    b64_path = os.path.join(args.out_dir, "winter_intro_base64.txt")
    with open(b64_path, "w") as f:
        for i in range(0, len(b64), 100):
            f.write(f"      '{b64[i:i + 100]}'\n")

    peak_db = 20 * math.log10(np.max(np.abs(samples)))
    rms_db = 20 * math.log10(np.sqrt(np.mean(samples ** 2)))
    print(f"seed={SEED} duration={DURATION_S}s sr={SAMPLE_RATE}")
    print(f"peak={peak_db:.2f} dBFS rms={rms_db:.2f} dBFS")
    print(f"ogg={len(ogg)} bytes base64={len(b64)} chars")
    print(f"wrote {ogg_path} and {b64_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
