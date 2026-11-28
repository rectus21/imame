#!/usr/bin/env python3
"""Generate realistic physical-acoustic WAV foley sets for all 5 material families.

Synthesizes 60 mono 16-bit PCM WAV files (44.1 kHz) across:
  oltu, kehribar, kuka, yesim, lapis
Each folder receives 12 files:
  bead_1..8.wav (Hertzian contact + modal body + micro-bounce + hand-cup reflection)
  slide_1..2.wav (braided cord friction whisper)
  marker.wav (durak collar metallic resonance + double-settle click)
  imam.wav (heavier imame impact + hatime collar + subtle tassel swish tail)
"""

import math
import os
import shutil
import wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS_DIR = os.path.join(ROOT, "assets", "sounds")
SR = 44100


def bandpass_noise(
    rng: np.random.Generator,
    n: int,
    low_hz: float,
    high_hz: float,
) -> np.ndarray:
    """Create unit-RMS noise constrained smoothly to [low_hz, high_hz] via FFT."""
    white = rng.normal(0.0, 1.0, n)
    spec = np.fft.rfft(white)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)

    mask = np.zeros_like(freqs)
    lo_edge = max(20.0, low_hz * 0.72)
    hi_edge = min(SR * 0.49, high_hz * 1.25)

    for idx, f in enumerate(freqs):
        if f <= lo_edge or f >= hi_edge:
            mask[idx] = 0.0
        elif f < low_hz:
            u = (f - lo_edge) / max(1.0, low_hz - lo_edge)
            mask[idx] = 0.5 * (1.0 - math.cos(math.pi * u))
        elif f > high_hz:
            u = (hi_edge - f) / max(1.0, hi_edge - high_hz)
            mask[idx] = 0.5 * (1.0 - math.cos(math.pi * u))
        else:
            mask[idx] = 1.0

    filtered = np.fft.irfft(spec * mask, n=n)
    rms = float(np.sqrt(np.mean(filtered * filtered)))
    if rms > 1e-8:
        filtered /= rms
    return filtered


def hertz_impact(n: int, pulse_ms: float, amp: float) -> np.ndarray:
    """Ultra-short raised-cosine Hertzian surface collision pulse."""
    out = np.zeros(n, dtype=np.float64)
    pulse_samples = max(4, min(n, int(SR * (pulse_ms / 1000.0))))
    t = np.arange(pulse_samples, dtype=np.float64) / pulse_samples
    out[:pulse_samples] = amp * 0.5 * (1.0 - np.cos(2.0 * math.pi * t))
    return out


def modal_body(
    rng: np.random.Generator,
    n: int,
    modes: list[tuple[float, float, float]],
    detune: float = 1.0,
    lowpass_tilt: float = 1.0,
) -> np.ndarray:
    """Sum damped inharmonic solid-body modes with frequency-dependent rolloff."""
    t = np.arange(n, dtype=np.float64) / SR
    sig = np.zeros(n, dtype=np.float64)
    for freq, amp, decay in modes:
        f = freq * detune
        if f >= SR * 0.46:
            continue
        tilt_gain = amp * (1.0 if lowpass_tilt >= 0.99 else math.pow(lowpass_tilt, f / 3500.0))
        d = decay * (1.0 + (0.25 if lowpass_tilt < 0.9 else 0.0))
        phase = float(rng.uniform(0.0, math.pi * 0.45))
        sig += tilt_gain * np.sin(2.0 * math.pi * f * t + phase) * np.exp(-d * t)
    return sig


def early_reflections(sig: np.ndarray) -> np.ndarray:
    """Add tiny hand-cup reflections (~1.3 ms and ~2.9 ms) for natural space."""
    out = sig.copy()
    for delay_ms, gain in ((1.3, 0.14), (2.9, 0.08)):
        d = int(SR * (delay_ms / 1000.0))
        if 0 < d < len(out):
            out[d:] += sig[: len(out) - d] * gain
    return out


def add_shifted(dst: np.ndarray, src: np.ndarray, delay_ms: float, gain: float) -> None:
    d = int(SR * (delay_ms / 1000.0))
    if d < 0 or d >= len(dst):
        return
    copy_len = min(len(src), len(dst) - d)
    dst[d : d + copy_len] += src[:copy_len] * gain


def micro_fade(sig: np.ndarray, fade_ms: float = 2.0) -> np.ndarray:
    out = sig.copy()
    k = max(2, min(len(out) // 4, int(SR * (fade_ms / 1000.0))))
    ramp = 0.5 * (1.0 - np.cos(math.pi * np.arange(k, dtype=np.float64) / k))
    out[:k] *= ramp
    out[-k:] *= ramp[::-1]
    return out


def write_wav(path: str, samples: np.ndarray, peak_target: float = 0.85) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sig = samples.astype(np.float64) - float(np.mean(samples))
    sig = micro_fade(sig, fade_ms=2.0)
    sig = np.tanh(sig * 1.12)
    peak = float(np.max(np.abs(sig)))
    if peak > 1e-6:
        sig = (sig / peak) * peak_target
    pcm = np.clip(sig * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


MATERIAL_SPECS = {
    # Bright crisp amber resin ("sak-tik")
    "kehribar": {
        "pulse_ms": 0.58,
        "band": (2200.0, 9600.0),
        "noise_amp": 0.42,
        "noise_decay": 950.0,
        "knock_hz": 580.0,
        "knock_amp": 0.16,
        "modes": [
            (2350.0, 0.90, 260.0),
            (3850.0, 1.00, 320.0),
            (5950.0, 0.78, 410.0),
            (8400.0, 0.48, 520.0),
            (11200.0, 0.24, 650.0),
        ],
    },
    # Dry, warm dense tropical-nut wood ("tak-tik")
    "kuka": {
        "pulse_ms": 0.90,
        "band": (950.0, 4800.0),
        "noise_amp": 0.34,
        "noise_decay": 720.0,
        "knock_hz": 620.0,
        "knock_amp": 0.38,
        "modes": [
            (1150.0, 0.95, 220.0),
            (1950.0, 1.00, 290.0),
            (3100.0, 0.65, 380.0),
            (4650.0, 0.32, 490.0),
            (6400.0, 0.12, 620.0),
        ],
    },
    # Lightweight glossy black lignite ("tik")
    "oltu": {
        "pulse_ms": 0.68,
        "band": (1500.0, 7400.0),
        "noise_amp": 0.36,
        "noise_decay": 860.0,
        "knock_hz": 490.0,
        "knock_amp": 0.24,
        "modes": [
            (1750.0, 0.92, 300.0),
            (3150.0, 1.00, 380.0),
            (5100.0, 0.64, 510.0),
            (7600.0, 0.30, 680.0),
            (9800.0, 0.12, 740.0),
        ],
    },
    # Hard crystalline nephrite stone ("cin-tik")
    "yesim": {
        "pulse_ms": 0.38,
        "band": (3000.0, 13200.0),
        "noise_amp": 0.32,
        "noise_decay": 1150.0,
        "knock_hz": 810.0,
        "knock_amp": 0.14,
        "modes": [
            (3200.0, 0.85, 160.0),
            (5400.0, 1.00, 200.0),
            (8200.0, 0.72, 260.0),
            (11800.0, 0.42, 320.0),
            (14600.0, 0.20, 380.0),
        ],
    },
    # Heavy stone clack with pyrite mineral transient
    "lapis": {
        "pulse_ms": 0.46,
        "band": (2500.0, 11800.0),
        "noise_amp": 0.38,
        "noise_decay": 1020.0,
        "knock_hz": 920.0,
        "knock_amp": 0.28,
        "modes": [
            (2850.0, 0.92, 185.0),
            (4750.0, 1.00, 235.0),
            (7400.0, 0.68, 305.0),
            (10600.0, 0.36, 385.0),
            (13400.0, 0.18, 450.0),
        ],
    },
}


def synth_bead_take(spec: dict, seed: int, dur_s: float) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(SR * dur_s)
    t = np.arange(n, dtype=np.float64) / SR

    detune = float(rng.uniform(0.955, 1.045))
    pulse_ms = spec["pulse_ms"] * float(rng.uniform(0.92, 1.08))

    # Primary strike: Hertz impulse + bandpass burst + inharmonic body + palm knock
    sig = hertz_impact(n, pulse_ms, amp=0.55)
    burst = bandpass_noise(rng, n, spec["band"][0], spec["band"][1])
    sig += burst * spec["noise_amp"] * np.exp(-spec["noise_decay"] * t)
    sig += modal_body(rng, n, spec["modes"], detune=detune, lowpass_tilt=1.0)
    sig += (
        spec["knock_amp"]
        * np.sin(2.0 * math.pi * spec["knock_hz"] * float(rng.uniform(0.94, 1.06)) * t)
        * np.exp(-190.0 * t)
    )

    # Secondary micro-bounce when bead settles against the lower stack (11-24 ms)
    bounce_n = int(SR * 0.045)
    bounce = hertz_impact(bounce_n, pulse_ms * 1.25, amp=0.35)
    bounce += modal_body(
        rng,
        bounce_n,
        spec["modes"],
        detune=detune * float(rng.uniform(0.96, 1.03)),
        lowpass_tilt=0.65,
    )
    add_shifted(
        sig,
        bounce,
        delay_ms=float(rng.uniform(11.0, 24.0)),
        gain=float(rng.uniform(0.18, 0.32)),
    )

    # Tertiary neighboring-bead sympathy clink (24-40 ms)
    clink_n = int(SR * 0.032)
    clink = modal_body(
        rng,
        clink_n,
        spec["modes"][1:],
        detune=detune * 1.08,
        lowpass_tilt=0.92,
    )
    add_shifted(
        sig,
        clink,
        delay_ms=float(rng.uniform(24.0, 40.0)),
        gain=float(rng.uniform(0.05, 0.11)),
    )

    return early_reflections(sig)


def synth_slide(seed: int, mod_hz: float) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(SR * 0.10)
    t = np.arange(n, dtype=np.float64) / SR
    hann = 0.5 * (1.0 - np.cos(2.0 * math.pi * np.arange(n, dtype=np.float64) / max(1, n - 1)))
    whisper = bandpass_noise(rng, n, 1800.0, 5600.0)
    braid_ripple = 0.58 + 0.42 * np.sin(2.0 * math.pi * mod_hz * t + float(rng.uniform(0.0, math.pi)))
    return whisper * hann * braid_ripple


def synth_marker(spec: dict, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur_s = 0.15
    n = int(SR * dur_s)
    base = np.zeros(n, dtype=np.float64)
    bead_hit = synth_bead_take(spec, seed + 13, dur_s=0.115)
    add_shifted(base, bead_hit, 0.0, 0.90)

    # High-Q metallic durak collar ring
    collar_modes = [
        (4900.0, 0.36, 95.0),
        (7800.0, 0.42, 130.0),
        (11400.0, 0.24, 180.0),
    ]
    base += modal_body(rng, n, collar_modes, detune=1.0)

    # Tactile double-settle click at +19 ms
    settle = synth_bead_take(spec, seed + 29, dur_s=0.075)
    add_shifted(base, settle, 19.0, 0.42)
    return early_reflections(base)


def synth_imam(spec: dict, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur_s = 0.22
    n = int(SR * dur_s)
    t = np.arange(n, dtype=np.float64) / SR

    # Heavier elongated imame body (0.76x shifted modes) + metallic hatime collar
    sig = hertz_impact(n, spec["pulse_ms"] * 1.15, amp=0.60)
    sig += bandpass_noise(rng, n, spec["band"][0] * 0.8, spec["band"][1] * 0.9) * spec["noise_amp"] * np.exp(-620.0 * t)
    sig += modal_body(rng, n, spec["modes"], detune=0.76, lowpass_tilt=0.92)
    sig += spec["knock_amp"] * 1.35 * np.sin(2.0 * math.pi * (spec["knock_hz"] * 0.78) * t) * np.exp(-120.0 * t)

    hatime_modes = [
        (4200.0, 0.32, 75.0),
        (6900.0, 0.34, 105.0),
        (10400.0, 0.18, 150.0),
    ]
    sig += modal_body(rng, n, hatime_modes)

    # Subtle silk/silver tassel swish tail fading over 160 ms
    swish = bandpass_noise(rng, n, 3500.0, 9000.0)
    swish_env = (1.0 - np.exp(-160.0 * t)) * np.exp(-19.0 * t)
    sig += swish * swish_env * 0.11

    settle = modal_body(rng, int(SR * 0.06), spec["modes"], detune=0.80, lowpass_tilt=0.65)
    add_shifted(sig, settle, 22.0, 0.24)
    return early_reflections(sig)


def main() -> None:
    legacy_firuze = os.path.join(SOUNDS_DIR, "firuze")
    if os.path.isdir(legacy_firuze):
        shutil.rmtree(legacy_firuze)

    total = 0
    for theme_idx, (tid, spec) in enumerate(MATERIAL_SPECS.items()):
        base_seed = 4100 + theme_idx * 997
        out_dir = os.path.join(SOUNDS_DIR, tid)

        for i in range(1, 9):
            dur = 0.112 + (i % 3) * 0.004
            sig = synth_bead_take(spec, seed=base_seed + i * 31, dur_s=dur)
            write_wav(os.path.join(out_dir, f"bead_{i}.wav"), sig, peak_target=0.86)
            total += 1

        for idx, mod_hz in ((1, 58.0), (2, 71.0)):
            slide = synth_slide(seed=base_seed + 300 + idx * 19, mod_hz=mod_hz)
            write_wav(os.path.join(out_dir, f"slide_{idx}.wav"), slide, peak_target=0.22)
            total += 1

        marker = synth_marker(spec, seed=base_seed + 501)
        write_wav(os.path.join(out_dir, "marker.wav"), marker, peak_target=0.90)
        total += 1

        imam = synth_imam(spec, seed=base_seed + 709)
        write_wav(os.path.join(out_dir, "imam.wav"), imam, peak_target=0.92)
        total += 1

    print(f"Generated {total} physical-acoustic WAV files across {len(MATERIAL_SPECS)} themes.")


if __name__ == "__main__":
    main()
