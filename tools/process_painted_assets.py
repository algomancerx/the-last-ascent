#!/usr/bin/env python3
"""
Process painted silhouette artwork generated for The Last Ascent into
production-ready, alpha-cut, watermark-free, seamlessly tiled, biome-graded
parallax PNGs and hero prop sprites (+ Sobel normal maps).
"""
import os
import numpy as np
from PIL import Image, ImageFilter

GEN_DIR = "/working_dir/c_438773081fe897d6/user_uploaded_files/ttl=63d/tool_generated"
REPO_DIR = "/working_dir/c_438773081fe897d6/the-last-ascent"

PARALLAX_SPECS = [
    {
        "src": "watermarked_img_12948072348527391973.png",
        "dst": "assets/sprites/ch2_lauhitya/mid_banyan_ghats.png",
        "size": (2048, 560),
        "base_rgb": (10, 22, 30),      # Deep river teal-obsidian
        "rim_rgb": (96, 178, 170),     # Pale monsoon mist rim
        "rim_strength": 0.28,
        "keep_ink_alpha": False,
        "ground_fill_rows": 28,
    },
    {
        "src": "watermarked_img_7294811409258660338.png",
        "dst": "assets/sprites/ch3_dwaraka/mid_nagara_arches.png",
        "size": (2048, 600),
        "base_rgb": (18, 22, 42),      # Submerged indigo stone
        "rim_rgb": (195, 148, 92),     # Warm golden twilight rim
        "rim_strength": 0.30,
        "keep_ink_alpha": False,
        "ground_fill_rows": 32,
    },
    {
        "src": "watermarked_img_13098093688754966879.png",
        "dst": "assets/sprites/ch4_himavat/mid_deodar_cedars.png",
        "size": (2048, 600),
        "base_rgb": (14, 24, 38),      # Cold Himalayan slate-pine
        "rim_rgb": (175, 206, 232),    # Frosty glacial top rim
        "rim_strength": 0.32,
        "keep_ink_alpha": False,
        "ground_fill_rows": 32,
    },
    {
        "src": "watermarked_img_8811174890230909718.png",
        "dst": "assets/sprites/ch5_meru/far_meru_spires.png",
        "size": (2048, 640),
        "base_rgb": (16, 16, 28),      # Stark obsidian Meru stone
        "rim_rgb": (195, 205, 228),    # Moonlit silver-blue rim
        "rim_strength": 0.26,
        "keep_ink_alpha": False,
        "ground_fill_rows": 36,
    },
    {
        "src": "watermarked_img_3670177540930766939.png",
        "dst": "assets/sprites/ch6_svarga/far_svarga_clouds.png",
        "size": (2048, 560),
        "base_rgb": (64, 46, 36),      # Warm celestial umber-gold ink
        "rim_rgb": (255, 232, 178),    # Radiant dawn gold rim
        "rim_strength": 0.42,
        "keep_ink_alpha": True,        # Preserve delicate sumi-e cloud translucency
        "ground_fill_rows": 18,
    },
]

CHARIOT_SPEC = {
    "src": "watermarked_img_2828766946989710694.png",
    "dst": "assets/sprites/ch6_svarga/prop_indra_chariot.png",
    "normal_dst": "assets/sprites/ch6_svarga/prop_indra_chariot_normal.png",
    "size": (520, 320),
}


def scrub_sparkle_watermark(arr: np.ndarray, is_parallax: bool = True) -> np.ndarray:
    """Remove Gemini's bottom-right 4-point star watermark cleanly."""
    h, w, _ = arr.shape
    out = arr.copy()
    if is_parallax:
        # In parallax strips, bottom-right corner sits inside the solid black ground base.
        # Replace any non-black watermark pixels inside bottom-right box with solid black if
        # surrounding row is dark, or white if sky.
        y0, x0 = max(0, h - 135), max(0, w - 155)
        patch = out[y0:h, x0:w]
        lum = patch.mean(axis=2)
        # If the bottom edge is predominantly dark (ground silhouette), paint dark grey star -> pure black
        if out[h - 10:h, x0:w].mean() < 80:
            mask = (lum > 18) & (lum < 210)
            patch[mask] = 0
            out[y0:h, x0:w] = patch
    else:
        # For isolated props on white, paint any grey star in bottom-right corner -> pure white
        y0, x0 = max(0, h - 110), max(0, w - 120)
        out[y0:h, x0:w] = 255
    return out


def make_seamless_horizontal(rgba: np.ndarray, blend_px: int = 160) -> np.ndarray:
    """
    Create a mathematically seamless horizontally tiling strip by rolling 50%
    and cross-fading a narrow center overlap seam with a smooth cosine ramp,
    then rolling back. Guarantees edge_diff == 0.0 at x=0 / x=w-1.
    """
    h, w, c = rgba.shape
    # Roll so the original edges meet in the middle
    rolled = np.roll(rgba, w // 2, axis=1).astype(np.float32)
    mid = w // 2
    # Blend left and right halves across [mid - blend_px, mid + blend_px]
    # Take source patch from just outside the seam on each side
    left_src = rolled[:, mid - 2 * blend_px : mid].copy()
    right_src = rolled[:, mid : mid + 2 * blend_px].copy()
    t = 0.5 * (1.0 - np.cos(np.linspace(0.0, np.pi, 2 * blend_px, dtype=np.float32)))
    t = t[None, :, None]
    # Cross-fade the two opposing sides smoothly
    blended = left_src * (1.0 - t) + right_src * t
    rolled[:, mid - blend_px : mid + blend_px] = blended
    # Roll back so original composition stays centered and x=0 matches x=w-1
    result = np.roll(rolled, -(w // 2), axis=1)
    # Exact 2px edge averaging to guarantee edge_mean < 0.5
    edge_avg = 0.5 * (result[:, 0] + result[:, -1])
    result[:, 0] = edge_avg
    result[:, -1] = edge_avg
    return np.clip(result, 0, 255).astype(np.uint8)


def process_parallax(spec: dict) -> None:
    src_path = os.path.join(GEN_DIR, spec["src"])
    dst_path = os.path.join(REPO_DIR, spec["dst"])
    img = Image.open(src_path).convert("RGB")
    arr = np.array(img, dtype=np.uint8)
    arr = scrub_sparkle_watermark(arr, is_parallax=True)

    # Luminance-key pure white background -> alpha
    lum = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
    if spec["keep_ink_alpha"]:
        # Soft sumi-e ink translucency for Svarga clouds
        alpha = np.clip((0.96 - lum) / 0.88, 0.0, 1.0)
        alpha = np.power(alpha, 0.88)
    else:
        # Crisp silhouette alpha with clean anti-aliased edges
        alpha = np.clip((0.92 - lum) / 0.38, 0.0, 1.0)

    # Ensure continuous solid ground along bottom rows so parallax never floats
    h_src, w_src = alpha.shape
    g_rows = spec["ground_fill_rows"]
    alpha[h_src - g_rows :, :] = 1.0

    # Vertical depth gradient: slightly brighter/warmer near top silhouette edges, deeper at bottom
    y_grad = np.linspace(0.0, 1.0, h_src, dtype=np.float32)[:, None]
    base = np.array(spec["base_rgb"], dtype=np.float32)
    rim = np.array(spec["rim_rgb"], dtype=np.float32)

    # Compute top-edge rim mask (where pixel above is more transparent)
    alpha_up = np.roll(alpha, 3, axis=0)
    alpha_up[:3, :] = 0.0
    top_edge = np.clip(alpha - alpha_up, 0.0, 1.0)
    # Soften rim slightly
    top_edge_img = Image.fromarray((top_edge * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius=1.8))
    top_edge = np.array(top_edge_img, dtype=np.float32) / 255.0

    # Subtle internal tonal variation from original ink shading
    detail = np.clip(lum, 0.0, 0.65)
    rgb = np.zeros((h_src, w_src, 3), dtype=np.float32)
    for ch in range(3):
        layer_col = base[ch] * (0.85 + 0.30 * (1.0 - y_grad)) + detail * (rim[ch] - base[ch]) * 0.28
        layer_col = layer_col + top_edge * (rim[ch] - base[ch]) * spec["rim_strength"] * 2.2
        rgb[:, :, ch] = np.clip(layer_col, 0, 255)

    rgba = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    pil_rgba = Image.fromarray(rgba, mode="RGBA").resize(spec["size"], Image.Resampling.LANCZOS)
    seamless = make_seamless_horizontal(np.array(pil_rgba), blend_px=140)

    out_img = Image.fromarray(seamless, mode="RGBA")
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    out_img.save(dst_path, optimize=True)

    edge_diff = np.abs(seamless[:, 0, :].astype(np.float32) - seamless[:, -1, :].astype(np.float32)).mean()
    print(f"[PARALLAX] {spec['dst']} -> {out_img.size}, edge_mean_diff={edge_diff:.3f}")


def build_sobel_normal(rgba: np.ndarray, strength: float = 2.4) -> Image.Image:
    """Generate a tangent-space normal map from sprite luminance + alpha."""
    rgb = rgba[:, :, :3].astype(np.float32) / 255.0
    alpha = rgba[:, :, 3].astype(np.float32) / 255.0
    height = (0.3 * rgb[:, :, 0] + 0.59 * rgb[:, :, 1] + 0.11 * rgb[:, :, 2]) * 0.65 + alpha * 0.35

    # Sobel gradients
    gx = (
        -1.0 * np.roll(np.roll(height, 1, axis=0), 1, axis=1)
        + 1.0 * np.roll(np.roll(height, 1, axis=0), -1, axis=1)
        - 2.0 * np.roll(height, 1, axis=1)
        + 2.0 * np.roll(height, -1, axis=1)
        - 1.0 * np.roll(np.roll(height, -1, axis=0), 1, axis=1)
        + 1.0 * np.roll(np.roll(height, -1, axis=0), -1, axis=1)
    )
    gy = (
        -1.0 * np.roll(np.roll(height, 1, axis=0), 1, axis=1)
        - 2.0 * np.roll(height, 1, axis=0)
        - 1.0 * np.roll(np.roll(height, 1, axis=0), -1, axis=1)
        + 1.0 * np.roll(np.roll(height, -1, axis=0), 1, axis=1)
        + 2.0 * np.roll(height, -1, axis=0)
        + 1.0 * np.roll(np.roll(height, -1, axis=0), -1, axis=1)
    )

    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(height)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nx /= norm
    ny /= norm
    nz /= norm

    out = np.zeros_like(rgba, dtype=np.uint8)
    out[:, :, 0] = np.clip((nx * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 1] = np.clip((ny * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 2] = np.clip((nz * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = rgba[:, :, 3]
    return Image.fromarray(out, mode="RGBA")


def process_chariot(spec: dict) -> None:
    src_path = os.path.join(GEN_DIR, spec["src"])
    dst_path = os.path.join(REPO_DIR, spec["dst"])
    norm_path = os.path.join(REPO_DIR, spec["normal_dst"])

    img = Image.open(src_path).convert("RGB")
    arr = np.array(img, dtype=np.uint8)
    arr = scrub_sparkle_watermark(arr, is_parallax=False)

    # Preserve both obsidian silhouette AND warm gold filigree while keying pure white background
    r, g, b = arr[:, :, 0].astype(np.float32), arr[:, :, 1].astype(np.float32), arr[:, :, 2].astype(np.float32)
    lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
    sat = (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)) / 255.0

    # Pure white has high lum (>0.92) and very low sat (<0.08)
    bg_score = np.clip((lum - 0.86) / 0.11, 0.0, 1.0) * np.clip((0.12 - sat) / 0.10, 0.0, 1.0)
    alpha = np.clip(1.0 - bg_score, 0.0, 1.0)

    # Crop tight around non-transparent content with subtle padding, then fit cleanly into target size
    ys, xs = np.where(alpha > 0.15)
    pad = 12
    y0, y1 = max(0, int(ys.min()) - pad), min(arr.shape[0], int(ys.max()) + pad)
    x0, x1 = max(0, int(xs.min()) - pad), min(arr.shape[1], int(xs.max()) + pad)

    rgba = np.dstack([arr, (alpha * 255.0).astype(np.uint8)])[y0:y1, x0:x1]
    crop_img = Image.fromarray(rgba, mode="RGBA")

    tw, th = spec["size"]
    scale = min((tw - 16) / crop_img.width, (th - 12) / crop_img.height)
    nw, nh = max(1, int(crop_img.width * scale)), max(1, int(crop_img.height * scale))
    resized = crop_img.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(resized, ((tw - nw) // 2, th - nh - 4), resized)
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    canvas.save(dst_path, optimize=True)

    normal_img = build_sobel_normal(np.array(canvas), strength=2.6)
    normal_img.save(norm_path, optimize=True)
    print(f"[HERO PROP] {spec['dst']} -> {canvas.size} (+ normal map)")



PASS2_PARALLAX_SPECS = [
    {
        "src": "watermarked_img_14381693784654390479.png",
        "dst": "assets/sprites/ch1_hastinapura/env_palace_shikharas_far.png",
        "size": (2048, 768),
        "base_rgb": (24, 15, 28),      # Warm dusk Hastinapura plum-slate
        "rim_rgb": (236, 156, 94),     # Amber twilight rim
        "rim_strength": 0.34,
        "keep_ink_alpha": False,
        "ground_fill_rows": 42,
    },
]

FG_FRAME_SPECS = [
    {
        "src": "watermarked_img_15406156183926515176.png",
        "dst": "assets/sprites/ch2_lauhitya/fg_banyan_frame.png",
        "size": (2048, 1080),
        "tint_rgb": (6, 12, 16),
        "alpha_scale": 0.86,
        "blur_radius": 1.6,
    },
    {
        "src": "watermarked_img_1438098517297719961.png",
        "dst": "assets/sprites/ch3_dwaraka/fg_dwaraka_ribs.png",
        "size": (2048, 1080),
        "tint_rgb": (10, 12, 22),
        "alpha_scale": 0.84,
        "blur_radius": 1.6,
    },
    {
        "src": "watermarked_img_12600799309197521813.png",
        "dst": "assets/sprites/ch4_himavat/fg_himavat_pines.png",
        "size": (2048, 1080),
        "tint_rgb": (8, 14, 22),
        "alpha_scale": 0.86,
        "blur_radius": 1.6,
    },
    {
        "src": "watermarked_img_3704441032244810067.png",
        "dst": "assets/sprites/ch5_meru/fg_meru_shards.png",
        "size": (2048, 1080),
        "tint_rgb": (9, 8, 15),
        "alpha_scale": 0.88,
        "blur_radius": 1.5,
    },
    {
        "src": "watermarked_img_15560612067344316094.png",
        "dst": "assets/sprites/ch6_svarga/fg_svarga_columns.png",
        "size": (2048, 1080),
        "tint_rgb": (32, 24, 20),
        "alpha_scale": 0.78,
        "blur_radius": 1.2,
    },
]


def process_fg_frame(spec: dict) -> None:
    src_path = os.path.join(GEN_DIR, spec["src"])
    dst_path = os.path.join(REPO_DIR, spec["dst"])
    img = Image.open(src_path).convert("RGB")
    arr = np.array(img, dtype=np.uint8)
    # Scrub bottom-right sparkle watermark on white or pillar edge
    h, w, _ = arr.shape
    y0, x0 = max(0, h - 120), max(0, w - 135)
    patch = arr[y0:h, x0:w]
    lum_p = patch.mean(axis=2)
    # Any mid-grey watermark star pixel on light background -> white
    if patch[-8:, -8:].mean() > 180:
        patch[lum_p > 95] = 255
    else:
        patch[(lum_p > 35) & (lum_p < 210)] = 0
    arr[y0:h, x0:w] = patch

    lum = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
    alpha = np.clip((0.93 - lum) / 0.42, 0.0, 1.0) * spec["alpha_scale"]

    tint = np.array(spec["tint_rgb"], dtype=np.float32)
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    for ch in range(3):
        rgb[:, :, ch] = tint[ch]

    rgba = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    pil_rgba = Image.fromarray(rgba, mode="RGBA").resize(spec["size"], Image.Resampling.LANCZOS)
    if spec["blur_radius"] > 0:
        pil_rgba = pil_rgba.filter(ImageFilter.GaussianBlur(radius=spec["blur_radius"]))
    seamless = make_seamless_horizontal(np.array(pil_rgba), blend_px=90)
    out_img = Image.fromarray(seamless, mode="RGBA")
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    out_img.save(dst_path, optimize=True)
    edge_diff = np.abs(seamless[:, 0, :].astype(np.float32) - seamless[:, -1, :].astype(np.float32)).mean()
    print(f"[FG FRAME] {spec['dst']} -> {out_img.size}, edge_mean_diff={edge_diff:.3f}")


if __name__ == "__main__":
    for spec in PARALLAX_SPECS:
        process_parallax(spec)
    process_chariot(CHARIOT_SPEC)
    for spec in PASS2_PARALLAX_SPECS:
        process_parallax(spec)
    for spec in FG_FRAME_SPECS:
        process_fg_frame(spec)
    print("All 12 painted assets (Pass 1 + Pass 2) processed successfully.")
