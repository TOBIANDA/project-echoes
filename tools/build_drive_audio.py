import os
import subprocess
import numpy as np
import soundfile as sf

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUIDO_DIR = os.path.join(ROOT, "assets", "audio", "raw", "drive", "AUIDO")
LOOPS_DIR = os.path.join(ROOT, "assets", "audio", "loops")
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
FFMPEG = r"C:\Users\kuahs\AppData\Local\Microsoft\WinGet\Links\ffmpeg.EXE"
SR = 44100


def ensure_dirs():
    for d in (LOOPS_DIR, BGM_DIR, SFX_DIR):
        os.makedirs(d, exist_ok=True)


def decode_stereo(mp3_path: str) -> np.ndarray:
    tmp_wav = mp3_path + ".tmp_stereo.wav"
    subprocess.run(
        [FFMPEG, "-y", "-loglevel", "error", "-i", mp3_path, "-ac", "2", "-ar", str(SR), "-sample_fmt", "s16", tmp_wav],
        check=True,
    )
    y, _ = sf.read(tmp_wav, dtype="float32", always_2d=True)
    os.remove(tmp_wav)
    return y


def normalize_stereo(y: np.ndarray, target_db: float = -1.5) -> np.ndarray:
    peak = float(np.max(np.abs(y)))
    if peak < 1e-6:
        return y
    gain = (10.0 ** (target_db / 20.0)) / peak
    return np.clip(y * gain, -0.99, 0.99)


def trim_and_fade(y: np.ndarray, threshold: float = 0.004, attack_ms: float = 2.0, release_ms: float = 15.0, pad_tail_ms: float = 12.0) -> np.ndarray:
    mono = np.max(np.abs(y), axis=1)
    nz = np.where(mono > threshold)[0]
    if len(nz) == 0:
        return y
    start = max(0, int(nz[0]) - int(SR * 0.002))
    end = min(len(y), int(nz[-1]) + int(SR * (pad_tail_ms / 1000.0)))
    seg = y[start:end].copy()
    att = min(len(seg) // 4, max(1, int(SR * (attack_ms / 1000.0))))
    rel = min(len(seg) // 2, max(1, int(SR * (release_ms / 1000.0))))
    if att > 1:
        seg[:att] *= np.linspace(0.0, 1.0, att)[:, None]
    if rel > 1:
        seg[-rel:] *= np.linspace(1.0, 0.0, rel)[:, None]
    return seg


def build_sfx():
    specs = [
        ("UI_CLICK.mp3", "ui_click.wav", -3.0, 0.004, 1.5, 12.0),
        ("BEAT_TAP.mp3", "beat_tap.wav", -2.0, 0.005, 1.5, 15.0),
        ("BOLD_HAGGLE_LOCKED.mp3", "bold_haggle_locked.wav", -1.5, 0.004, 2.0, 20.0),
    ]
    for src_name, dst_name, db, thr, att, rel in specs:
        y = decode_stereo(os.path.join(AUIDO_DIR, src_name))
        seg = normalize_stereo(trim_and_fade(y, thr, att, rel, 18.0), db)
        out_p = os.path.join(SFX_DIR, dst_name)
        sf.write(out_p, seg, SR, subtype="PCM_16")
        print(f"Wrote SFX {dst_name}: {len(seg)/SR:.3f}s")

    # Slice the 3 comic panel paper-fade whooshes from FADE_COMIC_STRIP_PER_PANEL.mp3
    yf = decode_stereo(os.path.join(AUIDO_DIR, "FADE_COMIC_STRIP_PER_PANEL.mp3"))
    windows = [(0.08, 0.65), (2.78, 3.50), (5.02, 5.78)]
    for i, (t0, t1) in enumerate(windows, start=1):
        s0, s1 = int(t0 * SR), min(len(yf), int(t1 * SR))
        seg = normalize_stereo(trim_and_fade(yf[s0:s1], 0.003, 5.0, 35.0, 25.0), -2.5)
        out_p = os.path.join(SFX_DIR, f"comic_fade_{i}.wav")
        sf.write(out_p, seg, SR, subtype="PCM_16")
        print(f"Wrote SFX comic_fade_{i}.wav: {len(seg)/SR:.3f}s")


def build_marketplace_bgm():
    y = decode_stereo(os.path.join(AUIDO_DIR, "MARKETPLACE_HOW2PLAY.mp3"))
    seg = normalize_stereo(trim_and_fade(y, 0.003, 8.0, 120.0, 50.0), -3.5)
    out_p = os.path.join(BGM_DIR, "marketplace_how2play.wav")
    sf.write(out_p, seg, SR, subtype="PCM_16")
    print(f"Wrote BGM marketplace_how2play.wav: {len(seg)/SR:.2f}s")


def build_negotiation_loops():
    # Detected base grid on BGM_NEGOTIATION.mp3: start=0.023s, median beat dt=0.66705s (89.948 BPM), 16 bars = 64 beats = 42.691s
    y = decode_stereo(os.path.join(AUIDO_DIR, "BGM_NEGOTIATION.mp3"))
    start_s = int(0.023 * SR)
    base_bpm = 89.948
    bar_beats = 64  # 16 bars
    loop_dur = bar_beats * (60.0 / base_bpm)
    end_s = min(len(y), start_s + int(round(loop_dur * SR)))
    fade_s = int(0.020 * SR)

    core = y[start_s:end_s].copy()
    # Crossfade post-loop tail smoothly into start of core for zero-click wrap
    if end_s + fade_s <= len(y):
        tail = y[end_s:end_s + fade_s]
        w = np.linspace(1.0, 0.0, fade_s)[:, None]
        core[:fade_s] = core[:fade_s] * (1.0 - w) + tail * w

    base_wav = os.path.join(AUIDO_DIR, "_bgm_neg_16bars_base.wav")
    core = normalize_stereo(core, -2.5)
    sf.write(base_wav, core, SR, subtype="PCM_16")

    target_bpms = [68, 70, 85, 95, 100, 105, 110, 115, 120, 125, 135]
    for bpm in target_bpms:
        tempo_ratio = float(bpm) / base_bpm
        expected_samples = int(round((bar_beats * (60.0 / float(bpm))) * SR))
        out_p = os.path.join(LOOPS_DIR, f"bgm_neg_{bpm}.wav")
        tmp_stretched = out_p + ".tmp.wav"
        subprocess.run(
            [
                FFMPEG, "-y", "-loglevel", "error",
                "-i", base_wav,
                "-af", f"atempo={tempo_ratio:.6f}",
                "-ac", "2", "-ar", str(SR), "-sample_fmt", "s16",
                tmp_stretched,
            ],
            check=True,
        )
        ys, _ = sf.read(tmp_stretched, dtype="float32", always_2d=True)
        os.remove(tmp_stretched)
        # Snap to exact 16-bar sample count so DSP loop wrap aligns 100% with bar_duration
        if len(ys) > expected_samples:
            ys = ys[:expected_samples]
        elif len(ys) < expected_samples:
            pad = np.zeros((expected_samples - len(ys), 2), dtype="float32")
            ys = np.vstack([ys, pad])
        sf.write(out_p, ys, SR, subtype="PCM_16")
        print(f"Wrote Loop bgm_neg_{bpm}.wav: {len(ys)/SR:.3f}s (expected {expected_samples/SR:.3f}s)")

    if os.path.exists(base_wav):
        os.remove(base_wav)


def main():
    ensure_dirs()
    build_sfx()
    build_marketplace_bgm()
    build_negotiation_loops()


if __name__ == "__main__":
    main()
