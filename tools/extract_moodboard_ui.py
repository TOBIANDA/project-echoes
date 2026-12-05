import os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "moodboard", "ui")
SCRATCH = r"C:\Users\kuahs\.gemini\antigravity\brain\9a1b279a-d8f4-4d62-ae8c-508cba470e4f\scratch"

SHOTS = {
    "s62": r"C:\Users\kuahs\.gemini\antigravity\brain\70d008ef-320e-4c92-93e9-b989cecb2b39\browser_sandbox\screenshots\step_62_shot_1.png",
    "s36": r"C:\Users\kuahs\.gemini\antigravity\brain\70d008ef-320e-4c92-93e9-b989cecb2b39\browser_sandbox\screenshots\step_36_shot_1.png",
    "s51": r"C:\Users\kuahs\.gemini\antigravity\brain\70d008ef-320e-4c92-93e9-b989cecb2b39\browser_sandbox\screenshots\step_51_shot_1.png",
    "s57": r"C:\Users\kuahs\.gemini\antigravity\brain\70d008ef-320e-4c92-93e9-b989cecb2b39\browser_sandbox\screenshots\step_57_shot_1.png",
}

BG_COL = np.array([44, 31, 28], dtype=np.float32)


def key_dark_border_flood(rgba: np.ndarray, tol: float = 28.0, keep_largest: bool = True) -> np.ndarray:
    """Remove dark sheet background cleanly via edge flood-fill & optional largest-component filter."""
    rgb = rgba[:, :, :3].astype(np.float32)
    dist = np.sqrt(np.sum((rgb - BG_COL) ** 2, axis=2))
    bg_cand = dist < tol
    seed = np.zeros_like(bg_cand, dtype=bool)
    seed[0, :] = bg_cand[0, :]
    seed[-1, :] = bg_cand[-1, :]
    seed[:, 0] = bg_cand[:, 0]
    seed[:, -1] = bg_cand[:, -1]
    outside = ndimage.binary_propagation(seed, mask=bg_cand)
    fg = ~outside

    if keep_largest:
        lbl, n = ndimage.label(fg)
        if n > 1:
            sizes = np.bincount(lbl.ravel())
            sizes[0] = 0
            best = int(np.argmax(sizes))
            # Keep main component + anything > 8% of main component (e.g. tied tag/string)
            keep_ids = np.where(sizes >= sizes[best] * 0.08)[0]
            keep_mask = np.isin(lbl, keep_ids)
            outside = ~keep_mask

    edge = ndimage.binary_dilation(outside, iterations=1) & (~outside)
    alpha = np.where(outside, 0, 255).astype(np.uint8)
    edge_dist = np.clip((dist - 14.0) / 18.0, 0.25, 1.0)
    alpha = np.where(edge, (edge_dist * 255.0).astype(np.uint8), alpha)
    out = rgba.copy()
    out[:, :, 3] = alpha
    ys, xs = np.where(alpha > 8)
    if len(ys) > 0:
        out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return out


def clear_hole_flood(rgba: np.ndarray, seed_xy: tuple, tol: float = 34.0) -> np.ndarray:
    rgb = rgba[:, :, :3].astype(np.float32)
    dist = np.sqrt(np.sum((rgb - BG_COL) ** 2, axis=2))
    bg_cand = dist < tol
    sx, sy = seed_xy
    if 0 <= sy < rgba.shape[0] and 0 <= sx < rgba.shape[1] and bg_cand[sy, sx]:
        seed = np.zeros_like(bg_cand, dtype=bool)
        seed[sy, sx] = True
        hole = ndimage.binary_propagation(seed, mask=bg_cand)
        rgba[hole, 3] = 0
    return rgba


def fill_text_inpaint(arr: np.ndarray, rect: tuple, target_rgb: tuple, dist_thr: float = 28.0) -> None:
    """Only replace text pixels inside rect that differ from target_rgb by > dist_thr (preserves borders/edges!)."""
    x0, y0, x1, y1 = rect
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(arr.shape[1], x1), min(arr.shape[0], y1)
    sub = arr[y0:y1, x0:x1, :3].astype(np.float32)
    tgt = np.array(target_rgb, dtype=np.float32)
    mask = np.sqrt(np.sum((sub - tgt) ** 2, axis=2)) > dist_thr
    rng = np.random.default_rng(7)
    noise = rng.integers(-2, 3, size=sub.shape)
    filled = np.clip(tgt[None, None, :] + noise, 0, 255).astype(np.uint8)
    arr[y0:y1, x0:x1, :3] = np.where(mask[:, :, None], filled, arr[y0:y1, x0:x1, :3])


def clean_interior_watermarks(arr: np.ndarray, inset_box: tuple) -> None:
    """Suppress faint cool-grey semi-transparent diagonal watermarks inside flat paper interior only."""
    x0, y0, x1, y1 = inset_box
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(arr.shape[1], x1), min(arr.shape[0], y1)
    if x1 <= x0 or y1 <= y0:
        return
    sub = arr[y0:y1, x0:x1, :3].astype(np.float32)
    # Local 90th-percentile (maximum filter smoothed) recovers un-watermarked parchment tone
    smooth_hi = ndimage.percentile_filter(sub, percentile=88, size=(19, 19, 1))
    diff = np.mean(smooth_hi - sub, axis=2)
    # Only lift subtle watermarks (5..26 units darker than local paper), never dark outlines/details
    wm_mask = (diff > 4.5) & (diff < 28.0)
    rng = np.random.default_rng(11)
    noise = rng.integers(-2, 2, size=sub.shape).astype(np.float32)
    lifted = np.clip(smooth_hi + noise, 0, 255)
    arr[y0:y1, x0:x1, :3] = np.where(wm_mask[:, :, None], lifted.astype(np.uint8), arr[y0:y1, x0:x1, :3])


def crop_save(imgs: dict, shot_key: str, box: tuple, out_name: str, tol: float = 28.0,
              holes: list = None, clean_inpaints: list = None, wm_box: tuple = None, upscale: int = 1, keep_largest: bool = True) -> str:
    im = imgs[shot_key].crop(box).convert("RGBA")
    arr = np.array(im)
    if wm_box is not None:
        clean_interior_watermarks(arr, wm_box)
    if clean_inpaints:
        for rect, tgt_rgb, thr in clean_inpaints:
            fill_text_inpaint(arr, rect, tgt_rgb, thr)
    arr = key_dark_border_flood(arr, tol=tol, keep_largest=keep_largest)
    if holes:
        for hx, hy in holes:
            arr = clear_hole_flood(arr, (hx, hy), tol=tol + 6.0)
    res = Image.fromarray(arr, "RGBA")
    if upscale > 1:
        res = res.resize((res.width * upscale, res.height * upscale), Image.Resampling.LANCZOS)
    p = os.path.join(OUT_DIR, out_name)
    res.save(p)
    print(f"Saved {out_name}: {res.size}")
    return p


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(SCRATCH, exist_ok=True)
    imgs = {k: Image.open(v).convert("RGBA") for k, v in SHOTS.items()}
    saved = []

    # 1. Parchment scroll card + string-tied INFO tag (from s62)
    saved.append(crop_save(
        imgs, "s62", (270, 276, 514, 470), "scroll_card_tag.png", tol=27.0,
        clean_inpaints=[
            ((75, 10, 178, 28), (242, 224, 206), 24.0),
            ((154, 128, 205, 152), (240, 205, 172), 18.0),
        ],
        wm_box=(36, 40, 210, 145),
        upscale=3,
    ))

    # 2. Rolled 3D Parchment Scroll with red top ribbon (from s51)
    saved.append(crop_save(
        imgs, "s51", (465, 176, 718, 398), "rolled_scroll.png", tol=27.0,
        clean_inpaints=[
            ((55, 12, 176, 30), (192, 68, 60), 16.0),
        ],
        wm_box=(22, 42, 240, 196),
        upscale=2,
    ))

    # 3. Wood-framed Parchment Panel (from s51)
    saved.append(crop_save(
        imgs, "s51", (494, 55, 660, 178), "wood_frame_panel.png", tol=27.0,
        wm_box=(20, 18, 146, 104),
        upscale=2,
    ))

    # 4. Standalone Red Wax Seal (from s62)
    saved.append(crop_save(imgs, "s62", (512, 267, 570, 320), "wax_seal.png", tol=26.0, upscale=2))

    # 5. Blank Parchment Strip Banner (from s62)
    saved.append(crop_save(imgs, "s62", (582, 148, 760, 213), "parchment_banner.png", tol=26.0, upscale=2))

    # 6. Square Blank Parchment Card (from s62 cleanly framed!)
    saved.append(crop_save(imgs, "s62", (503, 366, 604, 466), "square_parchment.png", tol=26.0, upscale=3))

    # 7. Weathered Wooden Plank Beam (from s62)
    saved.append(crop_save(imgs, "s62", (814, 353, 1020, 384), "wood_plank_beam.png", tol=24.0, upscale=2))

    # 8. Small Wooden Arrows, Red X Close, & Gold ? Help (from s62)
    saved.append(crop_save(imgs, "s62", (931, 163, 964, 203), "arrow_left.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s62", (963, 163, 996, 203), "arrow_right.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s62", (664, 51, 706, 87), "btn_wood_close.png", tol=26.0, upscale=2))
    saved.append(crop_save(
        imgs, "s62", (664, 82, 706, 118), "btn_wood_help.png", tol=30.0,
        upscale=2,
    ))

    # 9. Colored Beveled Ribbon Banners (from s57, cropped tightly with no neighbor bleed)
    saved.append(crop_save(imgs, "s57", (750, 72, 859, 111), "ribbon_red.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s57", (750, 114, 859, 156), "ribbon_teal.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s57", (750, 158, 859, 202), "ribbon_olive.png", tol=26.0, upscale=2))

    # 10. 5 Colorful Hanging Pennant Flags (from s57, crop tighter around gold pennant so no envato!)
    saved.append(crop_save(imgs, "s57", (766, 303, 842, 398), "pennant_purple.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s57", (854, 302, 930, 397), "pennant_teal.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s57", (766, 412, 842, 508), "pennant_olive.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s57", (849, 413, 926, 508), "pennant_red.png", tol=26.0, upscale=2))
    saved.append(crop_save(imgs, "s57", (814, 521, 896, 608), "pennant_gold.png", tol=26.0, upscale=2))

    # 11. Hexagonal Milestone Medallions (from s62)
    for box, fn in [
        ((741, 109, 791, 155), "hex_brown.png"),
        ((790, 109, 840, 155), "hex_red.png"),
        ((839, 109, 890, 155), "hex_olive.png"),
        ((891, 109, 941, 155), "hex_slate.png"),
        ((944, 109, 1002, 160), "hex_blue.png"),
    ]:
        saved.append(crop_save(imgs, "s62", box, fn, tol=28.0, upscale=2))

    # 12. Dark-bordered Inventory Slot (from s62)
    saved.append(crop_save(imgs, "s62", (737, 52, 782, 102), "slot_wood.png", tol=24.0, upscale=2))

    # 13. Dotted Map Route Strip (from s57 bottom-left, zero boxed artifacts)
    saved.append(crop_save(
        imgs, "s57", (152, 449, 453, 608), "map_route_strip.png", tol=28.0,
        upscale=2,
    ))

    cols = 5
    cell_w, cell_h = 240, 180
    rows = (len(saved) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell_w, rows * cell_h), (48, 52, 58, 255))
    draw = ImageDraw.Draw(sheet)
    for idx, p in enumerate(saved):
        r, c = divmod(idx, cols)
        x0, y0 = c * cell_w, r * cell_h
        sp = Image.open(p).convert("RGBA")
        scale = min((cell_w - 20) / max(1, sp.width), (cell_h - 36) / max(1, sp.height))
        nw, nh = max(1, int(sp.width * scale)), max(1, int(sp.height * scale))
        sp_r = sp.resize((nw, nh), Image.Resampling.LANCZOS)
        sheet.alpha_composite(sp_r, (x0 + (cell_w - nw) // 2, y0 + 8 + (cell_h - 36 - nh) // 2))
        draw.text((x0 + 8, y0 + cell_h - 22), os.path.basename(p), fill=(240, 235, 220, 255))
    prev_p = os.path.join(SCRATCH, "moodboard_preview.png")
    sheet.save(prev_p)
    print("Contact sheet written:", prev_p)


if __name__ == "__main__":
    main()
