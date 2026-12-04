"""
Project: Echoes — Open-Source Audio Processing Pipeline
Uses librosa + soundfile + scipy (from notasi/.venv_uvr) to tune raw human vowel
and CC0 acoustic percussion samples into zero-latency, pentatonic-tuned Godot WAVs.
"""
import os
import numpy as np
import librosa
import soundfile as sf
from scipy.signal import butter, sosfilt, iirpeak, lfilter

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(ROOT, "assets", "audio", "raw")
VOCALS_DIR = os.path.join(ROOT, "assets", "audio", "vocals")
LOOPS_DIR = os.path.join(ROOT, "assets", "audio", "loops")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")

for d in (VOCALS_DIR, LOOPS_DIR, SFX_DIR):
    os.makedirs(d, exist_ok=True)


def load_clean(filename: str, top_db: int = 28) -> np.ndarray:
    path = os.path.join(RAW_DIR, filename)
    y, _ = librosa.load(path, sr=SR, mono=True)
    y, _ = librosa.effects.trim(y, top_db=top_db)
    # Remove DC offset + gentle 75Hz highpass
    y = y - np.mean(y)
    sos = butter(2, 75.0 / (SR * 0.5), btype="highpass", output="sos")
    y = sosfilt(sos, y).astype(np.float32)
    return y


def normalize_peak(y: np.ndarray, peak_db: float = -1.5) -> np.ndarray:
    mx = float(np.max(np.abs(y))) if len(y) > 0 else 0.0
    if mx < 1e-6:
        return y
    target = 10.0 ** (peak_db / 20.0)
    return (y * (target / mx)).astype(np.float32)


def shape_envelope(y: np.ndarray, duration_s: float, attack_s: float = 0.010, release_s: float = 0.065) -> np.ndarray:
    target_len = int(round(duration_s * SR))
    if len(y) < target_len:
        # Gently loop middle steady-state if raw vowel is slightly shorter
        pad = np.zeros(target_len, dtype=np.float32)
        pad[:len(y)] = y
        y = pad
    else:
        y = y[:target_len].copy()

    att = min(int(round(attack_s * SR)), len(y) // 3)
    rel = min(int(round(release_s * SR)), len(y) // 2)
    if att > 1:
        y[:att] *= np.linspace(0.0, 1.0, att, dtype=np.float32)
    if rel > 1:
        y[-rel:] *= np.linspace(1.0, 0.0, rel, dtype=np.float32)
    return y


def estimate_f0(y: np.ndarray, fmin: float = 75.0, fmax: float = 520.0) -> float:
    f0 = librosa.yin(y, fmin=fmin, fmax=fmax, sr=SR)
    valid = f0[np.isfinite(f0) & (f0 > fmin) & (f0 < fmax)]
    if len(valid) == 0:
        return 180.0
    return float(np.median(valid))


def tune_vowel(raw_name: str, target_hz: float, out_name: str, duration_s: float = 0.28) -> None:
    y = load_clean(raw_name, top_db=26)
    src_hz = estimate_f0(y)
    semitones = 12.0 * np.log2(target_hz / src_hz)
    # Clamp extreme shifts to keep vocal formants natural
    semitones = float(np.clip(semitones, -10.0, 10.0))
    y_shifted = librosa.effects.pitch_shift(y, sr=SR, n_steps=semitones)
    y_shaped = shape_envelope(y_shifted, duration_s=duration_s, attack_s=0.010, release_s=0.070)
    y_out = normalize_peak(y_shaped, peak_db=-1.5)
    out_path = os.path.join(VOCALS_DIR, out_name)
    sf.write(out_path, y_out, SR, subtype="PCM_16")
    print(f"VOCAL {out_name}: src={src_hz:.1f}Hz -> target={target_hz:.1f}Hz (shift={semitones:+.2f}st)")


def build_voice_crack() -> None:
    y = load_clean("player_a.wav", top_db=26)
    # 3-part comedic voice crack from real human vowel: crack UP -> break DOWN -> wobble
    seg1 = librosa.effects.pitch_shift(y[:int(0.085 * SR)], sr=SR, n_steps=8.0)
    seg2 = librosa.effects.pitch_shift(y[:int(0.110 * SR)], sr=SR, n_steps=-5.5)
    seg3 = librosa.effects.pitch_shift(y[:int(0.095 * SR)], sr=SR, n_steps=-2.0)
    # Crossfade splice
    crack = np.concatenate([seg1, seg2, seg3])
    t = np.arange(len(crack), dtype=np.float32) / SR
    # Add funny tremolo wobble on tail
    wobble = 1.0 - 0.28 * np.clip((t - 0.10) / 0.18, 0.0, 1.0) * np.sin(2.0 * np.pi * 24.0 * t)
    crack = shape_envelope(crack * wobble, duration_s=0.29, attack_s=0.008, release_s=0.075)
    crack = normalize_peak(crack, peak_db=-1.8)
    out_path = os.path.join(SFX_DIR, "voice_crack.wav")
    sf.write(out_path, crack, SR, subtype="PCM_16")
    print("SFX voice_crack.wav built from real human vocal")


def build_percussion_loops() -> None:
    conga = normalize_peak(shape_envelope(load_clean("conga_downbeat.wav", 32), 0.28, 0.002, 0.08), -1.0)
    bongo = normalize_peak(shape_envelope(load_clean("bongo_accent.wav", 32), 0.22, 0.002, 0.06), -2.5)
    wood = normalize_peak(shape_envelope(load_clean("woodblock_click.wav", 35), 0.11, 0.001, 0.03), -4.0)

    bpms = [70, 85, 95, 100, 105, 110, 115, 120, 125, 135]
    for bpm in bpms:
        sec_per_beat = 60.0 / float(bpm)
        total_samples = int(round(4.0 * sec_per_beat * SR))
        buf = np.zeros(total_samples, dtype=np.float32)

        def mix(hit: np.ndarray, beat_idx: int, gain: float) -> None:
            start = int(round(beat_idx * sec_per_beat * SR))
            end = min(start + len(hit), total_samples)
            buf[start:end] += hit[:end - start] * gain

        # Beat 1: deep Conga + crisp Woodblock transient
        mix(conga, 0, 0.90)
        mix(wood, 0, 0.28)
        # Beat 2: Woodblock click
        mix(wood, 1, 0.65)
        # Beat 3: Bongo + soft Woodblock
        mix(bongo, 2, 0.72)
        mix(wood, 2, 0.30)
        # Beat 4: Woodblock click
        mix(wood, 3, 0.65)

        out = normalize_peak(buf, peak_db=-3.5)
        out_path = os.path.join(LOOPS_DIR, f"tifa_{bpm}.wav")
        sf.write(out_path, out, SR, subtype="PCM_16")
        print(f"LOOP tifa_{bpm}.wav ({total_samples} samples, {total_samples / SR:.4f}s)")


def build_feedback_sfx() -> None:
    # 1. Perfect Ting from real CC0 Triangle
    tri = load_clean("triangle_ting.wav", 35)
    ting = normalize_peak(shape_envelope(tri, duration_s=0.26, attack_s=0.002, release_s=0.14), -3.0)
    sf.write(os.path.join(SFX_DIR, "perfect_ting.wav"), ting, SR, subtype="PCM_16")

    # 2. Barter Fanfare from real CC0 Agogo Bells + Triangle shimmer
    ago_lo = normalize_peak(shape_envelope(load_clean("agogo_lo.wav", 32), 0.30, 0.002, 0.10), -2.0)
    ago_hi = normalize_peak(shape_envelope(load_clean("agogo_hi.wav", 32), 0.35, 0.002, 0.12), -2.0)
    ago_hi2 = librosa.effects.pitch_shift(ago_hi, sr=SR, n_steps=4.0)
    tri_long = normalize_peak(shape_envelope(tri, duration_s=0.75, attack_s=0.005, release_s=0.45), -3.5)

    fanfare_len = int(round(1.35 * SR))
    fanfare = np.zeros(fanfare_len, dtype=np.float32)
    for hit, onset_s, gain in [
        (ago_lo, 0.00, 0.75),
        (ago_hi, 0.14, 0.80),
        (ago_hi2, 0.28, 0.85),
        (tri_long, 0.42, 0.90),
    ]:
        s = int(round(onset_s * SR))
        e = min(s + len(hit), fanfare_len)
        fanfare[s:e] += hit[:e - s] * gain
    sf.write(os.path.join(SFX_DIR, "barter_fanfare.wav"), normalize_peak(fanfare, -2.0), SR, subtype="PCM_16")

    # 3. Fail thud from low Conga + pitched-down Agogo
    conga = load_clean("conga_downbeat.wav", 32)
    c_low = librosa.effects.pitch_shift(conga, sr=SR, n_steps=-5.0)
    fail = normalize_peak(shape_envelope(c_low, duration_s=0.48, attack_s=0.005, release_s=0.22), -2.0)
    sf.write(os.path.join(SFX_DIR, "fail.wav"), fail, SR, subtype="PCM_16")
    print("SFX perfect_ting.wav, barter_fanfare.wav, fail.wav built from CC0 acoustic samples")


def apply_peaking_eq(y: np.ndarray, freq_hz: float, q: float, gain_db: float) -> np.ndarray:
    b, a = iirpeak(freq_hz / (SR * 0.5), q)
    peak = lfilter(b, a, y).astype(np.float32)
    linear_boost = (10.0 ** (gain_db / 20.0)) - 1.0
    return (y + peak * linear_boost).astype(np.float32)


def apply_lowpass(y: np.ndarray, cutoff_hz: float) -> np.ndarray:
    sos = butter(2, cutoff_hz / (SR * 0.5), btype="lowpass", output="sos")
    return sosfilt(sos, y).astype(np.float32)


def add_room_echo(y: np.ndarray, taps: list) -> np.ndarray:
    extra = int(round(max(d for d, _ in taps) * SR)) + int(0.05 * SR)
    out = np.zeros(len(y) + extra, dtype=np.float32)
    out[:len(y)] += y
    for delay_s, decay in taps:
        off = int(round(delay_s * SR))
        out[off:off + len(y)] += y * decay
    return out


def spectral_denoise(y: np.ndarray, noise_clip: np.ndarray, strength: float = 1.35, floor: float = 0.08) -> np.ndarray:
    """Gentle STFT spectral-gate denoising using a measured room-noise profile."""
    n_fft = 1024
    hop = 256
    S_y = librosa.stft(y, n_fft=n_fft, hop_length=hop)
    S_n = librosa.stft(noise_clip, n_fft=n_fft, hop_length=hop)
    mag_y = np.abs(S_y)
    phase_y = np.angle(S_y)
    noise_prof = np.mean(np.abs(S_n), axis=1, keepdims=True)
    # Soft Wiener-like gain mask to remove steady room hiss without metallic artifacts
    gain = np.clip((mag_y - strength * noise_prof) / (mag_y + 1e-8), floor, 1.0)
    S_clean = (mag_y * gain) * np.exp(1j * phase_y)
    return librosa.istft(S_clean, hop_length=hop, length=len(y)).astype(np.float32)


def build_elder_trader_from_recording(raw_mode: bool = True) -> bool:
    """Slice real team recording A_U_I_O_NENEK into 4 zero-latency WAVs.
    When raw_mode=True, keeps the 100% original voice (no spectral denoise / EQ / lowpass)."""
    wav_path = os.path.join(RAW_DIR, "drive", "A_U_I_O_NENEK_decoded.wav")
    if not os.path.exists(wav_path):
        return False

    y_raw, _ = librosa.load(wav_path, sr=SR, mono=True)
    y_raw = (y_raw - np.mean(y_raw)).astype(np.float32)

    if raw_mode:
        y_src = y_raw
    else:
        sos_hp = butter(4, 110.0 / (SR * 0.5), btype="highpass", output="sos")
        y_hp = sosfilt(sos_hp, y_raw).astype(np.float32)
        noise_ref = np.concatenate([
            y_hp[int(3.0 * SR):int(3.9 * SR)],
            y_hp[int(5.5 * SR):int(6.8 * SR)],
        ])
        y_src = spectral_denoise(y_hp, noise_ref, strength=1.45, floor=0.05)
        y_src = apply_peaking_eq(y_src, 420.0, 1.2, 2.5)
        y_src = apply_lowpass(y_src, 5800.0)

    # Exact verified vocal timestamps (excluding silence & non-vocal chatter at 12.9s & 16.5s)
    slices = {
        "A": (2.22, 2.54),
        "S": (4.54, 4.98),
        "D": (7.48, 8.02),
        "F": (15.61, 15.92),
    }

    for key, (t0, t1) in slices.items():
        seg = y_src[int(t0 * SR):int(t1 * SR)].copy()
        seg, _ = librosa.effects.trim(seg, top_db=18, frame_length=1024, hop_length=128)
        dur = max(0.24, len(seg) / SR)
        seg = shape_envelope(seg, duration_s=dur, attack_s=0.005, release_s=0.025)
        seg = normalize_peak(seg, peak_db=-1.5)
        out_path = os.path.join(VOCALS_DIR, f"elder_trader_{key}.wav")
        sf.write(out_path, seg, SR, subtype="PCM_16")
        rms_db = 20.0 * np.log10(max(float(np.sqrt(np.mean(seg ** 2))), 1e-9))
        print(f"ELDER_RAW elder_trader_{key}.wav: src={t0:.2f}-{t1:.2f}s -> dur={len(seg)/SR:.3f}s rms={rms_db:.1f}dBFS")
    return True


def build_npc_personality_voices() -> None:
    keys = [("A", "a", 261.63, 130.81), ("S", "u", 329.63, 164.81), ("D", "i", 392.00, 196.00), ("F", "o", 440.00, 220.00)]
    used_real_nenek = build_elder_trader_from_recording()

    for key, raw_v, hi_hz, lo_hz in keys:
        # 1. ELDER TRADER (uses real team recording A_U_I_O_NENEK if available; fallback to corpus)
        if not used_real_nenek:
            y_el = load_clean(f"player_{raw_v}.wav", top_db=26)
            src_el = estimate_f0(y_el)
            shift_el = float(np.clip(12.0 * np.log2((hi_hz * 0.75) / src_el), -10.0, 10.0))
            y_el = librosa.effects.pitch_shift(y_el, sr=SR, n_steps=shift_el)
            y_el = apply_peaking_eq(y_el, 360.0, 1.2, 4.0)
            y_el = apply_lowpass(y_el, 3400.0)
            t_el = np.arange(len(y_el), dtype=np.float32) / SR
            y_el *= (1.0 - 0.14 * np.sin(2.0 * np.pi * 5.8 * t_el))
            y_el = normalize_peak(shape_envelope(y_el, 0.30, 0.016, 0.085), -1.5)
            sf.write(os.path.join(VOCALS_DIR, f"elder_trader_{key}.wav"), y_el, SR, subtype="PCM_16")

        # 2. FARMER (cheerful hearty young rural man: crisp bright tenor + presence boost + snappy attack)
        y_fa = load_clean(f"npc_{raw_v}.wav", top_db=26)
        src_fa = estimate_f0(y_fa)
        shift_fa = float(np.clip(12.0 * np.log2((lo_hz * 1.25) / src_fa), -10.0, 10.0))
        y_fa = librosa.effects.pitch_shift(y_fa, sr=SR, n_steps=shift_fa)
        y_fa = apply_peaking_eq(y_fa, 2100.0, 1.5, 4.5)
        y_fa = normalize_peak(shape_envelope(y_fa, 0.26, 0.006, 0.060), -1.5)
        sf.write(os.path.join(VOCALS_DIR, f"farmer_{key}.wav"), y_fa, SR, subtype="PCM_16")

        # 3. BLACKSMITH (deep booming gritty forge voice: heavy chest EQ + tube saturation + forge slapback)
        y_bl = load_clean(f"npc_{raw_v}.wav", top_db=26)
        src_bl = estimate_f0(y_bl)
        shift_bl = float(np.clip(12.0 * np.log2((lo_hz * 0.88) / src_bl), -10.0, 10.0))
        y_bl = librosa.effects.pitch_shift(y_bl, sr=SR, n_steps=shift_bl)
        y_bl = apply_peaking_eq(y_bl, 180.0, 1.0, 5.5)
        y_bl = np.tanh(normalize_peak(y_bl, -1.0) * 1.85).astype(np.float32)
        y_bl = add_room_echo(y_bl, [(0.034, 0.28), (0.068, 0.12)])
        y_bl = normalize_peak(shape_envelope(y_bl, 0.30, 0.008, 0.080), -1.2)
        sf.write(os.path.join(VOCALS_DIR, f"blacksmith_{key}.wav"), y_bl, SR, subtype="PCM_16")

        # 4. TRIBAL LEADER (real CC0/Wikimedia Frog Croak processed into 4 musical pentatonic notes!)
        frog_path = os.path.join(RAW_DIR, "frog", "Single_Frog_Croak.oga")
        if os.path.exists(frog_path):
            y_frog, _ = librosa.load(frog_path, sr=SR, mono=True)
            y_frog = y_frog - np.mean(y_frog)
            sos_f = butter(2, 95.0 / (SR * 0.5), btype="highpass", output="sos")
            y_frog = sosfilt(sos_f, y_frog).astype(np.float32)
            rms = librosa.feature.rms(y=y_frog, frame_length=1024, hop_length=256)[0]
            peak_samp = int(np.argmax(rms)) * 256
            start_s = max(0, peak_samp - int(0.035 * SR))
            end_s = min(len(y_frog), start_s + int(0.32 * SR))
            croak_base = y_frog[start_s:end_s]
            # Musical pentatonic intervals (C - E - G - A relative to deep frog croak)
            frog_shifts = {"A": -2.0, "S": 2.0, "D": 5.0, "F": 7.0}
            y_mix = librosa.effects.pitch_shift(croak_base, sr=SR, n_steps=frog_shifts[key])
            y_mix = apply_peaking_eq(y_mix, 880.0, 1.8, 3.5)
            y_mix = add_room_echo(y_mix, [(0.048, 0.24), (0.102, 0.11)])
            y_mix = normalize_peak(shape_envelope(y_mix, 0.32, 0.008, 0.095), -1.2)
            sf.write(os.path.join(VOCALS_DIR, f"tribal_leader_{key}.wav"), y_mix, SR, subtype="PCM_16")
        else:
            y_tr = load_clean(f"npc_{raw_v}.wav", top_db=26)
            src_tr = estimate_f0(y_tr)
            shift_tr = float(np.clip(12.0 * np.log2(lo_hz / src_tr), -10.0, 10.0))
            y_main = librosa.effects.pitch_shift(y_tr, sr=SR, n_steps=shift_tr)
            y_sub = librosa.effects.pitch_shift(y_tr, sr=SR, n_steps=max(shift_tr - 12.0, -12.0))
            mlen = min(len(y_main), len(y_sub))
            y_mix = y_main[:mlen] * 0.78 + y_sub[:mlen] * 0.34
            y_mix = apply_peaking_eq(y_mix, 780.0, 2.2, 5.0)
            y_mix = add_room_echo(y_mix, [(0.055, 0.32), (0.115, 0.18), (0.175, 0.09)])
            y_mix = normalize_peak(shape_envelope(y_mix, 0.34, 0.012, 0.110), -1.2)
            sf.write(os.path.join(VOCALS_DIR, f"tribal_leader_{key}.wav"), y_mix, SR, subtype="PCM_16")

    print("PER-NPC PERSONALITY VOICES BUILT (16 WAVs: elder_trader, farmer, blacksmith, tribal_leader)")


if __name__ == "__main__":
    # Player: bright C4-E4-G4-A4 pentatonic
    tune_vowel("player_a.wav", 261.63, "player_A.wav")
    tune_vowel("player_u.wav", 329.63, "player_S.wav")
    tune_vowel("player_i.wav", 392.00, "player_D.wav")
    tune_vowel("player_o.wav", 440.00, "player_F.wav")

    # Generic NPC fallback + 4 personality-engineered NPC voice banks
    tune_vowel("npc_a.wav", 130.81, "npc_A.wav")
    tune_vowel("npc_u.wav", 164.81, "npc_S.wav")
    tune_vowel("npc_i.wav", 196.00, "npc_D.wav")
    tune_vowel("npc_o.wav", 220.00, "npc_F.wav")
    build_npc_personality_voices()

    build_voice_crack()
    build_percussion_loops()
    build_feedback_sfx()
    print("ALL_AUDIO_BUILT_OK")
