"""
Process the latest Outro BGM & SFX downloaded from Google Drive (2026-12-06)
and refine intro_typing.wav so it loops seamlessly during the 2-page Canva TEKS INTRO typewriter.
"""
import os
import subprocess
import wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUIDO_DIR = os.path.join(ROOT, "assets", "audio", "raw", "drive", "AUIDO")
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
FFMPEG = r"C:\Users\kuahs\AppData\Local\Microsoft\WinGet\Links\ffmpeg.EXE"
SR = 44100


def read_wav(path: str) -> np.ndarray:
    with wave.open(path, "rb") as wf:
        ch = wf.getnchannels()
        arr = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    if ch > 1:
        return arr.reshape(-1, ch)
    return np.stack([arr, arr], axis=1)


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


def decode_stereo(src_path: str, af: str = "") -> np.ndarray:
    tmp = src_path + ".dec.wav"
    cmd = [FFMPEG, "-y", "-loglevel", "error", "-i", src_path]
    if af:
        cmd += ["-af", af]
    cmd += ["-ac", "2", "-ar", str(SR), "-sample_fmt", "s16", tmp]
    subprocess.run(cmd, check=True)
    y = read_wav(tmp)
    os.remove(tmp)
    return y


def trim_and_norm(y: np.ndarray, target_db: float, thr: float = 0.003, att_ms: float = 6.0, rel_ms: float = 60.0) -> np.ndarray:
    mono = np.max(np.abs(y), axis=1)
    nz = np.where(mono > thr)[0]
    if len(nz) > 0:
        s0 = max(0, int(nz[0]) - int(SR * 0.004))
        s1 = min(len(y), int(nz[-1]) + int(SR * 0.030))
        y = y[s0:s1].copy()
    pk = float(np.max(np.abs(y)))
    if pk > 1e-6:
        y = y * ((10.0 ** (target_db / 20.0)) / pk)
    att = min(len(y) // 4, max(2, int(SR * att_ms / 1000.0)))
    rel = min(len(y) // 2, max(2, int(SR * rel_ms / 1000.0)))
    y[:att] *= np.linspace(0.0, 1.0, att, dtype=np.float32)[:, None]
    y[-rel:] *= np.linspace(1.0, 0.0, rel, dtype=np.float32)[:, None]
    return np.clip(y, -0.98, 0.98)


def main():
    os.makedirs(BGM_DIR, exist_ok=True)
    os.makedirs(SFX_DIR, exist_ok=True)

    # 1. Outro BGM Panel 1-2
    p12 = os.path.join(AUIDO_DIR, "BGM_OUTRO_PANEL_1_2.mp3")
    if os.path.exists(p12):
        y = trim_and_norm(decode_stereo(p12), -3.5, thr=0.002, att_ms=15.0, rel_ms=120.0)
        write_wav(os.path.join(BGM_DIR, "outro_panel_1_2.wav"), y)
        print(f"Wrote BGM outro_panel_1_2.wav ({len(y)/SR:.2f}s)")

    # 2. Outro BGM Panel 4-5
    p45 = os.path.join(AUIDO_DIR, "BGM_OUTRO_PANEL_4_5.mp3")
    if os.path.exists(p45):
        y = trim_and_norm(decode_stereo(p45), -3.5, thr=0.002, att_ms=15.0, rel_ms=150.0)
        write_wav(os.path.join(BGM_DIR, "outro_panel_4_5.wav"), y)
        print(f"Wrote BGM outro_panel_4_5.wav ({len(y)/SR:.2f}s)")

    # 3. Outro Panel 5 SFX #1: Throw (Lempar)
    p5_throw = os.path.join(AUIDO_DIR, "OUTRO_PANEL_5_LEMPAR.mp3")
    if os.path.exists(p5_throw):
        y = trim_and_norm(decode_stereo(p5_throw, "highpass=f=60"), -2.0, thr=0.004, att_ms=2.0, rel_ms=25.0)
        write_wav(os.path.join(SFX_DIR, "outro_panel_5_throw.wav"), y)
        print(f"Wrote SFX outro_panel_5_throw.wav ({len(y)/SR:.2f}s)")

    # 4. Outro Panel 5 SFX #2: Explosion (Ledakan)
    p5_boom = os.path.join(AUIDO_DIR, "OUTRO_PANEL_5_LEDAKAN.mp3")
    if os.path.exists(p5_boom):
        y = trim_and_norm(decode_stereo(p5_boom, "highpass=f=45"), -1.8, thr=0.003, att_ms=3.0, rel_ms=140.0)
        write_wav(os.path.join(SFX_DIR, "outro_panel_5_boom.wav"), y)
        print(f"Wrote SFX outro_panel_5_boom.wav ({len(y)/SR:.2f}s)")

    # 5. Clean typing loop from INTRO_TYPING.aac (for 2-page Canva TEKS INTRO typewriter)
    typ_p = os.path.join(AUIDO_DIR, "INTRO_TYPING.aac")
    if os.path.exists(typ_p):
        yt = decode_stereo(typ_p, "highpass=f=200,acompressor=threshold=-22dB:ratio=3:attack=2:release=40")
        s0 = int(1.15 * SR)
        s1 = min(len(yt), int(4.65 * SR))
        seg = trim_and_norm(yt[s0:s1], -4.5, thr=0.008, att_ms=8.0, rel_ms=40.0)
        write_wav(os.path.join(SFX_DIR, "intro_typing.wav"), seg)
        print(f"Wrote SFX intro_typing.wav ({len(seg)/SR:.2f}s)")


if __name__ == "__main__":
    main()
