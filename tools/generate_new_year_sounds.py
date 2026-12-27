#!/usr/bin/env python3
"""KadakStore OSS v3.14.0 — New Year 2027 sounds, fully procedural.

No samples, no sample libraries: every sample is synthesised here from
a fixed seed, so the sounds are reproducible and auditable (provenance
entry in ASSETS_LICENSE.md).

  * new_year_crackers.ogg (~6s): firework show — whistle rises, deep
    boom thumps (low sine drop + noise burst), crackle pops raining
    after each burst, one big finale. Peak -6 dBFS.
  * new_year_tick.ogg (~0.15s): countdown last-10-seconds tick —
    short filtered click + soft 1568Hz ping. Peak -10 dBFS.

Usage:
    python3 tools/generate_new_year_sounds.py [--out-dir DIR]

Writes the two .ogg files (Vorbis mono 44.1kHz, needs ffmpeg with
libvorbis) and *_base64.txt wrapped Dart string literals. The base64
is embedded in app/lib/core/widgets/new_year_sound.dart because the
repo is pushed through a text-only snapshot flow that cannot carry
binaries.
"""

import argparse
import base64
import math
import os
import subprocess
import sys
import wave

import numpy as np

SEED = 20270101
SAMPLE_RATE = 44100


def lowpass(x, cutoff, sr):
    """One-pole low-pass, sample by sample (small files only)."""
    alpha = 1.0 - math.exp(-2 * math.pi * cutoff / sr)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def boom(rng, sr, duration=1.1, size=1.0):
    """Firework burst: sub thump + noise blast + crackle rain."""
    n = int(duration * sr)
    t = np.arange(n) / sr
    # Deep thump: sine sweeping 110Hz -> 38Hz, fast decay.
    freq = 110 * np.exp(-t * 6) + 38
    phase = np.cumsum(freq) / sr * 2 * math.pi
    thump = np.sin(phase) * np.exp(-t * 7) * 0.95 * size
    # Noise blast, low-passed, decays slower than thump.
    noise = rng.standard_normal(n)
    blast = lowpass(noise, 900, sr) * np.exp(-t * 5.5) * 1.5 * size
    hiss = lowpass(rng.standard_normal(n), 6000, sr) * np.exp(-t * 9) * 0.35
    out = thump + blast + hiss
    # Crackle pops: chhote-chhote phatne ki awaaz baarish jaisi.
    pops = int(90 * size)
    for _ in range(pops):
        start = int(rng.uniform(0.05, duration * 0.92) * sr)
        length = int(rng.uniform(0.004, 0.02) * sr)
        end = min(n, start + length)
        if end <= start:
            continue
        seg_t = np.arange(end - start) / sr
        amp = rng.uniform(0.12, 0.5) * math.exp(-start / sr * 2.2)
        out[start:end] += (
            rng.standard_normal(end - start) * np.exp(-seg_t * 260) * amp
        )
    return out


def whistle(rng, sr, duration=0.55):
    """Rocket upar jaane ki seeti: sine 900Hz -> 2400Hz + halki hawa."""
    n = int(duration * sr)
    t = np.arange(n) / sr
    freq = 900 + 1500 * (t / duration) ** 1.4
    phase = np.cumsum(freq) / sr * 2 * math.pi
    env = np.sin(math.pi * t / duration) ** 1.5
    return np.sin(phase) * env * 0.16 + lowpass(
        rng.standard_normal(n), 3000, sr
    ) * env * 0.05


def render_crackers(rng, sr):
    duration = 6.0
    out = np.zeros(int(duration * sr))

    def add(signal, at):
        start = int(at * sr)
        end = min(len(out), start + len(signal))
        if end > start:
            out[start:end] += signal[: end - start]

    # Show: seeti -> dhamaka, teen baar, phir bada finale.
    add(whistle(rng, sr), 0.05)
    add(boom(rng, sr, 1.2, 1.0), 0.62)
    add(whistle(rng, sr, 0.45), 1.55)
    add(boom(rng, sr, 1.1, 0.85), 2.02)
    add(boom(rng, sr, 1.0, 0.7), 2.75)
    add(whistle(rng, sr, 0.6), 3.35)
    add(boom(rng, sr, 1.6, 1.25), 3.98)  # finale
    add(boom(rng, sr, 1.2, 0.8), 4.55)
    # Aakhri crackle baarish.
    tail = boom(rng, sr, 1.4, 0.45)
    add(tail * 0.6, 4.6)
    return out


def render_tick(rng, sr):
    duration = 0.15
    n = int(duration * sr)
    t = np.arange(n) / sr
    click = rng.standard_normal(n) * np.exp(-t * 320) * 0.7
    ping = np.sin(2 * math.pi * 1568 * t) * np.exp(-t * 55) * 0.55
    return click + ping


def finish(signal, peak_dbfs, sr):
    # 8ms fades, click na aaye.
    fade = int(0.008 * sr)
    signal = signal.copy()
    signal[:fade] *= np.linspace(0, 1, fade)
    signal[-fade:] *= np.linspace(1, 0, fade)
    peak = np.max(np.abs(signal)) or 1.0
    target = 10 ** (peak_dbfs / 20)
    return signal / peak * target


def write_ogg_and_base64(signal, name, out_dir, sr):
    wav_path = os.path.join(out_dir, name + ".wav")
    ogg_path = os.path.join(out_dir, name + ".ogg")
    pcm = (np.clip(signal, -1, 1) * 32767).astype(np.int16)
    with wave.open(wav_path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(sr)
        wav.writeframes(pcm.tobytes())
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", wav_path,
         "-c:a", "libvorbis", "-q:a", "3", ogg_path],
        check=True,
    )
    os.remove(wav_path)
    with open(ogg_path, "rb") as f:
        encoded = base64.b64encode(f.read()).decode()
    lines = [encoded[i:i + 76] for i in range(0, len(encoded), 76)]
    txt_path = os.path.join(out_dir, name + "_base64.txt")
    with open(txt_path, "w") as f:
        for line in lines:
            f.write(f"      '{line}'\n")
    print(f"{name}.ogg {os.path.getsize(ogg_path)} bytes, "
          f"base64 {len(encoded)} chars -> {txt_path}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out-dir", default=".")
    args = parser.parse_args()
    os.makedirs(args.out_dir, exist_ok=True)
    rng = np.random.default_rng(SEED)
    crackers = finish(render_crackers(rng, SAMPLE_RATE), -6.0, SAMPLE_RATE)
    tick = finish(render_tick(rng, SAMPLE_RATE), -10.0, SAMPLE_RATE)
    write_ogg_and_base64(crackers, "new_year_crackers", args.out_dir,
                         SAMPLE_RATE)
    write_ogg_and_base64(tick, "new_year_tick", args.out_dir, SAMPLE_RATE)


if __name__ == "__main__":
    sys.exit(main())
