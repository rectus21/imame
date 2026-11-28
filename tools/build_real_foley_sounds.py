#!/usr/bin/env python3
"""Download & slice real Creative Commons 0 (CC0) foley recordings for İmame.

Each of the 5 acoustic families (oltu, kehribar, kuka, yesim, lapis) selects
a SINGLE consistent CC0 Freesound source, removes microphone/table low-frequency
thumps via multi-stage high-pass filtering, filters out multi-bead rattles and
spectral outliers via tight median-centroid clustering, and normalizes RMS so
every consecutive pull sounds like the exact same physical tasbeeh.
"""

import math
import os
import shutil
import subprocess
import time
import urllib.request
import wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS_DIR = os.path.join(ROOT, "assets", "sounds")
CACHE_DIR = os.path.join(ROOT, "tools", ".foley_cache")
SR = 44100
HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"}

FALLBACK_FFMPEG = (
    r"C:\Users\PC\AppData\Local\Microsoft\WinGet\Packages"
    r"\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe"
    r"\ffmpeg-8.1.1-full_build\bin\ffmpeg.EXE"
)

SOURCES = {
    "614852_10114660": {
        "title": "Wooden Bead Bracelet fiddling & Quiet fabric movement",
        "hq": "https://cdn.freesound.org/previews/614/614852_10114660-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/614/614852_10114660-lq.mp3",
        "page": "https://freesound.org/s/614852/",
    },
    "565027_12606404": {
        "title": "Wooden clicks.wav",
        "hq": "https://cdn.freesound.org/previews/565/565027_12606404-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/565/565027_12606404-lq.mp3",
        "page": "https://freesound.org/s/565027/",
    },
    "347928_6350689": {
        "title": "rosary.wav",
        "hq": "https://cdn.freesound.org/previews/347/347928_6350689-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/347/347928_6350689-lq.mp3",
        "page": "https://freesound.org/s/347928/",
    },
    "238889_4024435": {
        "title": "FX_MARBLES_IN_HAND_MOVING.wav",
        "hq": "https://cdn.freesound.org/previews/238/238889_4024435-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/238/238889_4024435-lq.mp3",
        "page": "https://freesound.org/s/238889/",
    },
    "399006_5923045": {
        "title": "glass beads 02.wav",
        "hq": "https://cdn.freesound.org/previews/399/399006_5923045-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/399/399006_5923045-lq.mp3",
        "page": "https://freesound.org/s/399006/",
    },
    "875428_16682330": {
        "title": "Marble Coaster Hard Clicks",
        "hq": "https://cdn.freesound.org/previews/875/875428_16682330-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/875/875428_16682330-lq.mp3",
        "page": "https://freesound.org/s/875428/",
    },
    "640595_4897512": {
        "title": "Rosary_movement.wav",
        "hq": "https://cdn.freesound.org/previews/640/640595_4897512-hq.mp3",
        "lq": "https://cdn.freesound.org/previews/640/640595_4897512-lq.mp3",
        "page": "https://freesound.org/s/640595/",
    },
}

KEHRIBAR_CREDITS = {
    "807390_13973196": {
        "title": "Beads - Manipulation",
        "hq": "https://cdn.freesound.org/previews/807/807390_13973196-hq.mp3",
        "page": "https://freesound.org/s/807390/",
    },
    "399002_5923045": {
        "title": "glass beads 01.wav",
        "hq": "https://cdn.freesound.org/previews/399/399002_5923045-hq.mp3",
        "page": "https://freesound.org/s/399002/",
    },
}

MATERIAL_CONFIG = {
    "oltu": {
        "candidates": ["347928_6350689"],
        "hp_hz": 420.0,
        "target_rms": 0.056,
    },
    "kuka": {
        "candidates": ["565027_12606404"],
        "hp_hz": 320.0,
        "target_rms": 0.058,
    },
    "lapis": {
        "candidates": ["875428_16682330"],
        "hp_hz": 380.0,
        "target_rms": 0.062,
    },
    "yesim": {
        "candidates": ["238889_4024435", "399006_5923045"],
        "hp_hz": 500.0,
        "target_rms": 0.044,
    },
}


def find_ffmpeg() -> str:
    found = shutil.which("ffmpeg")
    if found:
        return found
    if os.path.isfile(FALLBACK_FFMPEG):
        return FALLBACK_FFMPEG
    raise RuntimeError("ffmpeg binary not found")


def download_and_decode(ffmpeg_bin: str, key: str, meta: dict) -> np.ndarray:
    os.makedirs(CACHE_DIR, exist_ok=True)
    mp3_path = os.path.join(CACHE_DIR, f"{key}.mp3")
    tmp_path = mp3_path + ".tmp"
    wav_path = os.path.join(CACHE_DIR, f"{key}.wav")

    if not (os.path.isfile(mp3_path) and os.path.getsize(mp3_path) > 1024):
        last_err = None
        for attempt in range(3):
            for url in (meta["hq"], meta["lq"]):
                try:
                    req = urllib.request.Request(url, headers=HEADERS)
                    with urllib.request.urlopen(req, timeout=45) as resp, open(tmp_path, "wb") as f:
                        f.write(resp.read())
                    if os.path.getsize(tmp_path) > 1024:
                        os.replace(tmp_path, mp3_path)
                        break
                except Exception as exc:
                    last_err = exc
                    if os.path.isfile(tmp_path):
                        os.remove(tmp_path)
            if os.path.isfile(mp3_path) and os.path.getsize(mp3_path) > 1024:
                break
            if attempt < 2:
                time.sleep(2)
        if not (os.path.isfile(mp3_path) and os.path.getsize(mp3_path) > 1024):
            raise RuntimeError(f"Failed downloading {key}: {last_err}")

    subprocess.run(
        [
            ffmpeg_bin,
            "-y",
            "-loglevel",
            "error",
            "-i",
            mp3_path,
            "-ac",
            "1",
            "-ar",
            str(SR),
            "-af",
            "highpass=f=220,highpass=f=220",
            wav_path,
        ],
        check=True,
    )
    with wave.open(wav_path, "rb") as wf:
        frames = wf.readframes(wf.getnframes())
    return np.frombuffer(frames, dtype=np.int16).astype(np.float64) / 32768.0


def highpass_fft(samples: np.ndarray, cutoff_hz: float) -> np.ndarray:
    n = len(samples)
    spec = np.fft.rfft(samples)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    lo = cutoff_hz * 0.72
    hi = cutoff_hz * 1.28
    mask = np.clip((freqs - lo) / max(1.0, hi - lo), 0.0, 1.0)
    mask = 0.5 * (1.0 - np.cos(math.pi * mask))
    mask[freqs >= hi] = 1.0
    mask[freqs <= lo] = 0.0
    return np.fft.irfft(spec * mask, n=n)


def bandpass_fft(samples: np.ndarray, low_hz: float, high_hz: float) -> np.ndarray:
    n = len(samples)
    spec = np.fft.rfft(samples)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    lo0 = low_hz * 0.75
    lo1 = low_hz * 1.25
    hi0 = high_hz * 0.85
    hi1 = high_hz * 1.15
    lp = np.clip((freqs - lo0) / max(1.0, lo1 - lo0), 0.0, 1.0)
    lp = 0.5 * (1.0 - np.cos(math.pi * lp))
    hp = np.clip((hi1 - freqs) / max(1.0, hi1 - hi0), 0.0, 1.0)
    hp = 0.5 * (1.0 - np.cos(math.pi * hp))
    mask = lp * hp
    mask[freqs <= lo0] = 0.0
    mask[freqs >= hi1] = 0.0
    return np.fft.irfft(spec * mask, n=n)


def resample_speed(samples: np.ndarray, speed: float) -> np.ndarray:
    if abs(speed - 1.0) < 1e-4:
        return samples.copy()
    new_len = max(16, int(len(samples) / speed))
    xp = np.arange(len(samples), dtype=np.float64)
    x_new = np.linspace(0, len(samples) - 1, new_len)
    return np.interp(x_new, xp, samples)


def band_energy_ratio(samples: np.ndarray, below_hz: float) -> float:
    spec = np.abs(np.fft.rfft(samples)) ** 2
    freqs = np.fft.rfftfreq(len(samples), d=1.0 / SR)
    tot = float(np.sum(spec)) + 1e-12
    return float(np.sum(spec[freqs < below_hz]) / tot)


def spectral_centroid_hz(samples: np.ndarray) -> float:
    mag = np.abs(np.fft.rfft(samples))
    freqs = np.fft.rfftfreq(len(samples), d=1.0 / SR)
    denom = float(np.sum(mag))
    return float(np.sum(freqs * mag) / denom) if denom > 1e-8 else 0.0


def shape_hit_rms(
    slice_arr: np.ndarray,
    target_rms: float,
    fade_in_ms: float = 2.0,
    fade_out_ms: float = 28.0,
    peak_ceiling: float = 0.88,
) -> np.ndarray:
    sig = slice_arr.astype(np.float64) - float(np.mean(slice_arr))
    fi = max(4, min(len(sig) // 6, int(SR * (fade_in_ms / 1000.0))))
    fo = max(8, min(len(sig) // 2, int(SR * (fade_out_ms / 1000.0))))
    in_env = 0.5 * (1.0 - np.cos(math.pi * np.arange(fi, dtype=np.float64) / fi))
    out_env = 0.5 * (1.0 - np.cos(math.pi * np.arange(fo, dtype=np.float64) / fo))[::-1]
    sig[:fi] *= in_env
    sig[-fo:] *= out_env

    cur_rms = float(np.sqrt(np.mean(sig * sig)))
    if cur_rms > 1e-6:
        sig = sig * (target_rms / cur_rms)

    soft_lim = 0.86
    pk = float(np.max(np.abs(sig)))
    if pk > soft_lim:
        sig = soft_lim * np.tanh(sig / soft_lim)

    pk = float(np.max(np.abs(sig)))
    if pk > peak_ceiling:
        sig = (sig / pk) * peak_ceiling
    return sig


def extract_transients(
    samples: np.ndarray,
    hp_hz: float,
    target_rms: float,
    min_spacing_ms: float = 165.0,
    dur_ms: float = 110.0,
) -> list[tuple[float, float, np.ndarray]]:
    """Detect crisp isolated single-strikes, rejecting low thumps and multi-bead rattles."""
    filtered = highpass_fft(samples, cutoff_hz=hp_hz)

    hop = max(1, int(SR * 0.001))  # 1 ms hop
    win = max(2, int(SR * 0.002))  # 2 ms window
    sq = filtered * filtered
    cumsum = np.concatenate(([0.0], np.cumsum(sq)))
    n_frames = max(0, (len(filtered) - win) // hop)
    if n_frames < 40:
        return []

    starts = np.arange(n_frames) * hop
    rms_env = np.sqrt(np.maximum(0.0, cumsum[starts + win] - cumsum[starts]) / win)

    noise_floor = max(1e-4, float(np.median(rms_env)))
    global_peak = float(np.max(rms_env))
    thresh = max(noise_floor * 3.8, global_peak * 0.065)

    min_gap_frames = int(min_spacing_ms)
    slice_len = int(SR * (dur_ms / 1000.0))
    pre_pad = int(SR * 0.0025)  # 2.5 ms before onset
    split_42 = int(SR * 0.042)

    candidates: list[tuple[float, float, np.ndarray]] = []
    idx = 25
    while idx < n_frames - 125:
        val = rms_env[idx]
        if val >= thresh:
            local_end = min(n_frames, idx + min_gap_frames)
            rel_max = int(np.argmax(rms_env[idx:local_end]))
            pk_frame = idx + rel_max
            pk_sample = pk_frame * hop

            search_lo = max(int(SR * 0.025), pk_sample - int(SR * 0.018))
            seg = np.abs(filtered[search_lo : pk_sample + win])
            seg_pk = float(np.max(seg)) if len(seg) else 0.0
            cross = np.where(seg >= seg_pk * 0.12)[0]
            onset = search_lo + (int(cross[0]) if len(cross) else 0)

            start_s = max(0, onset - pre_pad)
            end_s = start_s + slice_len
            if end_s <= len(filtered):
                pre_lo = max(0, onset - int(SR * 0.022))
                pre_hi = max(pre_lo + 8, onset - int(SR * 0.004))
                pre_rms = float(np.sqrt(np.mean(filtered[pre_lo:pre_hi] ** 2)))
                raw_clip = filtered[start_s:end_s]

                head_rms = float(np.sqrt(np.mean(raw_clip[:split_42] ** 2))) + 1e-6
                tail_rms = float(np.sqrt(np.mean(raw_clip[split_42:] ** 2)))
                tail_ratio = tail_rms / head_rms

                shaped = shape_hit_rms(raw_clip, target_rms=target_rms)
                shaped = highpass_fft(shaped, cutoff_hz=hp_hz)
                shaped = shape_hit_rms(shaped, target_rms=target_rms)

                low_450 = band_energy_ratio(shaped, 450.0)
                if low_450 <= 0.025 and tail_ratio <= 0.32:
                    clip_peak = float(np.max(np.abs(raw_clip)))
                    cleanliness = clip_peak / (pre_rms * 2.5 + tail_rms * 1.5 + 1e-5)
                    centroid = spectral_centroid_hz(shaped)
                    candidates.append((cleanliness, centroid, shaped))

            idx = pk_frame + min_gap_frames
        else:
            idx += 1

    candidates.sort(key=lambda item: item[0], reverse=True)
    return candidates


def select_consistent_cluster(
    raw_candidates: list[tuple[float, float, np.ndarray]],
    hp_hz: float,
    target_rms: float,
    target_len: int = 8,
) -> list[np.ndarray]:
    """Keep strikes within +/-8% of median centroid, and derive consistent takes."""
    if not raw_candidates:
        return []

    centroids = [c[1] for c in raw_candidates]
    med_c = float(np.median(centroids))
    in_band = [c for c in raw_candidates if 0.92 * med_c <= c[1] <= 1.08 * med_c]
    if len(in_band) < 3:
        in_band = sorted(raw_candidates, key=lambda c: abs(c[1] - med_c))[:3]

    # Rank primarily by closeness to median centroid balanced with cleanliness
    in_band.sort(key=lambda c: (abs(c[1] - med_c) / max(1.0, med_c)) - 0.15 * math.log1p(c[0]))
    selected: list[np.ndarray] = [c[2] for c in in_band[:target_len]]

    if len(selected) < target_len:
        base_pool = list(selected)
        up_speeds = [1.012, 1.020, 1.008, 1.016]
        down_speeds = [0.988, 0.980, 0.992, 0.984]
        s_idx = 0
        expected_len = len(base_pool[0])
        while len(selected) < target_len:
            base = base_pool[s_idx % len(base_pool)]
            base_c = spectral_centroid_hz(base)
            if base_c <= med_c:
                spd = up_speeds[(s_idx // len(base_pool)) % len(up_speeds)]
            else:
                spd = down_speeds[(s_idx // len(base_pool)) % len(down_speeds)]
            shifted = resample_speed(base, spd)
            if len(shifted) < expected_len:
                shifted = np.pad(shifted, (0, expected_len - len(shifted)))
            else:
                shifted = shifted[:expected_len]
            shifted = highpass_fft(shifted, cutoff_hz=hp_hz)
            shifted = shape_hit_rms(shifted, target_rms=target_rms)
            selected.append(shifted)
            s_idx += 1

    return selected[:target_len]


def extract_slide_segment(samples: np.ndarray, dur_ms: float = 95.0) -> np.ndarray:
    """Extract a zero-thump silk cord whisper (3000-9500 Hz bandpass, soft envelope)."""
    win = int(SR * (dur_ms / 1000.0))
    hop = int(SR * 0.025)
    global_rms = max(1e-5, float(np.sqrt(np.mean(samples * samples))))

    best_score = -1.0
    best_seg = None
    for s in range(0, max(0, len(samples) - win), hop):
        seg = samples[s : s + win]
        rms = float(np.sqrt(np.mean(seg * seg)))
        pk = float(np.max(np.abs(seg)))
        if rms < global_rms * 0.10 or pk < 1e-4:
            continue
        crest = pk / (rms + 1e-6)
        if crest < 5.5:
            score = rms / (crest + 0.5)
            if score > best_score:
                best_score = score
                best_seg = seg

    if best_seg is None:
        mid = len(samples) // 2
        best_seg = samples[mid : mid + win]

    bp = bandpass_fft(best_seg.astype(np.float64), low_hz=3000.0, high_hz=9500.0)
    local_rms = max(1e-6, float(np.sqrt(np.mean(bp * bp))))
    cap = local_rms * 2.2
    smoothed = np.tanh(bp / cap) * cap

    hann = 0.5 * (
        1.0
        - np.cos(
            2.0
            * math.pi
            * np.arange(len(smoothed), dtype=np.float64)
            / max(1, len(smoothed) - 1)
        )
    )
    smoothed = smoothed * hann
    # Re-apply bandpass cleanly so windowing never injects sub-2kHz thump
    smoothed = bandpass_fft(smoothed, low_hz=3000.0, high_hz=9500.0) * hann
    pk = float(np.max(np.abs(smoothed)))
    if pk > 1e-6:
        smoothed = (smoothed / pk) * 0.11
    return smoothed


def extract_cascade_tail(samples: np.ndarray, dur_ms: float = 200.0) -> np.ndarray:
    """Find a clean high-passed bead cascade segment for imam.wav."""
    hp = highpass_fft(samples, cutoff_hz=650.0)
    win = int(SR * (dur_ms / 1000.0))
    hop = int(SR * 0.04)
    best_rms = -1.0
    best_seg = hp[:win]
    for s in range(0, max(0, len(hp) - win), hop):
        seg = hp[s : s + win]
        rms = float(np.sqrt(np.mean(seg * seg)))
        if rms > best_rms:
            best_rms = rms
            best_seg = seg
    return shape_hit_rms(best_seg, target_rms=0.055, fade_in_ms=16.0, fade_out_ms=60.0)


def write_wav(path: str, samples: np.ndarray) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pcm = np.clip(samples * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def main() -> None:
    ffmpeg_bin = find_ffmpeg()
    decoded: dict[str, np.ndarray] = {}
    for key, meta in SOURCES.items():
        decoded[key] = download_and_decode(ffmpeg_bin, key, meta)

    slide_1 = extract_slide_segment(decoded["640595_4897512"])
    slide_2 = extract_slide_segment(decoded["614852_10114660"])
    rosary_tail = extract_cascade_tail(decoded["640595_4897512"])

    for mat, cfg in MATERIAL_CONFIG.items():
        hp_hz = cfg["hp_hz"]
        target_rms = cfg["target_rms"]

        best_key = None
        best_hits: list[tuple[float, float, np.ndarray]] = []
        for idx, cand_key in enumerate(cfg["candidates"]):
            hits = extract_transients(
                decoded[cand_key],
                hp_hz=hp_hz,
                target_rms=target_rms,
            )
            if idx == 0 and len(hits) >= 4:
                best_key = cand_key
                best_hits = hits
                break
            if len(hits) > len(best_hits):
                best_key = cand_key
                best_hits = hits

        if len(best_hits) < 3 or best_key is None:
            raise RuntimeError(
                f"Material {mat} only yielded {len(best_hits)} clean single-strikes across {cfg['candidates']}"
            )

        selected = select_consistent_cluster(
            best_hits,
            hp_hz=hp_hz,
            target_rms=target_rms,
            target_len=8,
        )

        out_dir = os.path.join(SOUNDS_DIR, mat)
        os.makedirs(out_dir, exist_ok=True)
        for i, clip in enumerate(selected, start=1):
            write_wav(os.path.join(out_dir, f"bead_{i}.wav"), clip)

        write_wav(os.path.join(out_dir, "slide_1.wav"), slide_1)
        write_wav(os.path.join(out_dir, "slide_2.wav"), slide_2)

        # marker.wav (155 ms): crisp primary strike + brightened +20 ms double-click
        marker_len = int(SR * 0.155)
        marker = np.zeros(marker_len, dtype=np.float64)
        c1 = selected[0]
        c2 = resample_speed(selected[min(1, len(selected) - 1)], 1.07)
        n1 = min(marker_len, len(c1))
        marker[:n1] += c1[:n1] * 0.90
        d2 = int(SR * 0.020)
        n2 = min(marker_len - d2, len(c2))
        if n2 > 0:
            marker[d2 : d2 + n2] += c2[:n2] * 0.50
        marker = highpass_fft(marker, cutoff_hz=hp_hz)
        marker = shape_hit_rms(marker, target_rms=target_rms * 1.12, fade_in_ms=2.0, fade_out_ms=26.0)
        write_wav(os.path.join(out_dir, "marker.wav"), marker)

        # imam.wav (220 ms): warmer 0.88x primary + high-passed rosary tail, zero bass boom
        imam_len = int(SR * 0.220)
        imam = np.zeros(imam_len, dtype=np.float64)
        heavy = resample_speed(selected[0], 0.88)
        nh = min(imam_len, len(heavy))
        imam[:nh] += heavy[:nh] * 0.92
        d_tail = int(SR * 0.018)
        nt = min(imam_len - d_tail, len(rosary_tail))
        if nt > 0:
            imam[d_tail : d_tail + nt] += rosary_tail[:nt] * 0.22
        imam = highpass_fft(imam, cutoff_hz=max(300.0, hp_hz - 60.0))
        imam = shape_hit_rms(imam, target_rms=target_rms * 1.15, fade_in_ms=2.0, fade_out_ms=42.0)
        write_wav(os.path.join(out_dir, "imam.wav"), imam)

        # Strict quantitative verification per material
        centroids = [spectral_centroid_hz(clip) for clip in selected]
        rms_vals = [float(np.sqrt(np.mean(clip * clip))) for clip in selected]
        low450_vals = [band_energy_ratio(clip, 450.0) for clip in selected]
        cent_spread = max(centroids) / min(centroids)
        rms_spread = max(rms_vals) / min(rms_vals)
        max_low450 = max(low450_vals)

        marker_low450 = band_energy_ratio(marker, 450.0)
        imam_low450 = band_energy_ratio(imam, 450.0)
        s1_low2000 = band_energy_ratio(slide_1, 2000.0)
        s2_low2000 = band_energy_ratio(slide_2, 2000.0)

        assert cent_spread <= 1.22, f"{mat} cent_spread too high: {cent_spread:.2f}"
        assert rms_spread <= 1.25, f"{mat} rms_spread too high: {rms_spread:.2f}"
        assert max_low450 <= 0.025, f"{mat} low450 too high: {max_low450:.4f}"
        assert marker_low450 <= 0.03, f"{mat} marker low450 too high: {marker_low450:.4f}"
        assert imam_low450 <= 0.03, f"{mat} imam low450 too high: {imam_low450:.4f}"
        assert s1_low2000 <= 0.02 and float(np.max(np.abs(slide_1))) <= 0.14
        assert s2_low2000 <= 0.02 and float(np.max(np.abs(slide_2))) <= 0.14

        print(
            f"[{mat:8s}] src={best_key} clean={len(best_hits):2d} "
            f"cent={min(centroids):.0f}-{max(centroids):.0f}Hz ({cent_spread:.2f}x) "
            f"rms={min(rms_vals):.3f}-{max(rms_vals):.3f} ({rms_spread:.2f}x) "
            f"max<450={max_low450*100:.2f}% slide_pk={max(np.max(np.abs(slide_1)), np.max(np.abs(slide_2))):.2f}"
        )

    credits_path = os.path.join(SOUNDS_DIR, "CREDITS_CC0.txt")
    with open(credits_path, "w", encoding="utf-8") as cf:
        cf.write("İmame — Real Foley Audio Assets (Creative Commons 0 / CC0)\n")
        cf.write("All recordings below are public domain (CC0 1.0) on Freesound.org:\n\n")
        for key, meta in {**SOURCES, **KEHRIBAR_CREDITS}.items():
            cf.write(f"- {meta['title']} ({key}): {meta['page']} | {meta['hq']}\n")

    if os.path.isdir(CACHE_DIR):
        shutil.rmtree(CACHE_DIR)
    print("Successfully built 48 clean single-source CC0 foley WAVs (kehribar preserved) + CREDITS_CC0.txt.")


if __name__ == "__main__":
    main()
