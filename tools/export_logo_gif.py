"""
Export PROJEKT:EKHOS animated TitleLogo directly from Godot into seamless looping GIFs & WebP:
  - exports/projekt_ekhos_logo_transparent.gif  (transparent background, crisp 1-bit alpha)
  - exports/projekt_ekhos_logo_banner.gif       (official game sky backdrop + full shadows & emerald bloom)
  - exports/projekt_ekhos_logo_transparent.webp (full 8-bit alpha with soft shadows & emerald bloom)

Usage:
    python tools/export_logo_gif.py
"""
import os
import shutil
import subprocess
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPORTS_DIR = os.path.join(ROOT, "exports")
FFMPEG = r"C:\Users\kuahs\AppData\Local\Microsoft\WinGet\Links\ffmpeg.EXE"
GODOT = r"C:\Users\kuahs\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe"
FPS = 24


def create_temp_tscn(path: str):
    content = (
        '[gd_scene load_steps=2 format=3]\n\n'
        '[ext_resource type="Script" path="res://tools/render_logo_frames.gd" id="1"]\n\n'
        '[node name="LogoExportRoot" type="Control"]\n'
        'script = ExtResource("1")\n'
    )
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)


def encode_gif(frames_dir: str, out_gif: str, transparent: bool):
    pattern = os.path.join(frames_dir, "frame_%04d.png")
    palette = os.path.join(frames_dir, "palette.png")
    if transparent:
        # Clean alpha threshold + reserve_transparent=on for razor-crisp edges on any background
        pre = "format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='if(gt(alpha(X,Y),88),255,0)'"
        subprocess.run(
            [
                FFMPEG, "-y", "-loglevel", "error",
                "-framerate", str(FPS), "-i", pattern,
                "-vf", f"{pre},palettegen=max_colors=255:reserve_transparent=on:stats_mode=diff",
                palette,
            ],
            check=True,
        )
        subprocess.run(
            [
                FFMPEG, "-y", "-loglevel", "error",
                "-framerate", str(FPS), "-i", pattern,
                "-i", palette,
                "-lavfi", f"[0:v]{pre}[v];[v][1:v]paletteuse=alpha_threshold=128:dither=bayer:bayer_scale=3:diff_mode=rectangle",
                "-loop", "0",
                out_gif,
            ],
            check=True,
        )
    else:
        subprocess.run(
            [
                FFMPEG, "-y", "-loglevel", "error",
                "-framerate", str(FPS), "-i", pattern,
                "-vf", "palettegen=max_colors=256:stats_mode=diff",
                palette,
            ],
            check=True,
        )
        subprocess.run(
            [
                FFMPEG, "-y", "-loglevel", "error",
                "-framerate", str(FPS), "-i", pattern,
                "-i", palette,
                "-lavfi", "[0:v][1:v]paletteuse=dither=floyd_steinberg:diff_mode=rectangle",
                "-loop", "0",
                out_gif,
            ],
            check=True,
        )


def encode_webp(frames_dir: str, out_webp: str):
    pattern = os.path.join(frames_dir, "frame_%04d.png")
    subprocess.run(
        [
            FFMPEG, "-y", "-loglevel", "error",
            "-framerate", str(FPS), "-i", pattern,
            "-c:v", "libwebp_anim",
            "-lossless", "0", "-quality", "90", "-compression_level", "5",
            "-loop", "0",
            out_webp,
        ],
        check=True,
    )


def main():
    os.makedirs(EXPORTS_DIR, exist_ok=True)
    tmp_frames = tempfile.mkdtemp(prefix="ekhos_logo_frames_")
    tmp_tscn = os.path.join(ROOT, "tools", "_tmp_logo_export.tscn")
    try:
        create_temp_tscn(tmp_tscn)
        env = dict(os.environ)
        env["GODOT_MCP_DISABLE_SERVER"] = "1"
        env["LOGO_EXPORT_DIR"] = tmp_frames

        print("1/3 Rendering real Godot TitleLogo frames (115 frames @ 24fps)...", flush=True)
        res = subprocess.run(
            [GODOT, "--path", ROOT, "res://tools/_tmp_logo_export.tscn"],
            env=env,
            capture_output=True,
            text=True,
            timeout=120,
        )
        print(res.stdout.strip())
        if res.returncode != 0:
            print(res.stderr)
            raise RuntimeError(f"Godot exited with code {res.returncode}")

        print("2/3 Encoding transparent GIF, banner GIF, and full-alpha WebP...", flush=True)
        out_trans_gif = os.path.join(EXPORTS_DIR, "projekt_ekhos_logo_transparent.gif")
        out_banner_gif = os.path.join(EXPORTS_DIR, "projekt_ekhos_logo_banner.gif")
        out_trans_webp = os.path.join(EXPORTS_DIR, "projekt_ekhos_logo_transparent.webp")

        encode_gif(os.path.join(tmp_frames, "gif_alpha"), out_trans_gif, transparent=True)
        encode_gif(os.path.join(tmp_frames, "banner"), out_banner_gif, transparent=False)
        encode_webp(os.path.join(tmp_frames, "webp_alpha"), out_trans_webp)

        # Save 2 preview PNGs (mid-sheen frame 18) for quick visual verification
        shutil.copy2(os.path.join(tmp_frames, "gif_alpha", "frame_0018.png"), os.path.join(EXPORTS_DIR, "_preview_trans.png"))
        shutil.copy2(os.path.join(tmp_frames, "banner", "frame_0018.png"), os.path.join(EXPORTS_DIR, "_preview_banner.png"))

        print("3/3 Done! Outputs:")
        for p in (out_trans_gif, out_banner_gif, out_trans_webp):
            mb = os.path.getsize(p) / (1024.0 * 1024.0)
            print(f"  - {p} ({mb:.2f} MB)")
    finally:
        if os.path.exists(tmp_tscn):
            os.remove(tmp_tscn)
        if os.path.exists(tmp_frames):
            shutil.rmtree(tmp_frames, ignore_errors=True)


if __name__ == "__main__":
    main()
