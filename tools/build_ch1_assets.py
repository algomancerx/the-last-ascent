#!/usr/bin/env python3
"""
High-craft 2x supersampled procedural silhouette & 2D normal-map asset generator (v2 refined)
for The Last Ascent - Chapter 1: Hastinapura (The Quiet Departure).
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, sobel, gaussian_filter

REPO = Path("/working_dir/c_438773081fe897d6/the-last-ascent")
CH1_DIR = REPO / "assets/sprites/ch1_hastinapura"
PROP_DIR = REPO / "assets/sprites/props"
CHAR_DIR = REPO / "assets/sprites/chars"
FX_DIR = REPO / "assets/sprites/fx"
AUDIT_PATH = Path("/working_dir/c_438773081fe897d6/artifacts/file_generation/ttl=63d/intermediate/ch1_asset_audit.png")

for d in (CH1_DIR, PROP_DIR, CHAR_DIR, FX_DIR, AUDIT_PATH.parent):
    d.mkdir(parents=True, exist_ok=True)


def tileable_noise(w: int, h: int, seed: int = 1, octaves: int = 4) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 1.0
    total = 0.0
    for o in range(octaves):
        gw = max(4, w // (2 ** (octaves - o + 2)))
        gh = max(4, h // (2 ** (octaves - o + 2)))
        grid = rng.random((gh, gw), dtype=np.float32)
        pil = Image.fromarray((grid * 255).astype(np.uint8), "L").resize((w, h), Image.Resampling.BICUBIC)
        acc += (np.array(pil, dtype=np.float32) / 255.0) * amp
        total += amp
        amp *= 0.52
    acc /= total
    return np.clip(acc, 0.0, 1.0)


def chip_polyline(pts, jitter: float = 3.5, step: float = 10.0, seed: int = 7):
    rng = np.random.default_rng(seed)
    out = []
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        dist = math.hypot(x1 - x0, y1 - y0)
        segs = max(1, int(dist / step))
        nx = -(y1 - y0) / (dist + 1e-6)
        ny = (x1 - x0) / (dist + 1e-6)
        for s in range(segs):
            t = s / segs
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            if s > 0 and jitter > 0.0:
                disp = (rng.random() - 0.5) * 2.0 * jitter
                px += nx * disp
                py += ny * disp
            out.append((px, py))
    return out


def finalize_silhouette(
    mask_2x: Image.Image,
    base_rgb: tuple,
    out_path: Path,
    blur_radius: float = 0.0,
    grain_amt: float = 8.0,
    rim_rgb: tuple = None,
    bake_normal: bool = False,
    rim_px: float = 10.0,
    seed: int = 11,
):
    w = mask_2x.width // 2
    h = mask_2x.height // 2
    mask = mask_2x.resize((w, h), Image.Resampling.LANCZOS)
    a = np.array(mask, dtype=np.float32) / 255.0

    noise = tileable_noise(w, h, seed=seed, octaves=3) - 0.5
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    for c in range(3):
        rgb[:, :, c] = np.clip(base_rgb[c] + noise * grain_amt, 0, 255)

    if rim_rgb is not None:
        dist = distance_transform_edt(a > 0.35)
        edge = np.clip(1.0 - dist / 4.2, 0.0, 1.0)
        dy = sobel(dist, axis=0)
        top_facing = np.clip(-dy * 0.45, 0.0, 1.0) * edge
        for c in range(3):
            rgb[:, :, c] = rgb[:, :, c] * (1.0 - top_facing * 0.52) + rim_rgb[c] * (top_facing * 0.52)

    rgba = np.concatenate([rgb, (a * 255.0)[..., None]], axis=-1)
    img = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
    if blur_radius > 0.0:
        img = img.filter(ImageFilter.GaussianBlur(radius=blur_radius))
    img.save(out_path, optimize=True)

    if bake_normal:
        a_bin = (np.array(img)[:, :, 3] > 64).astype(np.float32)
        dist = distance_transform_edt(a_bin)
        height = np.clip(dist / rim_px, 0.0, 1.0)
        height = height * height * (3.0 - 2.0 * height)
        height = np.clip(height + noise * 0.06, 0.0, 1.0)
        dx = sobel(height, axis=1) * 1.45
        dy = sobel(height, axis=0) * 1.45
        dz = np.ones_like(height)
        norm = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-6
        n_rgb = np.stack(
            [
                (-dx / norm * 0.5 + 0.5),
                (dy / norm * 0.5 + 0.5),
                (dz / norm * 0.5 + 0.5),
            ],
            axis=-1,
        )
        n_rgba = np.concatenate([n_rgb * 255.0, np.array(img)[:, :, 3:4]], axis=-1)
        normal_path = out_path.with_name(out_path.stem + "_normal.png")
        Image.fromarray(np.clip(n_rgba, 0, 255).astype(np.uint8), "RGBA").save(normal_path, optimize=True)
    return img


def draw_nagara_shikhara(draw: ImageDraw.ImageDraw, cx: float, base_y: float, w: float, h: float, seed: int):
    pts_left, pts_right = [], []
    steps = 18
    for i in range(steps + 1):
        t = i / steps
        y = base_y - h * 0.78 * t
        hw = (w * 0.5) * (1.0 - 0.62 * (t ** 1.65))
        step_notch = 4.5 if (i % 3 == 1 and i > 1) else 0.0
        pts_left.append((cx - hw - step_notch, y))
        pts_right.append((cx + hw + step_notch, y))
    draw.polygon(chip_polyline(pts_left + list(reversed(pts_right)), jitter=2.0, step=14, seed=seed), fill=255)

    top_y = base_y - h * 0.78
    neck_w = w * 0.16
    draw.rectangle([cx - neck_w, top_y - h * 0.05, cx + neck_w, top_y + 4], fill=255)
    am_w, am_h = w * 0.25, h * 0.065
    draw.ellipse([cx - am_w, top_y - h * 0.05 - am_h, cx + am_w, top_y - h * 0.05 + 4], fill=255)
    kal_y = top_y - h * 0.05 - am_h
    draw.polygon([(cx - w * 0.08, kal_y + 2), (cx, kal_y - h * 0.11), (cx + w * 0.08, kal_y + 2)], fill=255)
    for side in (-1, 1):
        sx = cx + side * w * 0.42
        draw.polygon(
            [
                (sx - w * 0.16, base_y), (sx - w * 0.11, base_y - h * 0.38),
                (sx, base_y - h * 0.48), (sx + w * 0.11, base_y - h * 0.38), (sx + w * 0.16, base_y),
            ],
            fill=255,
        )


def build_palace_skyline():
    W, H = 4096, 1536
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    base_y = H - 220

    ridge = [(0, H), (0, base_y + 30)]
    for x in range(0, W + 64, 64):
        y = base_y + 25 + int(22 * math.sin(x * 2 * math.pi / W * 2.0) + 12 * math.cos(x * 2 * math.pi / W * 5.0))
        ridge.append((x, y))
    ridge.append((W, H))
    d.polygon(ridge, fill=255)

    for cx, tw, th, sd in [
        (420, 320, 680, 1), (760, 220, 480, 2), (1450, 380, 860, 3),
        (1780, 250, 540, 4), (2560, 340, 760, 5), (2920, 240, 520, 6), (3600, 310, 640, 7),
    ]:
        draw_nagara_shikhara(d, cx, base_y + 20, tw, th, sd)

    for bx in (1000, 2060, 3180):
        d.rectangle([bx, base_y - 210, bx + 320, base_y + 40], fill=255)
        for mx in range(bx, bx + 320, 40):
            d.rectangle([mx + 6, base_y - 235, mx + 26, base_y - 208], fill=255)
        for wx in range(bx + 36, bx + 270, 78):
            d.rectangle([wx, base_y - 125, wx + 36, base_y - 45], fill=0)
            d.pieslice([wx, base_y - 145, wx + 36, base_y - 105], 180, 360, fill=0)

    finalize_silhouette(mask, (38, 33, 63), CH1_DIR / "env_palace_shikharas_far.png", blur_radius=1.6, grain_amt=6.0, rim_rgb=(98, 66, 86), seed=21)


def build_mid_pillars_and_banyan():
    W, H = 3072, 1536
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    base_y = H - 40

    def draw_carved_pillar(cx, pw, ph, broken_top=False, sd=1):
        d.polygon(chip_polyline([(cx - pw * 0.85, base_y), (cx - pw * 0.72, base_y - 70), (cx + pw * 0.72, base_y - 70), (cx + pw * 0.85, base_y)], 3.0, 12, sd), fill=255)
        top_y = base_y - ph
        shaft = [(cx - pw * 0.45, base_y - 68), (cx - pw * 0.42, top_y + 90)]
        if broken_top:
            shaft += [(cx - pw * 0.15, top_y + 20), (cx + pw * 0.18, top_y + 65), (cx + pw * 0.42, top_y + 115)]
        else:
            shaft += [(cx - pw * 0.78, top_y + 55), (cx - pw * 0.85, top_y), (cx + pw * 0.85, top_y), (cx + pw * 0.78, top_y + 55), (cx + pw * 0.42, top_y + 90)]
        shaft += [(cx + pw * 0.45, base_y - 68)]
        d.polygon(chip_polyline(shaft, 4.0, 14, sd + 10), fill=255)
        for frac in (0.35, 0.65):
            by = base_y - ph * frac
            d.rectangle([cx - pw * 0.56, by - 16, cx + pw * 0.56, by + 16], fill=255)

    draw_carved_pillar(420, 150, 1180, False, 31)
    draw_carved_pillar(1100, 145, 860, True, 32)
    draw_carved_pillar(1960, 145, 1080, False, 33)
    draw_carved_pillar(2620, 145, 1080, False, 34)
    d.polygon(chip_polyline([(1840, base_y - 1080), (2740, base_y - 1080), (2720, base_y - 910), (1860, base_y - 910)], 5.0, 16, 35), fill=255)
    d.pieslice([2040, base_y - 960, 2540, base_y - 540], 180, 360, fill=0)

    finalize_silhouette(mask, (58, 41, 55), CH1_DIR / "env_sandstone_pillars_mid.png", blur_radius=0.8, grain_amt=10.0, rim_rgb=(118, 72, 62), seed=36)

    W2, H2 = 2560, 1536
    bmask = Image.new("L", (W2, H2), 0)
    bd = ImageDraw.Draw(bmask)
    rng = np.random.default_rng(77)

    def draw_branch(x0, y0, angle, length, width, depth):
        if depth <= 0 or length < 18:
            for _ in range(14):
                ox, oy = x0 + rng.uniform(-75, 75), y0 + rng.uniform(-55, 45)
                rx, ry = rng.uniform(22, 58), rng.uniform(14, 38)
                bd.ellipse([ox - rx, oy - ry, ox + rx, oy + ry], fill=255)
            return
        x1, y1 = x0 + math.cos(angle) * length, y0 + math.sin(angle) * length
        nx, ny = -math.sin(angle), math.cos(angle)
        poly = [
            (x0 + nx * width * 0.5, y0 + ny * width * 0.5),
            (x0 - nx * width * 0.5, y0 - ny * width * 0.5),
            (x1 - nx * width * 0.34, y1 - ny * width * 0.34),
            (x1 + nx * width * 0.34, y1 + ny * width * 0.34),
        ]
        bd.polygon(chip_polyline(poly, jitter=3.0, step=16, seed=int(abs(x1 + y1))), fill=255)
        if depth in (2, 3) and abs(angle + math.pi / 2) > 0.35:
            rx, ry = (x0 + x1) * 0.5, (y0 + y1) * 0.5
            r_len = rng.uniform(240, 560)
            pts, cur_x = [(rx, ry)], rx
            for step_y in range(30, int(r_len), 30):
                cur_x += rng.uniform(-7, 7)
                pts.append((cur_x, ry + step_y))
            bd.line(pts, fill=255, width=int(rng.uniform(8, 18)))
        spread = rng.uniform(0.32, 0.55)
        draw_branch(x1, y1, angle - spread, length * rng.uniform(0.72, 0.84), width * 0.68, depth - 1)
        draw_branch(x1, y1, angle + spread, length * rng.uniform(0.72, 0.84), width * 0.68, depth - 1)
        if depth >= 3:
            draw_branch(x1, y1, angle + rng.uniform(-0.15, 0.15), length * 0.65, width * 0.55, depth - 2)

    bd.polygon(chip_polyline([(1080, H2), (1180, H2 - 360), (1380, H2 - 360), (1490, H2)], 6.0, 18, 81), fill=255)
    draw_branch(1280, H2 - 330, -math.pi / 2 - 0.35, 340, 125, 4)
    draw_branch(1280, H2 - 330, -math.pi / 2 + 0.35, 340, 125, 4)
    finalize_silhouette(bmask, (50, 36, 49), CH1_DIR / "env_banyan_mid.png", blur_radius=0.9, grain_amt=9.0, rim_rgb=(108, 66, 56), seed=82)


def build_playable_archway_and_fg_vines():
    # 1. Eastern Boundary Gate Archway
    W, H = 1536, 1408
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    rng = np.random.default_rng(105)
    d.polygon(chip_polyline([(190, H), (220, 420), (470, 420), (500, H)], 7.0, 18, 101), fill=255)
    d.polygon(chip_polyline([(1036, H), (1066, 420), (1316, 420), (1346, H)], 7.0, 18, 102), fill=255)
    d.polygon(chip_polyline([(100, 440), (150, 260), (768, 185), (1386, 260), (1436, 440), (1310, 480), (226, 480)], 8.0, 18, 103), fill=255)
    d.rectangle([485, 560, 1051, H], fill=0)
    d.pieslice([485, 410, 1051, 760], 180, 360, fill=0)
    for _ in range(95):
        cx, cy = rng.uniform(120, W - 120), rng.uniform(70, 340)
        rx, ry = rng.uniform(45, 115), rng.uniform(28, 72)
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=255)
    for vx in (310, 440, 560, 975, 1110, 1240):
        pts, cur = [(vx, 320)], vx
        for sy in range(25, int(rng.uniform(260, 580)), 25):
            cur += rng.uniform(-8, 8)
            pts.append((cur, 320 + sy))
        d.line(pts, fill=255, width=int(rng.uniform(10, 20)))
    finalize_silhouette(mask, (26, 20, 29), CH1_DIR / "env_eastern_archway.png", grain_amt=12.0, rim_rgb=(152, 92, 62), bake_normal=True, rim_px=12.0, seed=106)

    # 2. L4_FORE Delicate, airy pre-blurred hanging vines (leaves 80% of twilight sky open!)
    WF, HF = 2048, 1536
    fmask = Image.new("L", (WF, HF), 0)
    fd = ImageDraw.Draw(fmask)
    rng2 = np.random.default_rng(209)
    # Only sparse corner clusters (left & right thirds) so center sky breathes
    for cluster_x in (180, 420, 1680, 1920):
        for _ in range(10):
            cx = cluster_x + rng2.uniform(-160, 160)
            cy = rng2.uniform(-30, 85)
            fd.ellipse([cx - 75, cy - 34, cx + 75, cy + 44], fill=255)
    for vx, vlen in [(150, 520), (340, 340), (1640, 380), (1860, 600)]:
        pts, cur = [(vx, 0)], vx
        for sy in range(24, vlen, 24):
            cur += rng2.uniform(-8, 8)
            pts.append((cur, sy))
        fd.line(pts, fill=255, width=10)
        for px, py in pts[4::4]:
            fd.ellipse([px - 18, py - 7, px + 18, py + 7], fill=255)
    finalize_silhouette(fmask, (11, 8, 16), CH1_DIR / "env_fg_vines_blur.png", blur_radius=7.5, grain_amt=2.0, seed=210)

    # 3. Playable Weathered Sandstone Surface Cap Tile (1024x192 final — organic bevels & grass tufts, zero harsh black triangles)
    WT, HT = 2048, 384
    tmask = Image.new("L", (WT, HT), 0)
    td = ImageDraw.Draw(tmask)
    rng3 = np.random.default_rng(218)
    top_edge = []
    for x in range(0, WT + 16, 16):
        y = 38 + int(5 * math.sin(x * 2 * math.pi / WT * 2.0) + 3 * math.cos(x * 2 * math.pi / WT * 5.0) + rng3.uniform(-2.0, 2.0))
        top_edge.append((x, y))
    td.polygon(top_edge + [(WT, HT), (0, HT)], fill=255)
    # Subtle weathered grass blades & small pebbles along the silhouette top edge
    for tx in (140, 520, 890, 1320, 1740):
        for b in range(4):
            bx = tx + b * 9
            bh = rng3.uniform(14, 30)
            lean = rng3.uniform(-12, 12)
            td.polygon([(bx - 3, 42), (bx + lean, 42 - bh), (bx + 3, 42)], fill=255)
    finalize_silhouette(tmask, (28, 21, 31), CH1_DIR / "env_terrain_cap.png", grain_amt=12.0, rim_rgb=(142, 82, 58), bake_normal=True, rim_px=8.0, seed=215)


def build_props():
    # Plinth
    W, H = 256, 224
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    plinth = [(26, H), (36, H - 36), (52, H - 44), (58, 66), (34, 48), (30, 24), (W - 30, 24), (W - 34, 48), (W - 58, 66), (W - 52, H - 44), (W - 36, H - 36), (W - 26, H)]
    d.polygon(chip_polyline(plinth, 3.0, 10, 301), fill=255)
    finalize_silhouette(m, (30, 23, 34), PROP_DIR / "prop_stone_plinth.png", grain_amt=14.0, rim_rgb=(156, 98, 64), bake_normal=True, rim_px=9.0, seed=302)

    # Royal Mukuta Crown
    W, H = 128, 104
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.polygon([(16, 92), (20, 56), (34, 34), (44, 52), (64, 14), (84, 52), (94, 34), (108, 56), (112, 92)], fill=255)
    d.ellipse([58, 8, 70, 22], fill=255)
    finalize_silhouette(m, (242, 184, 75), PROP_DIR / "prop_crown_gold.png", grain_amt=10.0, rim_rgb=(255, 240, 175), bake_normal=True, rim_px=6.0, seed=303)

    # Wayside Clay Diya
    W, H = 192, 192
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.polygon(chip_polyline([(40, H), (48, 128), (144, 128), (152, H)], 3.0, 10, 304), fill=255)
    d.pieslice([52, 82, 140, 134], 0, 180, fill=255)
    d.polygon([(128, 104), (154, 98), (134, 118)], fill=255)
    finalize_silhouette(m, (36, 26, 36), PROP_DIR / "prop_wayside_diya_unlit.png", grain_amt=12.0, rim_rgb=(150, 88, 58), bake_normal=True, rim_px=7.0, seed=305)

    unlit_img = Image.open(PROP_DIR / "prop_wayside_diya_unlit.png").convert("RGBA")
    lit_img = unlit_img.copy()
    ld = ImageDraw.Draw(lit_img)
    ld.polygon([(64, 48), (72, 26), (78, 48), (71, 53)], fill=(232, 111, 44, 240))
    ld.polygon([(67, 48), (72, 33), (75, 48), (71, 51)], fill=(255, 242, 178, 255))
    lit_img.save(PROP_DIR / "prop_wayside_diya_lit.png", optimize=True)

    # Fallen Lintel
    W, H = 320, 208
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.polygon(chip_polyline([(14, H - 8), (10, 42), (38, 18), (288, 22), (308, 54), (304, H - 8)], 5.5, 12, 308), fill=255)
    d.polygon([(130, 18), (144, 18), (138, 86), (126, 72)], fill=0)
    finalize_silhouette(m, (32, 24, 34), PROP_DIR / "prop_fallen_lintel.png", grain_amt=16.0, rim_rgb=(156, 94, 62), bake_normal=True, rim_px=10.0, seed=309)


def build_character_rigs():
    # --- YUDHISHTHIRA (sculptural noble silhouette + draped angavastram shoulder wrap) ---
    m = Image.new("L", (96, 108), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([26, 26, 72, 76], fill=255)
    d.polygon([(62, 40), (79, 53), (71, 61), (73, 72), (59, 80), (42, 76)], fill=255)
    d.ellipse([16, 10, 50, 38], fill=255)  # topknot
    d.polygon([(36, 72), (60, 72), (64, 102), (32, 102)], fill=255)  # solid neck overlap
    finalize_silhouette(m, (24, 19, 28), CHAR_DIR / "yudhi_head.png", grain_amt=6.0, rim_rgb=(145, 86, 58), bake_normal=True, rim_px=7.0, seed=401)

    m = Image.new("L", (140, 176), 0)
    d = ImageDraw.Draw(m)
    # Broad noble shoulders tapering to waist + subtle draped cloth fold
    d.polygon([(34, 24), (100, 20), (110, 56), (94, 156), (48, 156), (26, 62)], fill=255)
    d.ellipse([30, 12, 104, 52], fill=255)
    finalize_silhouette(m, (24, 19, 28), CHAR_DIR / "yudhi_torso.png", grain_amt=6.0, rim_rgb=(145, 86, 58), bake_normal=True, rim_px=8.0, seed=402)

    # Draped saffron shoulder wrap overlay (bridges torso to Verlet Line2D shawl naturally!)
    m = Image.new("L", (128, 112), 0)
    d = ImageDraw.Draw(m)
    d.polygon([(24, 16), (92, 10), (104, 42), (76, 86), (34, 96), (12, 54)], fill=255)
    finalize_silhouette(m, (217, 78, 40), CHAR_DIR / "yudhi_shawl_wrap.png", grain_amt=12.0, rim_rgb=(245, 148, 86), bake_normal=True, rim_px=6.0, seed=406)

    m = Image.new("L", (144, 152), 0)
    d = ImageDraw.Draw(m)
    d.polygon(chip_polyline([(42, 8), (100, 8), (120, 130), (88, 142), (62, 124), (22, 136)], 2.0, 12, 403), fill=255)
    finalize_silhouette(m, (32, 24, 36), CHAR_DIR / "yudhi_dhoti.png", grain_amt=8.0, rim_rgb=(156, 94, 62), bake_normal=True, rim_px=8.0, seed=403)

    m = Image.new("L", (48, 128), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([13, 8, 35, 118], radius=10, fill=255)
    finalize_silhouette(m, (24, 19, 28), CHAR_DIR / "yudhi_arm.png", grain_amt=5.0, rim_rgb=(140, 82, 56), bake_normal=True, rim_px=5.0, seed=404)

    m = Image.new("L", (56, 148), 0)
    d = ImageDraw.Draw(m)
    d.polygon([(15, 6), (39, 6), (35, 128), (51, 138), (49, 145), (15, 145), (17, 126)], fill=255)
    finalize_silhouette(m, (24, 19, 28), CHAR_DIR / "yudhi_leg.png", grain_amt=5.0, rim_rgb=(140, 82, 56), bake_normal=True, rim_px=5.0, seed=405)

    # --- INDIAN PARIAH STRAY DOG (anatomical ribcage, tucked flank, arched neck — zero floating head!) ---
    m = Image.new("L", (200, 112), 0)
    d = ImageDraw.Draw(m)
    # Sculpted hound torso + raised neck leading into head pivot
    dog_torso = [
        (22, 52), (46, 36), (118, 34), (152, 16), (178, 12), (186, 36),
        (164, 68), (138, 86), (102, 82), (76, 72), (46, 86), (22, 74)
    ]
    d.polygon(dog_torso, fill=255)
    d.ellipse([18, 42, 68, 88], fill=255)    # muscular rear haunch
    d.ellipse([116, 32, 172, 86], fill=255)  # deep pariah chest
    finalize_silhouette(m, (34, 26, 32), CHAR_DIR / "dog_body.png", grain_amt=7.0, rim_rgb=(166, 117, 75), bake_normal=True, rim_px=7.0, seed=410)

    # Dog Head (56x46 final) with neck-base overlap & alert pointed Indian Pariah ears
    m = Image.new("L", (112, 92), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([18, 30, 68, 76], fill=255)
    d.polygon([(16, 54), (48, 56), (44, 88), (10, 84)], fill=255)  # neck base overlap
    d.polygon([(56, 38), (104, 48), (100, 60), (60, 68)], fill=255)  # slender muzzle
    d.polygon([(24, 38), (34, 6), (50, 34)], fill=255)  # back ear
    d.polygon([(40, 36), (54, 10), (64, 36)], fill=255)  # front ear
    finalize_silhouette(m, (34, 26, 32), CHAR_DIR / "dog_head.png", grain_amt=6.0, rim_rgb=(176, 126, 82), bake_normal=True, rim_px=6.0, seed=411)

    m = Image.new("L", (38, 88), 0)
    d = ImageDraw.Draw(m)
    d.polygon([(8, 4), (28, 4), (22, 72), (34, 80), (32, 85), (10, 85), (12, 70)], fill=255)
    finalize_silhouette(m, (30, 23, 29), CHAR_DIR / "dog_leg.png", grain_amt=5.0, rim_rgb=(156, 108, 70), bake_normal=True, rim_px=4.0, seed=412)

    m = Image.new("L", (84, 84), 0)
    d = ImageDraw.Draw(m)
    pts = [(74, 68), (50, 62), (30, 48), (22, 26), (34, 14), (48, 20)]
    d.line(pts, fill=255, width=13)
    for px, py in pts:
        d.ellipse([px - 6, py - 6, px + 6, py + 6], fill=255)
    finalize_silhouette(m, (34, 26, 32), CHAR_DIR / "dog_tail.png", grain_amt=5.0, rim_rgb=(176, 126, 82), seed=413)


def build_fx_textures():
    S = 512
    y, x = np.ogrid[-1:1:S*1j, -1:1:S*1j]
    r = np.sqrt(x * x + y * y)
    falloff = np.clip(1.0 - r, 0.0, 1.0)
    falloff = (falloff ** 2.3) * (3.0 - 2.0 * falloff)
    rgba = np.zeros((S, S, 4), dtype=np.uint8)
    rgba[:, :, :3] = 255
    rgba[:, :, 3] = np.clip(falloff * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(FX_DIR / "fx_glow_radial_soft.png", optimize=True)

    n = tileable_noise(512, 512, seed=505, octaves=5)
    n = gaussian_filter(n, sigma=2.2, mode="wrap")
    n = (n - n.min()) / (n.max() - n.min() + 1e-6)
    Image.fromarray((n * 255).astype(np.uint8), "L").save(FX_DIR / "fx_noise_fog.png", optimize=True)

    E = 64
    ey, ex = np.ogrid[-1:1:E*1j, -1:1:E*1j]
    er = np.sqrt(ex * ex + ey * ey)
    ea = np.clip(1.0 - er, 0.0, 1.0) ** 2.0
    ergba = np.zeros((E, E, 4), dtype=np.uint8)
    ergba[:, :, :3] = 255
    ergba[:, :, 3] = (ea * 255).astype(np.uint8)
    Image.fromarray(ergba, "RGBA").save(FX_DIR / "fx_ember_soft.png", optimize=True)


def render_audit_composite():
    W, H = 1920, 1080
    y_norm = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    zenith, mid, ochre, gold = np.array([18, 22, 46]), np.array([43, 42, 82]), np.array([196, 109, 59]), np.array([230, 164, 91])
    sky = np.zeros((H, W, 3), dtype=np.float32)
    for i in range(H):
        t = y_norm[i, 0]
        if t < 0.42:
            c = zenith * (1 - t / 0.42) + mid * (t / 0.42)
        elif t < 0.74:
            u = (t - 0.42) / 0.32
            c = mid * (1 - u) + ochre * u
        else:
            u = (t - 0.74) / 0.26
            c = ochre * (1 - u) + gold * u
        sky[i, :, :] = c
    canvas = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    far = Image.open(CH1_DIR / "env_palace_shikharas_far.png").convert("RGBA")
    canvas.alpha_composite(far, (0, H - far.height - 120))
    pillars = Image.open(CH1_DIR / "env_sandstone_pillars_mid.png").convert("RGBA")
    canvas.alpha_composite(pillars, (180, H - pillars.height - 100))
    banyan = Image.open(CH1_DIR / "env_banyan_mid.png").convert("RGBA")
    canvas.alpha_composite(banyan, (980, H - banyan.height - 90))

    cap = Image.open(CH1_DIR / "env_terrain_cap.png").convert("RGBA")
    ground_y = 810
    for gx in range(0, W, cap.width):
        canvas.alpha_composite(cap, (gx, ground_y - 18))
    draw = ImageDraw.Draw(canvas)
    draw.rectangle([0, ground_y + cap.height - 20, W, H], fill=(22, 16, 26, 255))

    glow = Image.open(FX_DIR / "fx_glow_radial_soft.png").convert("RGBA").resize((340, 340))
    ga = np.array(glow, dtype=np.float32)
    ga[:, :, 0] = 242; ga[:, :, 1] = 184; ga[:, :, 2] = 75; ga[:, :, 3] *= 0.48
    canvas.alpha_composite(Image.fromarray(ga.astype(np.uint8), "RGBA"), (1160 - 170, ground_y - 135 - 170))

    plinth = Image.open(PROP_DIR / "prop_stone_plinth.png").convert("RGBA")
    canvas.alpha_composite(plinth, (1160 - plinth.width // 2, ground_y - plinth.height + 6))
    crown = Image.open(PROP_DIR / "prop_crown_gold.png").convert("RGBA")
    canvas.alpha_composite(crown, (1160 - crown.width // 2, ground_y - plinth.height - crown.height + 16))

    # Yudhishthira
    yx = 520
    draw.line([(yx - 6, ground_y - 170), (yx - 46, ground_y - 156), (yx - 92, ground_y - 146), (yx - 132, ground_y - 134)], fill=(217, 78, 40, 240), width=11)
    for name, ox, oy in [
        ("yudhi_leg.png", -12, -74), ("yudhi_leg.png", 6, -74),
        ("yudhi_dhoti.png", -36, -126), ("yudhi_torso.png", -35, -186),
        ("yudhi_shawl_wrap.png", -32, -184), ("yudhi_arm.png", -8, -172), ("yudhi_head.png", -22, -230),
    ]:
        canvas.alpha_composite(Image.open(CHAR_DIR / name).convert("RGBA"), (yx + ox, ground_y + oy))

    # Dog (seamless neck-to-head join!)
    dx = 840
    for name, ox, oy in [
        ("dog_tail.png", -62, -88), ("dog_leg.png", -36, -44), ("dog_leg.png", 18, -44),
        ("dog_body.png", -50, -82), ("dog_head.png", 24, -104),
    ]:
        canvas.alpha_composite(Image.open(CHAR_DIR / name).convert("RGBA"), (dx + ox, ground_y + oy))

    fg = Image.open(CH1_DIR / "env_fg_vines_blur.png").convert("RGBA")
    canvas.alpha_composite(fg, (0, 0))
    canvas.alpha_composite(fg, (1024, 0))
    canvas.convert("RGB").save(AUDIT_PATH, optimize=True)


if __name__ == "__main__":
    build_palace_skyline()
    build_mid_pillars_and_banyan()
    build_playable_archway_and_fg_vines()
    build_props()
    build_character_rigs()
    build_fx_textures()
    render_audit_composite()
    print("ART v2 REFINED PIPELINE COMPLETE.")
