import os
import subprocess
import wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUIDO_DIR = os.path.join(ROOT, "assets", "audio", "raw", "drive", "AUIDO")
VOICES_DIR = os.path.join(ROOT, "assets", "audio", "raw", "drive", "voices")
LOOPS_DIR = os.path.join(ROOT, "assets", "audio", "loops")
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
VOCALS_DIR = os.path.join(ROOT, "assets", "audio", "vocals")
FFMPEG = r"C:\Users\kuahs\AppData\Local\Microsoft\WinGet\Links\ffmpeg.EXE"
SR = 44100


def ensure_dirs():
    for d in (LOOPS_DIR, BGM_DIR, SFX_DIR, VOCALS_DIR):
        os.makedirs(d, exist_ok=True)


def write_wav(path: str, y: np.ndarray, sr: int = SR):
    if y.ndim == 1:
        y = np.stack([y, y], axis=1)
    clipped = np.clip(y, -1.0, 1.0)
    pcm = (clipped * 32767.0).astype(np.int16)
    tmp_path = path + ".writing.wav"
    with wave.open(tmp_path, "wb") as wf:
        wf.setnchannels(y.shape[1])
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    os.replace(tmp_path, path)


def read_wav(path: str) -> np.ndarray:
    with wave.open(path, "rb") as wf:
        ch = wf.getnchannels()
        raw = wf.readframes(wf.getnframes())
    arr = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    if ch > 1:
        arr = arr.reshape(-1, ch)
    else:
        arr = np.stack([arr, arr], axis=1)
    return arr


def decode_stereo(src_path: str, af_filter: str = "") -> np.ndarray:
    tmp_wav = src_path + ".tmp_stereo.wav"
    cmd = [FFMPEG, "-y", "-loglevel", "error", "-i", src_path]
    if af_filter:
        cmd += ["-af", af_filter]
    cmd += ["-ac", "2", "-ar", str(SR), "-sample_fmt", "s16", tmp_wav]
    subprocess.run(cmd, check=True)
    y = read_wav(tmp_wav)
    os.remove(tmp_wav)
    return y


def normalize_stereo(y: np.ndarray, target_db: float = -1.5) -> np.ndarray:
    peak = float(np.max(np.abs(y)))
    if peak < 1e-6:
        return y
    gain = (10.0 ** (target_db / 20.0)) / peak
    return np.clip(y * gain, -0.99, 0.99)


def soft_limit(y: np.ndarray, drive: float = 1.0) -> np.ndarray:
    return np.tanh(y * drive) / np.tanh(drive) if drive > 1.0 else np.clip(y, -0.99, 0.99)


def trim_and_fade(
    y: np.ndarray,
    threshold: float = 0.004,
    attack_ms: float = 2.0,
    release_ms: float = 15.0,
    pad_tail_ms: float = 15.0,
    max_sec: float = 0.0,
) -> np.ndarray:
    mono = np.max(np.abs(y), axis=1)
    nz = np.where(mono > threshold)[0]
    if len(nz) == 0:
        return y
    start = max(0, int(nz[0]) - int(SR * 0.003))
    end = min(len(y), int(nz[-1]) + int(SR * (pad_tail_ms / 1000.0)))
    if max_sec > 0.0:
        end = min(end, start + int(SR * max_sec))
    seg = y[start:end].copy()
    att = min(len(seg) // 4, max(1, int(SR * (attack_ms / 1000.0))))
    rel = min(len(seg) // 2, max(1, int(SR * (release_ms / 1000.0))))
    if att > 1:
        seg[:att] *= np.linspace(0.0, 1.0, att)[:, None]
    if rel > 1:
        seg[-rel:] *= np.linspace(1.0, 0.0, rel)[:, None]
    return seg


def build_sfx():
    # Core UI & Beat SFX
    specs = [
        ("UI_CLICK.mp3", "ui_click.wav", -3.0, 0.004, 1.5, 12.0, 0.0),
        ("BEAT_TAP.mp3", "beat_tap.wav", -2.0, 0.005, 1.5, 15.0, 0.0),
        ("PERFECT.mp3", "perfect_ting.wav", -2.2, 0.004, 2.0, 22.0, 0.0),
        ("BOLD_HAGGLE_LOCKED.mp3", "bold_haggle_locked.wav", -1.5, 0.004, 2.0, 20.0, 0.0),
        ("GAME_OVER.mp3", "fail.wav", -1.8, 0.003, 5.0, 45.0, 0.0),
        ("INTRO_PANEL_1.mp3", "intro_panel_1.wav", -2.5, 0.003, 8.0, 180.0, 3.2),
        ("INTRO_PANEL_3.mp3", "intro_panel_3.wav", -2.5, 0.004, 8.0, 220.0, 3.5),
        ("INTRO_PANEL_4.mp3", "intro_panel_4.wav", -2.5, 0.003, 8.0, 220.0, 3.8),
        ("OUTRO_PANEL_1.mp3", "outro_panel_1.wav", -2.0, 0.004, 3.0, 25.0, 0.0),
        ("OUTRO_PANEL_2.mp3", "outro_panel_2.wav", -2.0, 0.004, 3.0, 25.0, 0.0),
        ("OUTRO_PANEL_3.mp3", "outro_panel_3.wav", -3.2, 0.005, 4.0, 50.0, 0.0),
        ("OUTRO_PANEL_4.mp3", "outro_panel_4.wav", -2.5, 0.003, 10.0, 300.0, 4.8),
    ]
    for src_name, dst_name, db, thr, att, rel, max_s in specs:
        src_p = os.path.join(AUIDO_DIR, src_name)
        if not os.path.exists(src_p):
            print(f"SKIP missing {src_name}")
            continue
        y = decode_stereo(src_p, "highpass=f=60")
        seg = trim_and_fade(y, thr, att, rel, 20.0, max_s)
        if dst_name == "outro_panel_3.wav":
            seg = soft_limit(seg, 1.35)
        seg = normalize_stereo(seg, db)
        out_p = os.path.join(SFX_DIR, dst_name)
        write_wav(out_p, seg)
        print(f"Wrote SFX {dst_name}: {len(seg)/SR:.3f}s")

    # Crisp 1.1s rhythmic typing slice from INTRO_TYPING.aac (skip 0..1.2s silent lead-in)
    typ_p = os.path.join(AUIDO_DIR, "INTRO_TYPING.aac")
    if os.path.exists(typ_p):
        yt = decode_stereo(typ_p, "highpass=f=220,acompressor=threshold=-22dB:ratio=3.5:attack=2:release=40")
        s0, s1 = int(1.20 * SR), min(len(yt), int(2.30 * SR))
        seg = normalize_stereo(trim_and_fade(yt[s0:s1], 0.012, 4.0, 45.0, 15.0), -3.5)
        write_wav(os.path.join(SFX_DIR, "intro_typing.wav"), seg)
        print(f"Wrote SFX intro_typing.wav: {len(seg)/SR:.3f}s")

    # Mix LVL_COMPLETE + ITEM_COLLECTED ("BARENGAN SM LVL COMPLETED") into barter_fanfare.wav
    lvl_p = os.path.join(AUIDO_DIR, "LVL_COMPLETE.mp3")
    itm_p = os.path.join(AUIDO_DIR, "ITEM_COLLECTED.mp3")
    if os.path.exists(lvl_p) and os.path.exists(itm_p):
        y_lvl = normalize_stereo(trim_and_fade(decode_stereo(lvl_p, "highpass=f=60"), 0.003, 4.0, 60.0, 25.0), -2.5)
        y_itm = normalize_stereo(trim_and_fade(decode_stereo(itm_p, "highpass=f=80"), 0.003, 6.0, 140.0, 30.0, 3.4), -4.5)
        n_len = max(len(y_lvl), len(y_itm))
        mix = np.zeros((n_len, 2), dtype=np.float32)
        mix[:len(y_lvl)] += y_lvl
        mix[:len(y_itm)] += y_itm
        mix = normalize_stereo(soft_limit(mix, 1.15), -1.5)
        write_wav(os.path.join(SFX_DIR, "barter_fanfare.wav"), mix)
        print(f"Wrote SFX barter_fanfare.wav (LVL+ITEM mix): {len(mix)/SR:.3f}s")

    # Comic paper-fade whooshes
    fade_p = os.path.join(AUIDO_DIR, "FADE_COMIC_STRIP_PER_PANEL.mp3")
    if os.path.exists(fade_p):
        yf = decode_stereo(fade_p)
        windows = [(0.08, 0.65), (2.78, 3.50), (5.02, 5.78)]
        for i, (t0, t1) in enumerate(windows, start=1):
            s0, s1 = int(t0 * SR), min(len(yf), int(t1 * SR))
            seg = normalize_stereo(trim_and_fade(yf[s0:s1], 0.003, 5.0, 35.0, 25.0), -2.5)
            write_wav(os.path.join(SFX_DIR, f"comic_fade_{i}.wav"), seg)
            print(f"Wrote SFX comic_fade_{i}.wav: {len(seg)/SR:.3f}s")


def build_bgms():
    # 1. Title Screen BGM
    t_p = os.path.join(AUIDO_DIR, "BGM_TITLE_SCREEN.mp3")
    if os.path.exists(t_p):
        y = decode_stereo(t_p)
        seg = normalize_stereo(trim_and_fade(y, 0.002, 25.0, 250.0, 60.0), -3.5)
        write_wav(os.path.join(BGM_DIR, "title_screen.wav"), seg)
        print(f"Wrote BGM title_screen.wav: {len(seg)/SR:.2f}s")

    # 2. Intro Comic BGM + layered WIND ambience ("BARENGAN BGM INTRO COMIC STRIP")
    ic_p = os.path.join(AUIDO_DIR, "BGM_INTRO_COMIC_STRIP.mp3")
    wd_p = os.path.join(AUIDO_DIR, "WIND_INTRO_COMIC.mp3")
    if os.path.exists(ic_p):
        y_ic = normalize_stereo(trim_and_fade(decode_stereo(ic_p), 0.002, 25.0, 220.0, 60.0), -3.5)
        if os.path.exists(wd_p):
            y_wd = normalize_stereo(trim_and_fade(decode_stereo(wd_p, "highpass=f=80"), 0.002, 60.0, 80.0, 20.0), -13.5)
            # Tile wind smoothly across the intro BGM length with crossfade seams
            if len(y_wd) > SR:
                xf = int(0.15 * SR)
                step = len(y_wd) - xf
                wind_full = np.zeros_like(y_ic)
                pos = 0
                while pos < len(y_ic):
                    chunk_len = min(len(y_wd), len(y_ic) - pos)
                    chunk = y_wd[:chunk_len].copy()
                    if pos > 0 and chunk_len > xf:
                        chunk[:xf] *= np.linspace(0.0, 1.0, xf)[:, None]
                    if pos + step < len(y_ic) and chunk_len == len(y_wd):
                        chunk[-xf:] *= np.linspace(1.0, 0.0, xf)[:, None]
                    wind_full[pos:pos + chunk_len] += chunk
                    pos += step
                y_ic = normalize_stereo(y_ic + wind_full, -3.5)
        write_wav(os.path.join(BGM_DIR, "intro_comic.wav"), y_ic)
        print(f"Wrote BGM intro_comic.wav (BGM+WIND): {len(y_ic)/SR:.2f}s")

    # 3. Marketplace BGM
    m_p = os.path.join(AUIDO_DIR, "MARKETPLACE_HOW2PLAY.mp3")
    if os.path.exists(m_p):
        y = decode_stereo(m_p)
        seg = normalize_stereo(trim_and_fade(y, 0.003, 8.0, 120.0, 50.0), -3.5)
        write_wav(os.path.join(BGM_DIR, "marketplace_how2play.wav"), seg)
        print(f"Wrote BGM marketplace_how2play.wav: {len(seg)/SR:.2f}s")


def pitch_shift_voice(src_wav: str, dst_wav: str, semitones: float):
    ratio = 2.0 ** (semitones / 12.0)
    af = f"asetrate={SR}*{ratio:.6f},aresample={SR},atempo={1.0/ratio:.6f}"
    subprocess.run(
        [FFMPEG, "-y", "-loglevel", "error", "-i", src_wav, "-af", af, "-ac", "2", "-ar", str(SR), "-sample_fmt", "s16", dst_wav],
        check=True,
    )


def build_voices():
    # Clean voice preprocessing filter: remove sub-85Hz rumble, gentle presence boost
    voice_af = "highpass=f=85,lowpass=f=9500,acompressor=threshold=-18dB:ratio=3:attack=5:release=60"

    # 1. Blacksmith (5 clean bursts in BlackSmith.mp3 -> A, S, D, F)
    bs_p = os.path.join(VOICES_DIR, "BlackSmith.mp3")
    if os.path.exists(bs_p):
        y = decode_stereo(bs_p, voice_af)
        # Detected bursts: (1.11, 1.30), (1.98, 2.18), (2.78, 2.99), (3.59, 3.75)
        windows = [
            ("A", 1.05, 1.42),
            ("S", 1.92, 2.30),
            ("D", 2.72, 3.12),
            ("F", 3.53, 3.90),
        ]
        for key, t0, t1 in windows:
            seg = y[int(t0 * SR):min(len(y), int(t1 * SR))]
            seg = normalize_stereo(trim_and_fade(seg, 0.012, 4.0, 28.0, 22.0), -2.0)
            out_p = os.path.join(VOCALS_DIR, f"blacksmith_{key}.wav")
            write_wav(out_p, seg)
            print(f"Wrote Voice blacksmith_{key}.wav: {len(seg)/SR:.3f}s")

    # 2. Tribal Leader (frog croaks in suara_katak.m4a -> 3 real croaks + tuned 4th for A, S, D, F)
    kt_p = os.path.join(VOICES_DIR, "suara_katak.m4a")
    if os.path.exists(kt_p):
        y = decode_stereo(kt_p, voice_af)
        # Detected croaks: (0.70, 0.79), (2.00, 2.09), (3.25, 3.38)
        windows = [
            ("A", 0.62, 0.92),
            ("S", 1.92, 2.22),
            ("D", 3.17, 3.52),
        ]
        for key, t0, t1 in windows:
            seg = y[int(t0 * SR):min(len(y), int(t1 * SR))]
            seg = normalize_stereo(trim_and_fade(seg, 0.015, 3.0, 25.0, 25.0), -2.0)
            out_p = os.path.join(VOCALS_DIR, f"tribal_leader_{key}.wav")
            write_wav(out_p, seg)
            print(f"Wrote Voice tribal_leader_{key}.wav: {len(seg)/SR:.3f}s")
        # Create crisp 4th frog croak ("F") from croak D lifted +3 semitones
        d_wav = os.path.join(VOCALS_DIR, "tribal_leader_D.wav")
        f_wav = os.path.join(VOCALS_DIR, "tribal_leader_F.wav")
        pitch_shift_voice(d_wav, f_wav, 3.0)
        y_f = normalize_stereo(trim_and_fade(read_wav(f_wav), 0.012, 3.0, 25.0, 20.0), -2.0)
        write_wav(f_wav, y_f)
        print(f"Wrote Voice tribal_leader_F.wav: {len(y_f)/SR:.3f}s")

    # 3. Farmer (suara_dave/1..4.ogg -> A, S, D, F)
    dave_dir = os.path.join(VOICES_DIR, "suara_dave")
    if os.path.isdir(dave_dir):
        mapping = [("A", "1.ogg"), ("S", "2.ogg"), ("D", "3.ogg"), ("F", "4.ogg")]
        for key, fname in mapping:
            sp = os.path.join(dave_dir, fname)
            if not os.path.exists(sp):
                continue
            y = decode_stereo(sp, voice_af)
            seg = normalize_stereo(trim_and_fade(y, 0.015, 4.0, 28.0, 22.0, 0.55), -2.0)
            out_p = os.path.join(VOCALS_DIR, f"farmer_{key}.wav")
            write_wav(out_p, seg)
            print(f"Wrote Voice farmer_{key}.wav: {len(seg)/SR:.3f}s")


def main():
    ensure_dirs()
    build_sfx()
    build_bgms()
    build_voices()
    print("DRIVE AUDIO PREPROCESSING COMPLETE")


if __name__ == "__main__":
    main()
