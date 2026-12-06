"""
Frog Voice Studio (100% Classical Non-AI DSP Audio Preprocessor)
================================================================
Interactive local web studio to manually preprocess ONLY the Frog Boss
(`tribal_leader` -> `assets/audio/raw/drive/voices/suara_katak.m4a`).

- ZERO AI / neural networks — 100% deterministic classical DSP:
  * Classical STFT spectral noise reduction (Audacity-style 2-step)
  * Pitch & speed shifting (ffmpeg asetrate / atempo)
  * Parametric EQ + HPF/LPF biquad filters (scipy.signal)
  * Frog vocal-sac Amplitude Modulation ("croak" tremolo)
  * Analog-style Sub-Octave layer + tanh soft distortion
  * Classical Delay/Echo + Schroeder 4-comb/2-allpass Reverb
- Only writes `assets/audio/vocals/tribal_leader_{A,S,D,F}{,_hold}.wav`
  (never touches MC, Elder Trader, Farmer, or Blacksmith!).
- Automatically runs Godot headless import on Apply so changes go live immediately.

Usage:
    python tools/frog_voice_studio.py
    python tools/frog_voice_studio.py --port 8765
    python tools/frog_voice_studio.py --apply   # re-apply saved preset headlessly
"""
import argparse
import io
import json
import math
import os
import shutil
import subprocess
import tempfile
import threading
import wave
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

import numpy as np
from scipy.signal import butter, istft, lfilter, sosfilt, stft

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_FROG = os.path.join(ROOT, "assets", "audio", "raw", "drive", "voices", "suara_katak.m4a")
VOCALS_DIR = os.path.join(ROOT, "assets", "audio", "vocals")
PRESET_PATH = os.path.join(ROOT, "tools", "frog_voice_preset.json")
FFMPEG = r"C:\Users\kuahs\AppData\Local\Microsoft\WinGet\Links\ffmpeg.EXE"
GODOT_CANDIDATES = [
    r"C:\Users\kuahs\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe",
    r"C:\Users\kuahs\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64.exe",
    shutil.which("godot") or "",
]
SR = 44100

# Verified vowel order in suara_katak.m4a: A (0.65) - I (1.94) - U (3.20) - O (4.41)
# Mapped to game keys: A="A", S="U", D="I", F="O"
FROG_SLICES = {
    "A": (0.65, 0.90),
    "S": (3.20, 3.48),
    "D": (1.94, 2.20),
    "F": (4.41, 4.68),
}

DEFAULT_PARAMS = {
    "denoise_strength": 1.55,
    "denoise_floor": 0.12,
    "hpf_hz": 75.0,
    "lpf_hz": 10000.0,
    "pitch_semitones": 0.0,
    "speed": 1.0,
    "key_pitch_A": 0.0,
    "key_pitch_S": 0.0,
    "key_pitch_D": 0.0,
    "key_pitch_F": 0.0,
    "bass_db": 0.0,
    "mid_db": 0.0,
    "treble_db": 0.0,
    "croak_am_depth": 0.0,
    "croak_am_hz": 32.0,
    "sub_octave_mix": 0.0,
    "distortion_drive": 0.0,
    "echo_mix": 0.0,
    "echo_delay_ms": 95.0,
    "echo_feedback": 0.32,
    "reverb_mix": 0.0,
    "reverb_room": 0.48,
    "max_sec": 0.34,
    "target_rms": 0.21,
}

PRESETS = {
    "Clean Original (No FX)": dict(DEFAULT_PARAMS),
    "Deep Boss Frog": {
        **DEFAULT_PARAMS,
        "pitch_semitones": -4.0,
        "bass_db": 5.0,
        "mid_db": 3.0,
        "treble_db": -1.5,
        "lpf_hz": 6800.0,
        "croak_am_depth": 0.28,
        "croak_am_hz": 32.0,
        "distortion_drive": 0.12,
        "reverb_mix": 0.16,
        "reverb_room": 0.42,
        "max_sec": 0.36,
    },
    "Swamp Croak King": {
        **DEFAULT_PARAMS,
        "pitch_semitones": -5.5,
        "speed": 0.95,
        "bass_db": 5.5,
        "mid_db": 4.0,
        "treble_db": -2.0,
        "lpf_hz": 5800.0,
        "croak_am_depth": 0.55,
        "croak_am_hz": 28.0,
        "sub_octave_mix": 0.25,
        "distortion_drive": 0.24,
        "echo_mix": 0.20,
        "echo_delay_ms": 110.0,
        "echo_feedback": 0.30,
        "reverb_mix": 0.26,
        "reverb_room": 0.55,
        "max_sec": 0.42,
    },
    "Gritty Tribal Chieftain": {
        **DEFAULT_PARAMS,
        "pitch_semitones": -3.0,
        "bass_db": 4.0,
        "mid_db": 4.5,
        "treble_db": 1.0,
        "lpf_hz": 7500.0,
        "croak_am_depth": 0.20,
        "croak_am_hz": 38.0,
        "distortion_drive": 0.42,
        "echo_mix": 0.18,
        "echo_delay_ms": 75.0,
        "echo_feedback": 0.25,
        "reverb_mix": 0.14,
        "max_sec": 0.36,
    },
    "Giant Toad Sub-Bass": {
        **DEFAULT_PARAMS,
        "pitch_semitones": -7.0,
        "speed": 0.90,
        "bass_db": 7.0,
        "mid_db": 2.0,
        "treble_db": -4.0,
        "lpf_hz": 4400.0,
        "croak_am_depth": 0.35,
        "croak_am_hz": 24.0,
        "sub_octave_mix": 0.40,
        "distortion_drive": 0.18,
        "reverb_mix": 0.24,
        "reverb_room": 0.62,
        "max_sec": 0.44,
    },
}

_RAW_MONO_CACHE: np.ndarray | None = None
_DENOISED_CACHE: dict[tuple[float, float, float], np.ndarray] = {}
_CACHE_LOCK = threading.Lock()


def find_godot() -> str | None:
    for p in GODOT_CANDIDATES:
        if p and os.path.isfile(p):
            return p
    return None


def decode_raw_frog() -> np.ndarray:
    global _RAW_MONO_CACHE
    with _CACHE_LOCK:
        if _RAW_MONO_CACHE is not None:
            return _RAW_MONO_CACHE.copy()
        fd, tmp_wav = tempfile.mkstemp(suffix=".wav", prefix="frog_raw_")
        os.close(fd)
        try:
            subprocess.run(
                [FFMPEG, "-y", "-loglevel", "error", "-i", RAW_FROG, "-ar", str(SR), "-sample_fmt", "s16", tmp_wav],
                check=True,
            )
            with wave.open(tmp_wav, "rb") as wf:
                ch = wf.getnchannels()
                arr = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
            if ch > 1:
                arr = arr.reshape(-1, ch)
                ch_rms = [float(np.sqrt(np.mean(arr[:, i] ** 2))) for i in range(ch)]
                if min(ch_rms) < max(ch_rms) * 0.55:
                    mono = arr[:, int(np.argmax(ch_rms))].copy()
                else:
                    mono = np.mean(arr, axis=1).astype(np.float32)
            else:
                mono = arr.copy()
            _RAW_MONO_CACHE = mono
            return mono.copy()
        finally:
            if os.path.exists(tmp_wav):
                os.remove(tmp_wav)


def classical_stft_denoise(mono: np.ndarray, strength: float = 1.55, floor: float = 0.12) -> np.ndarray:
    if strength <= 0.001:
        return mono.copy()
    nperseg = 2048
    noverlap = 1536
    _, _, Z = stft(mono, fs=SR, nperseg=nperseg, noverlap=noverlap)
    mag = np.abs(Z)
    phase = np.angle(Z)
    frame_energy = np.mean(mag * mag, axis=0)
    k = max(3, int(len(frame_energy) * 0.20))
    quiet_idx = np.argsort(frame_energy)[:k]
    noise_prof = np.median(mag[:, quiet_idx], axis=1, keepdims=True)
    snr_ratio = (mag * mag) / (np.maximum(noise_prof * noise_prof, 1e-12) * strength + 1e-12)
    gain = np.clip(1.0 - 1.0 / (1.0 + snr_ratio), floor, 1.0)
    if gain.shape[1] >= 3:
        gain[:, 1:-1] = 0.25 * gain[:, :-2] + 0.50 * gain[:, 1:-1] + 0.25 * gain[:, 2:]
    if gain.shape[0] >= 3:
        gain[1:-1, :] = 0.20 * gain[:-2, :] + 0.60 * gain[1:-1, :] + 0.20 * gain[2:, :]
    _, y_out = istft((mag * gain) * np.exp(1j * phase), fs=SR, nperseg=nperseg, noverlap=noverlap)
    return y_out[: len(mono)].astype(np.float32)


def biquad_peaking(y: np.ndarray, freq: float, q: float, gain_db: float) -> np.ndarray:
    if abs(gain_db) < 0.05:
        return y
    A = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * math.pi * freq / SR
    alpha = math.sin(w0) / (2.0 * q)
    cw = math.cos(w0)
    b0 = 1.0 + alpha * A
    b1 = -2.0 * cw
    b2 = 1.0 - alpha * A
    a0 = 1.0 + alpha / A
    a1 = -2.0 * cw
    a2 = 1.0 - alpha / A
    b = np.array([b0 / a0, b1 / a0, b2 / a0], dtype=np.float64)
    a = np.array([1.0, a1 / a0, a2 / a0], dtype=np.float64)
    return lfilter(b, a, y.astype(np.float64)).astype(np.float32)


def biquad_lowshelf(y: np.ndarray, freq: float, gain_db: float) -> np.ndarray:
    if abs(gain_db) < 0.05:
        return y
    A = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * math.pi * freq / SR
    cw = math.cos(w0)
    sw = math.sin(w0)
    alpha = sw / 2.0 * math.sqrt((A + 1.0 / A) * (1.0 / 0.707 - 1.0) + 2.0)
    sqA2a = 2.0 * math.sqrt(A) * alpha
    b0 = A * ((A + 1) - (A - 1) * cw + sqA2a)
    b1 = 2 * A * ((A - 1) - (A + 1) * cw)
    b2 = A * ((A + 1) - (A - 1) * cw - sqA2a)
    a0 = (A + 1) + (A - 1) * cw + sqA2a
    a1 = -2 * ((A - 1) + (A + 1) * cw)
    a2 = (A + 1) + (A - 1) * cw - sqA2a
    return lfilter([b0 / a0, b1 / a0, b2 / a0], [1.0, a1 / a0, a2 / a0], y.astype(np.float64)).astype(np.float32)


def biquad_highshelf(y: np.ndarray, freq: float, gain_db: float) -> np.ndarray:
    if abs(gain_db) < 0.05:
        return y
    A = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * math.pi * freq / SR
    cw = math.cos(w0)
    sw = math.sin(w0)
    alpha = sw / 2.0 * math.sqrt((A + 1.0 / A) * (1.0 / 0.707 - 1.0) + 2.0)
    sqA2a = 2.0 * math.sqrt(A) * alpha
    b0 = A * ((A + 1) + (A - 1) * cw + sqA2a)
    b1 = -2 * A * ((A - 1) + (A + 1) * cw)
    b2 = A * ((A + 1) + (A - 1) * cw - sqA2a)
    a0 = (A + 1) - (A - 1) * cw + sqA2a
    a1 = 2 * ((A - 1) - (A + 1) * cw)
    a2 = (A + 1) - (A - 1) * cw - sqA2a
    return lfilter([b0 / a0, b1 / a0, b2 / a0], [1.0, a1 / a0, a2 / a0], y.astype(np.float64)).astype(np.float32)


def _build_atempo_chain(factor: float) -> str:
    """Decompose any tempo factor into valid ffmpeg atempo stages in [0.5, 2.0]."""
    stages = []
    rem = max(0.25, min(4.0, factor))
    while rem < 0.5:
        stages.append("atempo=0.5")
        rem /= 0.5
    while rem > 2.0:
        stages.append("atempo=2.0")
        rem /= 2.0
    stages.append(f"atempo={rem:.6f}")
    return ",".join(stages)


def pitch_and_speed_shift(mono: np.ndarray, semitones: float, speed: float) -> np.ndarray:
    """Classical non-AI pitch & speed processing via ffmpeg asetrate + aresample + atempo."""
    if abs(semitones) < 0.01 and abs(speed - 1.0) < 0.005:
        return mono.copy()
    pitch_ratio = 2.0 ** (semitones / 12.0)
    # asetrate changes pitch AND speed by pitch_ratio -> compensate tempo by (speed / pitch_ratio)
    comp_tempo = speed / pitch_ratio
    af_parts = []
    if abs(semitones) >= 0.01:
        af_parts.append(f"asetrate={SR * pitch_ratio:.2f}")
        af_parts.append(f"aresample={SR}")
    if abs(comp_tempo - 1.0) >= 0.005:
        af_parts.append(_build_atempo_chain(comp_tempo))
    af_chain = ",".join(af_parts)

    fd1, tmp_in = tempfile.mkstemp(suffix=".wav", prefix="frog_ps_in_")
    fd2, tmp_out = tempfile.mkstemp(suffix=".wav", prefix="frog_ps_out_")
    os.close(fd1)
    os.close(fd2)
    try:
        pcm_in = (np.clip(mono, -1.0, 1.0) * 32767.0).astype(np.int16)
        with wave.open(tmp_in, "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            wf.writeframes(pcm_in.tobytes())
        subprocess.run(
            [FFMPEG, "-y", "-loglevel", "error", "-i", tmp_in, "-af", af_chain, "-ac", "1", "-ar", str(SR), "-sample_fmt", "s16", tmp_out],
            check=True,
        )
        with wave.open(tmp_out, "rb") as wf:
            out = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        return out
    finally:
        for p in (tmp_in, tmp_out):
            if os.path.exists(p):
                os.remove(p)


def apply_sub_octave(mono: np.ndarray, mix: float) -> np.ndarray:
    """Classical half-rate sub-octave bass layer (pure resampling + lowpass, zero AI)."""
    if mix <= 0.005:
        return mono
    # Pitch down by -12 semitones while preserving length via stretch-and-crop + lowpass 320Hz
    n = len(mono)
    idx = np.linspace(0, max(0, n // 2 - 1), n, dtype=np.float32)
    i0 = np.floor(idx).astype(np.int32)
    i1 = np.minimum(i0 + 1, n - 1)
    frac = idx - i0
    sub = mono[i0] * (1.0 - frac) + mono[i1] * frac
    # Match amplitude envelope of original voice so sub tracks syllables tightly
    win = int(SR * 0.012)
    env_orig = np.convolve(np.abs(mono), np.ones(win, dtype=np.float32) / win, mode="same")
    env_sub = np.convolve(np.abs(sub), np.ones(win, dtype=np.float32) / win, mode="same") + 1e-4
    sub = sub * np.clip(env_orig / env_sub, 0.0, 2.5)
    sos_lp = butter(3, 340.0 / (SR * 0.5), btype="low", output="sos")
    sub = sosfilt(sos_lp, sub).astype(np.float32)
    return (mono * (1.0 - 0.25 * mix) + sub * (mix * 1.15)).astype(np.float32)


def apply_croak_am(mono: np.ndarray, depth: float, freq_hz: float) -> np.ndarray:
    """Classical sinusoidal amplitude modulation simulating frog vocal-sac croak pulse."""
    if depth <= 0.005:
        return mono
    t = np.arange(len(mono), dtype=np.float32) / float(SR)
    # Slightly sharpened croak wave (sin + mild 2nd harmonic) for organic ribbit texture
    lfo = 0.5 * (1.0 + np.sin(2.0 * np.pi * freq_hz * t))
    lfo = lfo ** 1.35
    mod = (1.0 - depth) + depth * (0.20 + 1.10 * lfo)
    return (mono * mod).astype(np.float32)


def apply_distortion(mono: np.ndarray, drive: float) -> np.ndarray:
    """Classical soft-clipping tanh overdrive with loudness compensation."""
    if drive <= 0.005:
        return mono
    gain = 1.0 + drive * 11.0
    sat = np.tanh(mono * gain) / np.tanh(gain)
    return (mono * (1.0 - drive * 0.65) + sat * (drive * 0.65 + 0.35)).astype(np.float32)


def apply_echo(mono: np.ndarray, mix: float, delay_ms: float, feedback: float) -> np.ndarray:
    """Classical feedback delay line."""
    if mix <= 0.005:
        return mono
    d = max(1, int(SR * delay_ms / 1000.0))
    fb = float(np.clip(feedback, 0.0, 0.72))
    # Pad tail slightly so echo rings out smoothly
    tail = min(int(SR * 0.28), int(d * 2.5))
    buf = np.zeros(len(mono) + tail, dtype=np.float32)
    buf[: len(mono)] = mono
    wet = np.zeros_like(buf)
    # Vectorized multi-tap delay (fast & exact for short vocal clips)
    tap = buf.copy()
    amp = 1.0
    offset = d
    while offset < len(buf) and amp > 0.02:
        wet[offset:] += tap[: len(buf) - offset] * amp
        offset += d
        amp *= fb
    return (buf + wet * mix).astype(np.float32)


def apply_schroeder_reverb(mono: np.ndarray, mix: float, room: float) -> np.ndarray:
    """Classical 1962 Schroeder algorithmic reverb (4 parallel comb filters + 2 series allpass)."""
    if mix <= 0.005:
        return mono
    room = float(np.clip(room, 0.15, 0.90))
    tail = int(SR * (0.14 + 0.22 * room))
    x = np.zeros(len(mono) + tail, dtype=np.float32)
    x[: len(mono)] = mono

    # 4 classic prime-length comb delays (in samples @ 44.1kHz)
    comb_delays = [int(d * (0.75 + 0.55 * room)) for d in (1117, 1327, 1481, 1613)]
    comb_sum = np.zeros_like(x)
    for d in comb_delays:
        g = 0.45 + 0.36 * room
        b = np.zeros(d + 1, dtype=np.float64)
        b[d] = 1.0
        a = np.zeros(d + 1, dtype=np.float64)
        a[0] = 1.0
        a[d] = -g
        comb_sum += lfilter(b, a, x.astype(np.float64)).astype(np.float32)
    wet = comb_sum * 0.25

    # 2 series allpass diffusers
    for d, g in ((225, 0.5), (556, 0.5)):
        b = np.zeros(d + 1, dtype=np.float64)
        b[0] = -g
        b[d] = 1.0
        a = np.zeros(d + 1, dtype=np.float64)
        a[0] = 1.0
        a[d] = -g
        wet = lfilter(b, a, wet.astype(np.float64)).astype(np.float32)

    # Gentle high-frequency damping on reverb tail for warm natural space
    sos_damp = butter(2, 4200.0 / (SR * 0.5), btype="low", output="sos")
    wet = sosfilt(sos_damp, wet).astype(np.float32)
    return (x * (1.0 - 0.30 * mix) + wet * mix).astype(np.float32)


def trim_and_normalize(mono: np.ndarray, max_sec: float = 0.34, target_rms: float = 0.21, max_peak: float = 0.84) -> np.ndarray:
    y = np.stack([mono, mono], axis=1).astype(np.float32)
    y -= np.mean(y, axis=0, keepdims=True)
    ab = np.max(np.abs(y), axis=1)
    peak = float(np.max(ab))
    if peak < 1e-5:
        return y
    win = int(SR * 0.006)
    env = np.convolve(ab, np.ones(win, dtype=np.float32) / win, mode="same")
    nz_start = np.where(env > peak * 0.09)[0]
    start = max(0, int(nz_start[0]) - int(SR * 0.004)) if len(nz_start) else 0
    nz_end = np.where(env > peak * 0.025)[0]
    end = min(len(y), int(nz_end[-1]) + int(SR * 0.022)) if len(nz_end) else len(y)
    if end - start > int(SR * max_sec):
        end = start + int(SR * max_sec)
    seg = y[start:end].copy()
    seg -= np.mean(seg, axis=0, keepdims=True)

    cur_rms = float(np.sqrt(np.mean(seg * seg)))
    if cur_rms > 1e-6:
        gain = min(target_rms / cur_rms, (max_peak * 1.15) / (float(np.max(np.abs(seg))) + 1e-6))
        seg *= gain
    knee = max_peak * 0.78
    head = max_peak - knee
    ab_s = np.abs(seg)
    seg = np.where(ab_s > knee, np.sign(seg) * (knee + head * np.tanh((ab_s - knee) / head)), seg)

    att = min(len(seg) // 5, max(2, int(SR * 0.003)))
    rel = min(len(seg) // 2, max(2, int(SR * 0.026)))
    seg[:att] *= np.linspace(0.0, 1.0, att, dtype=np.float32)[:, None]
    seg[-rel:] *= np.linspace(1.0, 0.0, rel, dtype=np.float32)[:, None]
    seg[0] = 0.0
    seg[-1] = 0.0
    return np.clip(seg, -max_peak, max_peak)


def make_sustain(y_base: np.ndarray, total_sec: float = 2.0) -> np.ndarray:
    mono = np.mean(y_base, axis=1).astype(np.float32)
    n = len(mono)
    i0 = int(n * 0.20)
    i1 = max(i0 + int(SR * 0.055), int(n * 0.75))
    core = mono[i0:i1].copy()
    zc = np.where((core[:-1] <= 0.0) & (core[1:] > 0.0))[0]
    if len(zc) >= 4:
        core = core[zc[0] : zc[-1]]
    grain_len = len(core)
    if grain_len < int(SR * 0.04):
        core = np.tile(core, 3)
        grain_len = len(core)
    xf = min(grain_len // 3, int(SR * 0.028))
    step = max(int(SR * 0.02), grain_len - xf)
    target_n = int(SR * total_sec)

    attack_part = mono[: min(n, i0 + grain_len)].copy()
    out = np.zeros(target_n + grain_len, dtype=np.float32)
    out[: len(attack_part)] = attack_part
    fade_in = np.linspace(0.0, 1.0, xf, dtype=np.float32)
    fade_out = np.linspace(1.0, 0.0, xf, dtype=np.float32)
    pos = max(i0, len(attack_part) - xf)
    if pos + xf <= len(out):
        out[pos : pos + xf] *= fade_out
    while pos < target_n:
        g = core.copy()
        g[:xf] *= fade_in
        g[-xf:] *= fade_out
        end_p = min(len(out), pos + len(g))
        out[pos:end_p] += g[: end_p - pos]
        pos += step
    out = out[:target_n]
    out -= np.mean(out)
    base_rms = float(np.sqrt(np.mean(mono * mono)))
    cur_rms = float(np.sqrt(np.mean(out * out)))
    if cur_rms > 1e-6:
        out *= base_rms / cur_rms
    out = np.clip(out, -0.84, 0.84)
    rel = int(SR * 0.045)
    out[-rel:] *= np.linspace(1.0, 0.0, rel, dtype=np.float32)
    out[0] = 0.0
    out[-1] = 0.0
    return np.stack([out, out], axis=1)


def sanitize_params(raw: dict) -> dict:
    p = dict(DEFAULT_PARAMS)
    for k, default_v in DEFAULT_PARAMS.items():
        if k in raw:
            try:
                p[k] = float(raw[k])
            except (TypeError, ValueError):
                p[k] = default_v
    return p


def process_frog_key(key: str, params: dict, raw_mode: bool = False) -> tuple[np.ndarray, np.ndarray]:
    """Process one frog vowel key (A/S/D/F) -> (short_stereo, hold_stereo)."""
    full = decode_raw_frog()
    p = dict(DEFAULT_PARAMS) if raw_mode else sanitize_params(params)

    # 1 & 2. Sub-rumble HPF + Classical STFT denoise on full file (cached by params for snappy preview!)
    hpf = float(np.clip(p["hpf_hz"], 30.0, 350.0))
    dn_str = 0.0 if raw_mode else float(p["denoise_strength"])
    dn_flr = float(p["denoise_floor"])
    cache_key = (round(hpf, 1), round(dn_str, 3), round(dn_flr, 3))
    with _CACHE_LOCK:
        cached = _DENOISED_CACHE.get(cache_key)
    if cached is not None:
        full = cached
    else:
        sos_hp = butter(2, hpf / (SR * 0.5), btype="high", output="sos")
        full = sosfilt(sos_hp, full).astype(np.float32)
        if dn_str > 0.01:
            full = classical_stft_denoise(full, strength=dn_str, floor=dn_flr)
        with _CACHE_LOCK:
            if len(_DENOISED_CACHE) > 12:
                _DENOISED_CACHE.clear()
            _DENOISED_CACHE[cache_key] = full

    # 3. Slice exact vowel segment (pad 35ms on sides before pitch/FX to avoid boundary artifacts)
    t0, t1 = FROG_SLICES[key]
    pad = int(SR * 0.035)
    s0 = max(0, int(round(t0 * SR)) - pad)
    s1 = min(len(full), int(round(t1 * SR)) + pad)
    seg = full[s0:s1].copy()

    if raw_mode:
        short_y = trim_and_normalize(seg, max_sec=0.34, target_rms=0.21)
        return short_y, make_sustain(short_y, total_sec=2.0)

    # 4. Pitch & Speed (non-AI classical resampling + tempo)
    total_semi = p["pitch_semitones"] + p.get(f"key_pitch_{key}", 0.0)
    seg = pitch_and_speed_shift(seg, semitones=total_semi, speed=p["speed"])

    # 5. Sub-octave bass layer (pre-EQ so EQ shapes combined voice)
    seg = apply_sub_octave(seg, p["sub_octave_mix"])

    # 6. Classical Parametric EQ & LPF
    seg = biquad_lowshelf(seg, 180.0, p["bass_db"])
    seg = biquad_peaking(seg, 880.0, 1.15, p["mid_db"])
    seg = biquad_highshelf(seg, 3600.0, p["treble_db"])
    lpf = float(np.clip(p["lpf_hz"], 1200.0, 18000.0))
    if lpf < 16000.0:
        sos_lp = butter(2, lpf / (SR * 0.5), btype="low", output="sos")
        seg = sosfilt(sos_lp, seg).astype(np.float32)

    # 7. Frog vocal-sac croak AM & soft-clip distortion
    seg = apply_croak_am(seg, p["croak_am_depth"], p["croak_am_hz"])
    seg = apply_distortion(seg, p["distortion_drive"])

    # Build clean core for sustain BEFORE echo/reverb tail so sustained holds don't echo-smear awkwardly
    dry_norm = trim_and_normalize(seg, max_sec=min(0.45, p["max_sec"]), target_rms=p["target_rms"])

    # 8. Echo & Reverb (applied to short note, plus subtle reverb/echo on hold)
    seg_fx = apply_echo(seg, p["echo_mix"], p["echo_delay_ms"], p["echo_feedback"])
    seg_fx = apply_schroeder_reverb(seg_fx, p["reverb_mix"], p["reverb_room"])

    eff_max_sec = p["max_sec"] + (0.14 if (p["echo_mix"] > 0.05 or p["reverb_mix"] > 0.05) else 0.0)
    short_y = trim_and_normalize(seg_fx, max_sec=eff_max_sec, target_rms=p["target_rms"])

    hold_dry = make_sustain(dry_norm, total_sec=2.0)
    if p["reverb_mix"] > 0.01 or p["echo_mix"] > 0.01:
        hm = np.mean(hold_dry, axis=1)
        hm = apply_echo(hm, p["echo_mix"] * 0.55, p["echo_delay_ms"], p["echo_feedback"] * 0.7)
        hm = apply_schroeder_reverb(hm, p["reverb_mix"] * 0.7, p["reverb_room"])
        hm = hm[: int(SR * 2.0)]
        rel = int(SR * 0.05)
        hm[-rel:] *= np.linspace(1.0, 0.0, rel, dtype=np.float32)
        hm = np.clip(hm, -0.84, 0.84)
        hold_y = np.stack([hm, hm], axis=1)
    else:
        hold_y = hold_dry

    return short_y, hold_y


def wav_bytes(y: np.ndarray) -> bytes:
    if y.ndim == 1:
        y = np.stack([y, y], axis=1)
    pcm = (np.clip(y, -1.0, 1.0) * 32767.0).astype(np.int16)
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(y.shape[1])
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    return buf.getvalue()


def write_wav_file(path: str, y: np.ndarray):
    data = wav_bytes(y)
    tmp = path + ".writing.wav"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)


def apply_to_game(params: dict) -> dict:
    """Export ONLY tribal_leader_{A,S,D,F}{,_hold}.wav, save preset JSON, and run Godot import."""
    p = sanitize_params(params)
    os.makedirs(VOCALS_DIR, exist_ok=True)
    written = []
    for k in ("A", "S", "D", "F"):
        short_y, hold_y = process_frog_key(k, p, raw_mode=False)
        p_short = os.path.join(VOCALS_DIR, f"tribal_leader_{k}.wav")
        p_hold = os.path.join(VOCALS_DIR, f"tribal_leader_{k}_hold.wav")
        write_wav_file(p_short, short_y)
        write_wav_file(p_hold, hold_y)
        written.append(f"tribal_leader_{k}.wav ({len(short_y)/SR:.2f}s)")
        written.append(f"tribal_leader_{k}_hold.wav ({len(hold_y)/SR:.2f}s)")

    with open(PRESET_PATH, "w", encoding="utf-8") as f:
        json.dump(p, f, indent=2)

    godot_exe = find_godot()
    godot_status = "Godot executable not found (please re-open Godot editor to re-import)"
    if godot_exe:
        env = dict(os.environ)
        env["GODOT_MCP_DISABLE_SERVER"] = "1"
        res = subprocess.run(
            [godot_exe, "--headless", "--path", ROOT, "--import", "--quit"],
            env=env,
            capture_output=True,
            text=True,
            timeout=90,
        )
        godot_status = f"Godot headless import exit={res.returncode}"
    return {"ok": True, "written": written, "preset_path": PRESET_PATH, "godot": godot_status}


def load_saved_params() -> dict:
    if os.path.isfile(PRESET_PATH):
        try:
            with open(PRESET_PATH, "r", encoding="utf-8") as f:
                return sanitize_params(json.load(f))
        except Exception:
            pass
    return dict(DEFAULT_PARAMS)


HTML_PAGE = r"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1"/>
<title>Frog Voice Studio — Manual Non-AI DSP (Tribal Leader)</title>
<style>
  :root {
    --bg: #121714; --card: #1a231e; --card2: #222e27; --border: #314539;
    --accent: #5fe08a; --accent2: #f4c95d; --danger: #f06e6e; --text: #ebf5ee; --muted: #93ab9c;
  }
  * { box-sizing: border-box; font-family: 'Segoe UI', system-ui, sans-serif; }
  body { margin: 0; background: var(--bg); color: var(--text); padding: 20px; }
  .wrap { max-width: 1120px; margin: 0 auto; }
  header { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 12px; margin-bottom: 18px; padding-bottom: 14px; border-bottom: 1px solid var(--border); }
  h1 { margin: 0; font-size: 1.45rem; color: var(--accent); letter-spacing: 0.3px; }
  .badge { display: inline-block; background: #1e3a28; color: var(--accent); border: 1px solid #356c49; padding: 3px 9px; border-radius: 999px; font-size: 0.78rem; font-weight: 600; margin-left: 8px; }
  .sub { color: var(--muted); font-size: 0.88rem; margin-top: 4px; }
  .topbar { display: flex; flex-wrap: wrap; gap: 10px; align-items: center; margin-bottom: 16px; background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 12px 14px; }
  .btn { border: 1px solid var(--border); background: var(--card2); color: var(--text); padding: 8px 14px; border-radius: 8px; cursor: pointer; font-weight: 600; font-size: 0.88rem; transition: 0.12s; }
  .btn:hover { border-color: var(--accent); background: #293930; }
  .btn.primary { background: #267a45; border-color: var(--accent); color: #fff; }
  .btn.primary:hover { background: #2f9454; }
  .btn.gold { background: #5a4618; border-color: var(--accent2); color: #ffe7a8; }
  .btn.gold:hover { background: #735a20; }
  .btn.active { background: #2e6d44; border-color: var(--accent); }
  select { background: var(--card2); color: var(--text); border: 1px solid var(--border); padding: 8px 10px; border-radius: 8px; font-size: 0.88rem; }

  .pads { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; margin-bottom: 16px; }
  .pad { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 12px; text-align: center; }
  .pad-title { font-size: 1.05rem; font-weight: 700; color: var(--accent2); margin-bottom: 8px; }
  .pad-btns { display: flex; gap: 6px; justify-content: center; }
  .pad-btns .btn { flex: 1; padding: 8px 6px; font-size: 0.82rem; }
  .pad.playing { border-color: var(--accent); box-shadow: 0 0 14px rgba(95,224,138,0.28); }

  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(320px, 1fr)); gap: 14px; }
  .panel { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 14px 16px; }
  .panel h2 { margin: 0 0 12px 0; font-size: 0.96rem; color: var(--accent); text-transform: uppercase; letter-spacing: 0.6px; border-bottom: 1px solid #26362c; padding-bottom: 6px; }
  .ctrl { margin-bottom: 11px; }
  .ctrl-head { display: flex; justify-content: space-between; font-size: 0.85rem; margin-bottom: 4px; }
  .ctrl-head span.val { color: var(--accent2); font-variant-numeric: tabular-nums; font-weight: 600; }
  input[type=range] { width: 100%; accent-color: var(--accent); cursor: pointer; }
  .hint { font-size: 0.76rem; color: var(--muted); margin-top: 2px; }

  #status { margin-top: 14px; padding: 11px 14px; border-radius: 10px; background: var(--card); border: 1px solid var(--border); font-size: 0.87rem; color: var(--muted); white-space: pre-wrap; }
  #status.ok { border-color: var(--accent); color: #bff5cf; }
  #status.err { border-color: var(--danger); color: #ffbcbc; }
  .kbd { background: #2a3930; border: 1px solid #41584a; border-radius: 4px; padding: 1px 5px; font-size: 0.78rem; color: var(--text); }
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div>
      <h1>🐸 Frog Voice Studio <span class="badge">100% NON-AI CLASSICAL DSP</span></h1>
      <div class="sub">Khusus preprocess suara Bos Katak (<code>tribal_leader</code> dari <code>suara_katak.m4a</code>) — karakter lain tidak tersentuh.</div>
    </div>
    <div style="display:flex;gap:8px;align-items:center;">
      <button class="btn" id="btnAb" onclick="toggleAB()">Mode: <strong id="abLabel">HASIL FX</strong></button>
      <button class="btn primary" id="btnApply" onclick="applyToGame()">💾 Apply &amp; Import ke Game</button>
    </div>
  </header>

  <div class="topbar">
    <label for="presetSel" style="font-size:0.86rem;color:var(--muted);">Preset cepat:</label>
    <select id="presetSel" onchange="loadPreset(this.value)"></select>
    <button class="btn gold" onclick="playSequence()">▶ Tes Pola A → S → D → F</button>
    <button class="btn" onclick="resetDefaults()">↺ Reset Polos</button>
    <span style="margin-left:auto;font-size:0.8rem;color:var(--muted);">Shortcut keyboard: <span class="kbd">A</span> <span class="kbd">S</span> <span class="kbd">D</span> <span class="kbd">F</span> (tahan <span class="kbd">Shift</span> untuk Hold)</span>
  </div>

  <div class="pads">
    <div class="pad" id="pad-A"><div class="pad-title">Key A — "A"</div><div class="pad-btns"><button class="btn" onclick="playKey('A',false)">▶ Short</button><button class="btn" onclick="playKey('A',true)">〰 Hold</button></div></div>
    <div class="pad" id="pad-S"><div class="pad-title">Key S — "U"</div><div class="pad-btns"><button class="btn" onclick="playKey('S',false)">▶ Short</button><button class="btn" onclick="playKey('S',true)">〰 Hold</button></div></div>
    <div class="pad" id="pad-D"><div class="pad-title">Key D — "I"</div><div class="pad-btns"><button class="btn" onclick="playKey('D',false)">▶ Short</button><button class="btn" onclick="playKey('D',true)">〰 Hold</button></div></div>
    <div class="pad" id="pad-F"><div class="pad-title">Key F — "O"</div><div class="pad-btns"><button class="btn" onclick="playKey('F',false)">▶ Short</button><button class="btn" onclick="playKey('F',true)">〰 Hold</button></div></div>
  </div>

  <div class="grid">
    <div class="panel">
      <h2>1. Pitch &amp; Speed</h2>
      <div class="ctrl"><div class="ctrl-head"><span>Pitch Shift (Semitones)</span><span class="val" id="v-pitch_semitones">0.0 st</span></div><input type="range" id="pitch_semitones" min="-12" max="12" step="0.25" value="0"/><div class="hint">Negatif = lebih berat/besar (bos katak), positif = lebih tinggi.</div></div>
      <div class="ctrl"><div class="ctrl-head"><span>Speed / Tempo</span><span class="val" id="v-speed">1.00x</span></div><input type="range" id="speed" min="0.6" max="1.5" step="0.05" value="1.0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Durasi Maks Short Note</span><span class="val" id="v-max_sec">0.34 s</span></div><input type="range" id="max_sec" min="0.18" max="0.55" step="0.02" value="0.34"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Output Volume (RMS)</span><span class="val" id="v-target_rms">0.21</span></div><input type="range" id="target_rms" min="0.14" max="0.28" step="0.01" value="0.21"/></div>
    </div>

    <div class="panel">
      <h2>2. Karakter Katak (Croak, Sub &amp; Grit)</h2>
      <div class="ctrl"><div class="ctrl-head"><span>Frog Croak AM Depth</span><span class="val" id="v-croak_am_depth">0%</span></div><input type="range" id="croak_am_depth" min="0" max="1" step="0.02" value="0"/><div class="hint">Getaran kantung suara katak (amplitude modulation klasik).</div></div>
      <div class="ctrl"><div class="ctrl-head"><span>Croak Pulse Rate (Hz)</span><span class="val" id="v-croak_am_hz">32 Hz</span></div><input type="range" id="croak_am_hz" min="16" max="65" step="1" value="32"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Sub-Octave Bass Layer</span><span class="val" id="v-sub_octave_mix">0%</span></div><input type="range" id="sub_octave_mix" min="0" max="0.8" step="0.02" value="0"/><div class="hint">Lapisan suara 1 oktaf di bawah untuk kesan katak raksasa.</div></div>
      <div class="ctrl"><div class="ctrl-head"><span>Distortion / Raspy Drive</span><span class="val" id="v-distortion_drive">0%</span></div><input type="range" id="distortion_drive" min="0" max="1" step="0.02" value="0"/></div>
    </div>

    <div class="panel">
      <h2>3. EQ &amp; Denoise (Klasik STFT)</h2>
      <div class="ctrl"><div class="ctrl-head"><span>Bass (180 Hz Shelf)</span><span class="val" id="v-bass_db">0.0 dB</span></div><input type="range" id="bass_db" min="-12" max="12" step="0.5" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Frog Throat Mid (880 Hz)</span><span class="val" id="v-mid_db">0.0 dB</span></div><input type="range" id="mid_db" min="-12" max="12" step="0.5" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Treble (3.6 kHz Shelf)</span><span class="val" id="v-treble_db">0.0 dB</span></div><input type="range" id="treble_db" min="-12" max="12" step="0.5" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Low-Pass Filter</span><span class="val" id="v-lpf_hz">10000 Hz</span></div><input type="range" id="lpf_hz" min="1800" max="12000" step="200" value="10000"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Denoise Strength (STFT)</span><span class="val" id="v-denoise_strength">1.55</span></div><input type="range" id="denoise_strength" min="0" max="3" step="0.05" value="1.55"/></div>
    </div>

    <div class="panel">
      <h2>4. Echo &amp; Reverb (Rawa / Gua)</h2>
      <div class="ctrl"><div class="ctrl-head"><span>Echo Mix</span><span class="val" id="v-echo_mix">0%</span></div><input type="range" id="echo_mix" min="0" max="0.65" step="0.02" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Echo Delay</span><span class="val" id="v-echo_delay_ms">95 ms</span></div><input type="range" id="echo_delay_ms" min="40" max="240" step="5" value="95"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Echo Feedback</span><span class="val" id="v-echo_feedback">32%</span></div><input type="range" id="echo_feedback" min="0.1" max="0.65" step="0.02" value="0.32"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Reverb Mix (Schroeder)</span><span class="val" id="v-reverb_mix">0%</span></div><input type="range" id="reverb_mix" min="0" max="0.65" step="0.02" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Reverb Room Size</span><span class="val" id="v-reverb_room">0.48</span></div><input type="range" id="reverb_room" min="0.2" max="0.88" step="0.02" value="0.48"/></div>
    </div>

    <div class="panel">
      <h2>5. Micro-Pitch Per Tombol (Opsional)</h2>
      <div class="ctrl"><div class="ctrl-head"><span>Key A ("A") Offset</span><span class="val" id="v-key_pitch_A">0.0 st</span></div><input type="range" id="key_pitch_A" min="-6" max="6" step="0.25" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Key S ("U") Offset</span><span class="val" id="v-key_pitch_S">0.0 st</span></div><input type="range" id="key_pitch_S" min="-6" max="6" step="0.25" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Key D ("I") Offset</span><span class="val" id="v-key_pitch_D">0.0 st</span></div><input type="range" id="key_pitch_D" min="-6" max="6" step="0.25" value="0"/></div>
      <div class="ctrl"><div class="ctrl-head"><span>Key F ("O") Offset</span><span class="val" id="v-key_pitch_F">0.0 st</span></div><input type="range" id="key_pitch_F" min="-6" max="6" step="0.25" value="0"/></div>
    </div>
  </div>

  <div id="status">Siap! Geser slider atau pilih preset, lalu tekan tombol A / S / D / F untuk langsung dengar. Klik "Apply &amp; Import ke Game" kalau sudah cocok.</div>
</div>

<script>
const SLIDERS = [
  ["pitch_semitones", v => `${(+v).toFixed(2)} st`],
  ["speed", v => `${(+v).toFixed(2)}x`],
  ["max_sec", v => `${(+v).toFixed(2)} s`],
  ["target_rms", v => `${(+v).toFixed(2)}`],
  ["croak_am_depth", v => `${Math.round(v*100)}%`],
  ["croak_am_hz", v => `${Math.round(v)} Hz`],
  ["sub_octave_mix", v => `${Math.round(v*100)}%`],
  ["distortion_drive", v => `${Math.round(v*100)}%`],
  ["bass_db", v => `${(+v >= 0 ? "+" : "")}${(+v).toFixed(1)} dB`],
  ["mid_db", v => `${(+v >= 0 ? "+" : "")}${(+v).toFixed(1)} dB`],
  ["treble_db", v => `${(+v >= 0 ? "+" : "")}${(+v).toFixed(1)} dB`],
  ["lpf_hz", v => `${Math.round(v)} Hz`],
  ["denoise_strength", v => `${(+v).toFixed(2)}`],
  ["echo_mix", v => `${Math.round(v*100)}%`],
  ["echo_delay_ms", v => `${Math.round(v)} ms`],
  ["echo_feedback", v => `${Math.round(v*100)}%`],
  ["reverb_mix", v => `${Math.round(v*100)}%`],
  ["reverb_room", v => `${(+v).toFixed(2)}`],
  ["key_pitch_A", v => `${(+v).toFixed(2)} st`],
  ["key_pitch_S", v => `${(+v).toFixed(2)} st`],
  ["key_pitch_D", v => `${(+v).toFixed(2)} st`],
  ["key_pitch_F", v => `${(+v).toFixed(2)} st`],
];

let PRESETS = {};
let DEFAULTS = {};
let rawMode = false;
let audioCtx = null;

function setStatus(msg, cls="") {
  const el = document.getElementById("status");
  el.textContent = msg;
  el.className = cls;
}

function getParams() {
  const p = {...DEFAULTS};
  for (const [id] of SLIDERS) {
    p[id] = parseFloat(document.getElementById(id).value);
  }
  return p;
}

function setParams(p) {
  for (const [id, fmt] of SLIDERS) {
    const el = document.getElementById(id);
    if (p[id] !== undefined) el.value = p[id];
    document.getElementById("v-" + id).textContent = fmt(el.value);
  }
}

for (const [id, fmt] of SLIDERS) {
  document.getElementById(id).addEventListener("input", e => {
    document.getElementById("v-" + id).textContent = fmt(e.target.value);
  });
}

function toggleAB() {
  rawMode = !rawMode;
  document.getElementById("abLabel").textContent = rawMode ? "ASLI (RAW)" : "HASIL FX";
  document.getElementById("btnAb").classList.toggle("active", rawMode);
}

function loadPreset(name) {
  if (!name || !PRESETS[name]) return;
  rawMode = false;
  document.getElementById("abLabel").textContent = "HASIL FX";
  document.getElementById("btnAb").classList.remove("active");
  setParams(PRESETS[name]);
  setStatus(`Preset "${name}" dimuat. Tekan A / S / D / F untuk dengar.`);
}

function resetDefaults() {
  setParams(DEFAULTS);
  document.getElementById("presetSel").value = "Clean Original (No FX)";
  setStatus("Semua slider direset ke Clean Original.");
}

async function fetchWavBuffer(key, isHold) {
  if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
  if (audioCtx.state === "suspended") await audioCtx.resume();
  const resp = await fetch("/api/preview", {
    method: "POST",
    headers: {"Content-Type": "application/json"},
    body: JSON.stringify({key, hold: isHold, raw: rawMode, params: getParams()}),
  });
  if (!resp.ok) throw new Error(await resp.text());
  const ab = await resp.arrayBuffer();
  return await audioCtx.decodeAudioData(ab);
}

async function playKey(key, isHold=false) {
  const pad = document.getElementById("pad-" + key);
  pad.classList.add("playing");
  try {
    setStatus(`Memproses & memutar ${key} (${isHold ? "HOLD" : "SHORT"}, ${rawMode ? "RAW" : "FX"})...`);
    const buf = await fetchWavBuffer(key, isHold);
    const src = audioCtx.createBufferSource();
    src.buffer = buf;
    src.connect(audioCtx.destination);
    src.start();
    src.onended = () => pad.classList.remove("playing");
    setStatus(`Diputar: tribal_leader_${key}${isHold ? "_hold" : ""}.wav (${buf.duration.toFixed(2)}s)`);
  } catch (err) {
    pad.classList.remove("playing");
    setStatus("Error preview: " + err.message, "err");
  }
}

async function playSequence() {
  setStatus("Merender pola A → S → D → F...");
  try {
    const keys = ["A", "S", "D", "F"];
    const bufs = await Promise.all(keys.map(k => fetchWavBuffer(k, false)));
    const startT = audioCtx.currentTime + 0.05;
    keys.forEach((k, i) => {
      const src = audioCtx.createBufferSource();
      src.buffer = bufs[i];
      src.connect(audioCtx.destination);
      const t = startT + i * 0.40;
      src.start(t);
      setTimeout(() => document.getElementById("pad-" + k).classList.add("playing"), i * 400 + 40);
      setTimeout(() => document.getElementById("pad-" + k).classList.remove("playing"), i * 400 + 360);
    });
    setStatus("Memutar pola berurutan: A (A) → S (U) → D (I) → F (O)");
  } catch (err) {
    setStatus("Error sequence: " + err.message, "err");
  }
}

async function applyToGame() {
  const btn = document.getElementById("btnApply");
  btn.disabled = true;
  btn.textContent = "⏳ Menyimpan & Import Godot...";
  setStatus("Menulis 8 file WAV tribal_leader + menjalankan Godot headless import...");
  try {
    const resp = await fetch("/api/apply", {
      method: "POST",
      headers: {"Content-Type": "application/json"},
      body: JSON.stringify({params: getParams()}),
    });
    const data = await resp.json();
    if (!resp.ok || !data.ok) throw new Error(data.error || "Gagal apply");
    setStatus(
      `✅ BERHASIL diterapkan ke game!\nFile ditulis: ${data.written.join(", ")}\nPreset disimpan: ${data.preset_path}\n${data.godot}`,
      "ok"
    );
  } catch (err) {
    setStatus("❌ Gagal apply: " + err.message, "err");
  } finally {
    btn.disabled = false;
    btn.textContent = "💾 Apply & Import ke Game";
  }
}

window.addEventListener("keydown", e => {
  if (e.target.tagName === "INPUT" || e.target.tagName === "SELECT") return;
  const k = e.key.toUpperCase();
  if (["A", "S", "D", "F"].includes(k)) {
    e.preventDefault();
    playKey(k, e.shiftKey);
  }
});

(async function init() {
  const resp = await fetch("/api/init");
  const data = await resp.json();
  PRESETS = data.presets;
  DEFAULTS = data.defaults;
  const sel = document.getElementById("presetSel");
  for (const name of Object.keys(PRESETS)) {
    const opt = document.createElement("option");
    opt.value = name;
    opt.textContent = name;
    sel.appendChild(opt);
  }
  setParams(data.saved);
})();
</script>
</body>
</html>
"""


class StudioHandler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass

    def _send_json(self, code: int, obj: dict):
        data = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path in ("/", "/index.html"):
            body = HTML_PAGE.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        if parsed.path == "/api/init":
            self._send_json(200, {"defaults": DEFAULT_PARAMS, "presets": PRESETS, "saved": load_saved_params()})
            return
        self.send_error(404)

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length) if length > 0 else b"{}"
        try:
            payload = json.loads(body.decode("utf-8"))
        except Exception as e:
            self._send_json(400, {"ok": False, "error": str(e)})
            return

        if self.path == "/api/preview":
            key = str(payload.get("key", "A")).upper()
            if key not in FROG_SLICES:
                self._send_json(400, {"ok": False, "error": f"Invalid key {key}"})
                return
            is_hold = bool(payload.get("hold", False))
            raw_mode = bool(payload.get("raw", False))
            params = payload.get("params", {})
            try:
                short_y, hold_y = process_frog_key(key, params, raw_mode=raw_mode)
                data = wav_bytes(hold_y if is_hold else short_y)
                self.send_response(200)
                self.send_header("Content-Type", "audio/wav")
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
            except Exception as e:
                self._send_json(500, {"ok": False, "error": str(e)})
            return

        if self.path == "/api/apply":
            try:
                res = apply_to_game(payload.get("params", {}))
                self._send_json(200, res)
            except Exception as e:
                self._send_json(500, {"ok": False, "error": str(e)})
            return

        self.send_error(404)


def main():
    parser = argparse.ArgumentParser(description="Frog Voice Studio (Manual Non-AI DSP)")
    parser.add_argument("--port", type=int, default=18765)
    parser.add_argument("--apply", action="store_true", help="Headlessly apply saved tools/frog_voice_preset.json to game")
    args = parser.parse_args()

    # Pre-warm raw audio decode cache
    decode_raw_frog()

    if args.apply:
        res = apply_to_game(load_saved_params())
        print(json.dumps(res, indent=2))
        return

    server = None
    chosen_port = args.port
    for candidate in [args.port, 18765, 18766, 19876, 24567, 0]:
        try:
            server = ThreadingHTTPServer(("127.0.0.1", candidate), StudioHandler)
            chosen_port = server.server_address[1]
            break
        except OSError:
            continue
    if server is None:
        raise RuntimeError("Could not bind any localhost port")
    print(f"Frog Voice Studio running at http://127.0.0.1:{chosen_port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
