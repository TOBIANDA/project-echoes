"""
Rebuild ALL 5 character vocal banks (player, elder_trader, farmer, blacksmith, tribal_leader)
from the original team recordings with CLASSICAL NON-AI NOISE REDUCTION ONLY:
- ZERO AI / neural network processing
- ZERO pitch shift, ZERO speed change, ZERO echo/reverb, ZERO EQ coloration
- Uses Audacity-style 2-step classical STFT noise-profile subtraction (pure deterministic Fourier math)
  plus 75Hz sub-rumble highpass to remove stationary room/fan noise while preserving 100% natural voice timbre
- Rebuilds all 20 short vocals + 20 sustained *_hold.wav cleanly
"""
import os
import subprocess
import tempfile
import wave
import numpy as np
from scipy.signal import stft, istft

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DRIVE = os.path.join(ROOT, "assets", "audio", "raw", "drive")
VOCALS_DIR = os.path.join(ROOT, "assets", "audio", "vocals")
FFMPEG = r"C:\Users\kuahs\AppData\Local\Microsoft\WinGet\Links\ffmpeg.EXE"
SR = 44100


def write_wav(path: str, y: np.ndarray, sr: int = SR):
    if y.ndim == 1:
        y = np.stack([y, y], axis=1)
    pcm = (np.clip(y, -1.0, 1.0) * 32767.0).astype(np.int16)
    tmp = path + ".writing.wav"
    with wave.open(tmp, "wb") as wf:
        wf.setnchannels(y.shape[1])
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    os.replace(tmp, path)


def read_wav_raw(path: str) -> tuple[np.ndarray, int]:
    with wave.open(path, "rb") as wf:
        ch = wf.getnchannels()
        arr = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    if ch > 1:
        return arr.reshape(-1, ch), ch
    return arr[:, None], 1


def measure_noise_and_voice_db(mono: np.ndarray) -> tuple[float, float]:
    step = int(SR * 0.05)
    n_f = max(1, len(mono) // step)
    frms = np.array([np.sqrt(np.mean(mono[i * step : (i + 1) * step] ** 2)) for i in range(n_f)])
    nf_db = 20.0 * np.log10(max(float(np.percentile(frms, 15)), 1e-6))
    pk_db = 20.0 * np.log10(max(float(np.percentile(frms, 95)), 1e-6))
    return nf_db, pk_db


def classical_stft_denoise(mono: np.ndarray, strength: float = 1.35, floor: float = 0.12) -> np.ndarray:
    """Audacity-style classical 2-step STFT spectral noise reduction (100% deterministic math, zero AI)."""
    nperseg = 2048
    noverlap = 1536
    _, _, Z = stft(mono, fs=SR, nperseg=nperseg, noverlap=noverlap)
    mag = np.abs(Z)
    phase = np.angle(Z)

    # Step 1: Sample noise profile from quietest 20% time frames (silent room-tone pauses)
    frame_energy = np.mean(mag * mag, axis=0)
    k = max(3, int(len(frame_energy) * 0.20))
    quiet_idx = np.argsort(frame_energy)[:k]
    noise_prof = np.median(mag[:, quiet_idx], axis=1, keepdims=True)

    # Step 2: Smooth Wiener-like spectral gain (avoids musical-noise artifacts, keeps natural voice timbre)
    snr_ratio = (mag * mag) / (np.maximum(noise_prof * noise_prof, 1e-12) * strength + 1e-12)
    gain = np.clip(1.0 - 1.0 / (1.0 + snr_ratio), floor, 1.0)
    # 3-frame temporal smoothing + 3-bin frequency smoothing on the gain mask
    if gain.shape[1] >= 3:
        gain[:, 1:-1] = 0.25 * gain[:, :-2] + 0.50 * gain[:, 1:-1] + 0.25 * gain[:, 2:]
    if gain.shape[0] >= 3:
        gain[1:-1, :] = 0.20 * gain[:-2, :] + 0.60 * gain[1:-1, :] + 0.20 * gain[2:, :]

    Z_clean = (mag * gain) * np.exp(1j * phase)
    _, y_out = istft(Z_clean, fs=SR, nperseg=nperseg, noverlap=noverlap)
    return y_out[: len(mono)].astype(np.float32)


def denoise_full_file(src_path: str, hpf_hz: int, strength: float, floor: float) -> np.ndarray:
    """Decode full file with gentle sub-rumble HPF only, pick dominant channel if one-sided stereo, then denoise."""
    tmp_raw = os.path.join(tempfile.gettempdir(), "vocal_denoise_in.wav")
    subprocess.run(
        [
            FFMPEG, "-y", "-loglevel", "error",
            "-i", src_path,
            "-af", f"highpass=f={hpf_hz}",
            "-ar", str(SR), "-sample_fmt", "s16",
            tmp_raw,
        ],
        check=True,
    )
    y_raw, ch = read_wav_raw(tmp_raw)
    if os.path.exists(tmp_raw):
        os.remove(tmp_raw)

    if ch > 1:
        ch_rms = [float(np.sqrt(np.mean(y_raw[:, i] ** 2))) for i in range(ch)]
        hi, lo = max(ch_rms), min(ch_rms)
        if lo < hi * 0.55:
            mono = y_raw[:, int(np.argmax(ch_rms))].copy()
        else:
            mono = np.mean(y_raw, axis=1).astype(np.float32)
    else:
        mono = y_raw[:, 0].copy()

    before_nf, before_pk = measure_noise_and_voice_db(mono)
    clean_mono = classical_stft_denoise(mono, strength=strength, floor=floor) if strength > 0.0 else mono
    after_nf, after_pk = measure_noise_and_voice_db(clean_mono)

    print(
        f"DENOISE {os.path.basename(src_path):20s} "
        f"noise: {before_nf:5.1f}dB -> {after_nf:5.1f}dB ({after_nf - before_nf:+.1f}dB) | "
        f"SNR: {before_pk - before_nf:4.1f}dB -> {after_pk - after_nf:4.1f}dB"
    )
    return clean_mono


def clean_trim_and_norm(y_mono: np.ndarray, max_sec: float = 0.34, target_rms: float = 0.21, max_peak: float = 0.84) -> np.ndarray:
    y = np.stack([y_mono, y_mono], axis=1).astype(np.float32)
    y = y - np.mean(y, axis=0, keepdims=True)
    mono = np.max(np.abs(y), axis=1)
    peak = float(np.max(mono))
    if peak < 1e-5:
        return y
    win = int(SR * 0.006)
    env = np.convolve(mono, np.ones(win) / win, mode="same")
    nz_start = np.where(env > peak * 0.10)[0]
    start = max(0, int(nz_start[0]) - int(SR * 0.004)) if len(nz_start) else 0
    nz_end = np.where(env > peak * 0.03)[0]
    end = min(len(y), int(nz_end[-1]) + int(SR * 0.018)) if len(nz_end) else len(y)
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
    ab = np.abs(seg)
    seg = np.where(ab > knee, np.sign(seg) * (knee + head * np.tanh((ab - knee) / head)), seg)

    att = min(len(seg) // 5, max(2, int(SR * 0.003)))
    rel = min(len(seg) // 2, max(2, int(SR * 0.024)))
    seg[:att] *= np.linspace(0.0, 1.0, att)[:, None]
    seg[-rel:] *= np.linspace(1.0, 0.0, rel)[:, None]
    seg[0] = 0.0
    seg[-1] = 0.0
    return np.clip(seg, -max_peak, max_peak)


def make_clean_sustain(y_base: np.ndarray, total_sec: float = 2.0) -> np.ndarray:
    """Create a 100% natural sustained version of y_base via overlap-add (zero pitch/vibrato alteration)."""
    mono = np.mean(y_base, axis=1).astype(np.float32)
    n = len(mono)
    i0 = int(n * 0.20)
    i1 = max(i0 + int(SR * 0.055), int(n * 0.78))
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


def main():
    os.makedirs(VOCALS_DIR, exist_ok=True)

    # Gentle per-recording classical STFT noise reduction (higher strength only on noisier room recordings)
    denoise_cfg = {
        os.path.join(RAW_DRIVE, "voices", "mc_sound.aac"): (75, 1.10, 0.14),
        os.path.join(RAW_DRIVE, "A_U_I_O_NENEK.aac"): (85, 1.85, 0.10),
        os.path.join(RAW_DRIVE, "voices", "suara_dave", "1.ogg"): (75, 0.80, 0.18),
        os.path.join(RAW_DRIVE, "voices", "suara_dave", "2.ogg"): (75, 0.80, 0.18),
        os.path.join(RAW_DRIVE, "voices", "suara_dave", "3.ogg"): (75, 0.80, 0.18),
        os.path.join(RAW_DRIVE, "voices", "suara_dave", "5.ogg"): (75, 0.80, 0.18),
        os.path.join(RAW_DRIVE, "voices", "BlackSmith.mp3"): (75, 1.65, 0.12),
        os.path.join(RAW_DRIVE, "voices", "suara_katak.m4a"): (75, 1.55, 0.12),
    }

    cleaned_cache: dict[str, np.ndarray] = {}
    for src_p, (hpf, strength, floor) in denoise_cfg.items():
        cleaned_cache[src_p] = denoise_full_file(src_p, hpf, strength, floor)

    sources = {
        "player": {
            "A": (os.path.join(RAW_DRIVE, "voices", "mc_sound.aac"), 0.96, 1.28),
            "S": (os.path.join(RAW_DRIVE, "voices", "mc_sound.aac"), 5.24, 5.68),
            "D": (os.path.join(RAW_DRIVE, "voices", "mc_sound.aac"), 3.10, 3.44),
            "F": (os.path.join(RAW_DRIVE, "voices", "mc_sound.aac"), 9.38, 9.80),
        },
        "elder_trader": {
            "A": (os.path.join(RAW_DRIVE, "A_U_I_O_NENEK.aac"), 2.20, 2.58),
            "S": (os.path.join(RAW_DRIVE, "A_U_I_O_NENEK.aac"), 4.52, 5.02),
            "D": (os.path.join(RAW_DRIVE, "A_U_I_O_NENEK.aac"), 7.46, 8.05),
            "F": (os.path.join(RAW_DRIVE, "A_U_I_O_NENEK.aac"), 11.34, 11.86),
        },
        "farmer": {
            "A": (os.path.join(RAW_DRIVE, "voices", "suara_dave", "1.ogg"), 0.35, 0.88),
            "S": (os.path.join(RAW_DRIVE, "voices", "suara_dave", "3.ogg"), 0.82, 1.40),
            "D": (os.path.join(RAW_DRIVE, "voices", "suara_dave", "2.ogg"), 0.86, 1.38),
            "F": (os.path.join(RAW_DRIVE, "voices", "suara_dave", "5.ogg"), 0.54, 1.12),
        },
        "blacksmith": {
            "A": (os.path.join(RAW_DRIVE, "voices", "BlackSmith.mp3"), 1.06, 1.38),
            "S": (os.path.join(RAW_DRIVE, "voices", "BlackSmith.mp3"), 2.74, 3.08),
            "D": (os.path.join(RAW_DRIVE, "voices", "BlackSmith.mp3"), 1.94, 2.27),
            "F": (os.path.join(RAW_DRIVE, "voices", "BlackSmith.mp3"), 4.32, 4.64),
        },
        "tribal_leader": {
            # suara_katak.m4a recorded in A - I - U - O order -> map A=A, S=U (3.20), D=I (1.94), F=O (4.41)!
            "A": (os.path.join(RAW_DRIVE, "voices", "suara_katak.m4a"), 0.65, 0.90),
            "S": (os.path.join(RAW_DRIVE, "voices", "suara_katak.m4a"), 3.20, 3.48),
            "D": (os.path.join(RAW_DRIVE, "voices", "suara_katak.m4a"), 1.94, 2.20),
            "F": (os.path.join(RAW_DRIVE, "voices", "suara_katak.m4a"), 4.41, 4.68),
        },
    }

    for char, kmap in sources.items():
        for k, (src_p, t0, t1) in kmap.items():
            full_mono = cleaned_cache[src_p]
            s0 = max(0, int(round(t0 * SR)))
            s1 = min(len(full_mono), int(round(t1 * SR)))
            seg_mono = full_mono[s0:s1]
            clean = clean_trim_and_norm(seg_mono, max_sec=0.34, target_rms=0.21, max_peak=0.84)
            out_p = os.path.join(VOCALS_DIR, f"{char}_{k}.wav")
            write_wav(out_p, clean)
            if char == "farmer":
                write_wav(os.path.join(VOCALS_DIR, f"npc_{k}.wav"), clean)
            hold = make_clean_sustain(clean, total_sec=2.0)
            hold_p = os.path.join(VOCALS_DIR, f"{char}_{k}_hold.wav")
            write_wav(hold_p, hold)
            rms = float(np.sqrt(np.mean(clean * clean)))
            pk = float(np.max(np.abs(clean)))
            print(f"CLEAN {char}_{k}.wav ({len(clean)/SR:.3f}s, rms={rms:.3f}, pk={pk:.3f}) + _hold.wav")


if __name__ == "__main__":
    main()
