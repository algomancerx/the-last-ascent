#!/usr/bin/env python3
"""
Generate high-craft 2x-supersampled silhouette parallax layers (far, mid, AND DOF-blurred
foreground occlusion layers at 1.32x scroll) plus detailed weathered hero props & Sobel
normal maps for Chapters 2-6 of The Last Ascent.
"""
import math
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, sobel, gaussian_filter

ROOT = Path("/working_dir/c_438773081fe897d6/the-last-ascent/assets/sprites")


def ensure(d: Path):
    d.mkdir(parents=True, exist_ok=True)
    return d


def periodic_grain(w: int, h: int, seed: int = 11) -> np.ndarray:
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / max(w, 1) * math.tau
    v = yy / max(h, 1) * math.tau
    acc = np.zeros((h, w), dtype=np.float32)
    for fx, fy, amp in [(3, 2, 0.40), (7, 5, 0.30), (13, 9, 0.20), (23, 17, 0.12)]:
        acc += np.sin(fx * u + fy * v + rng.uniform(0, math.tau)) * amp
    acc = (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)
    return acc - 0.5


def bake_normal_map(img: Image.Image, out_path: Path, strength: float = 2.4):
    alpha = (np.array(img)[:, :, 3] > 32).astype(np.float32)
    dist = distance_transform_edt(alpha).astype(np.float32)
    dist = np.clip(dist, 0.0, 20.0)
    dist = gaussian_filter(dist, sigma=1.8)
    gy, gx = np.gradient(dist)
    nx = -gx * strength * 0.24
    ny = -gy * strength * 0.24
    nz = np.ones_like(nx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    r = np.clip((nx / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    g = np.clip((-ny / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    b = np.clip((nz / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    a = np.where(alpha > 0.5, 255, 0).astype(np.uint8)
    Image.fromarray(np.dstack([r, g, b, a]), "RGBA").save(out_path, optimize=True)


def finalize_layer(img_2x: Image.Image, w: int, h: int, out_path: Path,
                   grain_amt: float = 7.0, rim_rgb=None, blur_radius: float = 0.0,
                   save_normal: bool = False, seed: int = 11):
    """Downsample 2x -> 1x with subtle periodic grain, top-edge rim highlight, and optional DOF blur."""
    img = img_2x.resize((w, h), Image.Resampling.LANCZOS)
    arr = np.array(img, dtype=np.float32)
    alpha = arr[..., 3] / 255.0
    if grain_amt > 0.0:
        gr = periodic_grain(w, h, seed=seed) * grain_amt
        for c in range(3):
            arr[..., c] = np.clip(arr[..., c] + gr, 0, 255)
    if rim_rgb is not None:
        dist = distance_transform_edt(alpha > 0.35)
        edge = np.clip(1.0 - dist / 4.0, 0.0, 1.0)
        dy = sobel(dist, axis=0)
        top_facing = np.clip(-dy * 0.42, 0.0, 1.0) * edge
        for c in range(3):
            arr[..., c] = arr[..., c] * (1.0 - top_facing * 0.42) + rim_rgb[c] * (top_facing * 0.42)
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    if blur_radius > 0.0:
        out = out.filter(ImageFilter.GaussianBlur(radius=blur_radius))
    out.save(out_path, optimize=True)
    if save_normal:
        bake_normal_map(out, out_path.with_name(out_path.stem + "_normal.png"))


def make_ridge_layer(path: Path, w: int, h: int, base_y: float, amp: float, harmonics, color, seed: int, jagged: float = 0.0, rim_rgb=None):
    rng = random.Random(seed)
    sw, sh = w * 2, h * 2
    img = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    pts = [(0, sh)]
    steps = 420
    phases = [rng.uniform(0, math.tau) for _ in harmonics]
    for i in range(steps + 1):
        u = i / steps
        x = u * sw
        y = base_y * 2
        for (freq, a), ph in zip(harmonics, phases):
            v = math.sin(u * math.tau * freq + ph)
            if jagged > 0.0:
                v = (1.0 - jagged) * v + jagged * (1.0 - 2.0 * abs(v))
            y -= v * a * amp * 2
        pts.append((x, max(20, min(sh - 10, y))))
    pts.append((sw, sh))
    draw.polygon(pts, fill=color)
    finalize_layer(img, w, h, path, grain_amt=6.5, rim_rgb=rim_rgb, seed=seed)


def make_foreground_framing(path: Path, w: int, h: int, style: str, color, seed: int):
    """LIMBO/INSIDE-style DOF-blurred foreground parallax occlusion silhouettes (scrolling > 1.25x)."""
    rng = random.Random(seed)
    sw, sh = w * 2, h * 2
    img = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)

    if style == "banyan_reeds":
        for x in (320, 1780, 3260):
            dr.polygon([(x - 160, 0), (x + 190, 0), (x + 90, 260), (x - 85, 220)], fill=color)
            for rx in range(x - 120, x + 130, 36):
                rlen = rng.randint(240, 520)
                dr.line([(rx, 150), (rx + rng.randint(-18, 18), rlen)], fill=color, width=rng.randint(8, 16))
        for rx in range(120, sw, 680):
            for k in range(5):
                bx = rx + k * 24 + rng.randint(-8, 8)
                bh = rng.randint(180, 340)
                dr.line([(bx, sh), (bx - 22, sh - bh)], fill=color, width=10)
    elif style == "dwaraka_ribs":
        for x in (480, 2240):
            dr.polygon([(x - 75, 0), (x + 75, 0), (x + 52, 420), (x - 42, 340)], fill=color)
            dr.polygon([(x - 110, sh), (x + 110, sh), (x + 68, sh - 260), (x - 58, sh - 220)], fill=color)
            for cy in range(180, 620, 44):
                dr.ellipse([x - 14, cy, x + 14, cy + 36], outline=color, width=7)
    elif style == "himavat_pines":
        for x in (420, 1980, 3540):
            dr.rectangle([x - 28, 0, x + 28, sh], fill=color)
            for ty in range(80, sh - 180, 185):
                dr.polygon([(x, ty - 90), (x - 210, ty + 75), (x + 210, ty + 75)], fill=color)
    elif style == "meru_shards":
        for x in (360, 2120, 3680):
            dr.polygon([(x - 140, sh), (x - 20, sh - 380), (x + 130, sh)], fill=color)
            dr.polygon([(x - 180, 0), (x + 180, 0), (x + 40, 230)], fill=color)
    else:  # svarga_columns
        for x in (620, 2680):
            dr.rectangle([x - 42, 0, x + 42, sh], fill=color)
            dr.polygon([(x - 86, 0), (x + 86, 0), (x + 56, 150), (x - 56, 150)], fill=color)

    # Soft Gaussian DOF blur matching Ch1's env_fg_vines_blur.png so fg never fights hero silhouette
    finalize_layer(img, w, h, path, grain_amt=3.0, blur_radius=6.2, seed=seed)


def make_ch2_assets():
    d = ensure(ROOT / "ch2_lauhitya")
    make_ridge_layer(
        d / "far_river_ridges.png", 2048, 560, 340, 120,
        [(1, 0.55), (2, 0.30), (5, 0.14), (9, 0.06)],
        (46, 28, 30, 255), seed=201, rim_rgb=(156, 84, 68)
    )
    sw, sh = 2048 * 2, 560 * 2
    img = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    col = (29, 18, 20, 255)
    draw.rectangle([0, sh - 180, sw, sh], fill=col)
    for bx in (420, 1460, 2520, 3480):
        draw.polygon([(bx - 55, sh - 140), (bx - 24, sh - 460), (bx + 28, sh - 460), (bx + 62, sh - 140)], fill=col)
        for ox, oy, rx, ry in [(-120, -490, 160, 95), (0, -540, 190, 110), (130, -485, 155, 92)]:
            draw.ellipse([bx + ox - rx, sh + oy - ry, bx + ox + rx, sh + oy + ry], fill=col)
        for rx in range(bx - 160, bx + 165, 42):
            draw.line([(rx, sh - 455), (rx + 6, sh - 180)], fill=col, width=6)
    for ax in (940, 2010, 3020):
        draw.rectangle([ax - 150, sh - 340, ax - 110, sh - 140], fill=col)
        draw.rectangle([ax + 110, sh - 340, ax + 150, sh - 140], fill=col)
        draw.rectangle([ax - 170, sh - 375, ax + 170, sh - 332], fill=col)
        draw.pieslice([ax - 115, sh - 345, ax + 115, sh - 210], 180, 360, fill=col)
    finalize_layer(img, 2048, 560, d / "mid_banyan_ghats.png", grain_amt=7.5, rim_rgb=(128, 64, 52), seed=202)
    make_foreground_framing(d / "fg_banyan_frame.png", 2048, 1080, "banyan_reeds", (12, 7, 8, 232), 205)

    # Tulsi garland shrine (2x supersampled + normal map)
    g = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    dr = ImageDraw.Draw(g)
    dr.polygon([(192, 480), (320, 480), (304, 140), (208, 140)], fill=(18, 11, 13, 255))
    dr.polygon([(168, 144), (344, 144), (308, 84), (204, 84)], fill=(18, 11, 13, 255))
    dr.polygon([(152, 480), (360, 480), (340, 430), (172, 430)], fill=(18, 11, 13, 255))
    pts = [(192 + i * 14, 176 + math.sin(i * 0.45) * 68) for i in range(11)]
    for px, py in pts:
        dr.ellipse([px - 12, py - 12, px + 12, py + 12], fill=(243, 237, 224, 245))
    finalize_layer(g, 256, 256, d / "echo_jasmine_garland.png", grain_amt=6.0, rim_rgb=(210, 140, 96), save_normal=True, seed=210)

    # Broken gada mace (2x supersampled + normal map)
    m = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    md = ImageDraw.Draw(m)
    md.line([(132, 428), (336, 196)], fill=(20, 12, 14, 255), width=34)
    md.ellipse([256, 96, 432, 272], fill=(24, 15, 17, 255))
    for ang in range(0, 360, 45):
        r = math.radians(ang)
        md.line([(344, 184), (344 + math.cos(r) * 88, 184 + math.sin(r) * 88)], fill=(168, 86, 66, 235), width=9)
    finalize_layer(m, 256, 256, d / "echo_broken_mace.png", grain_amt=6.0, rim_rgb=(196, 118, 84), save_normal=True, seed=211)


def make_ch3_assets():
    d = ensure(ROOT / "ch3_dwaraka")
    sw, sh = 2048 * 2, 600 * 2
    img = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    col = (17, 38, 51, 255)
    dr.rectangle([0, sh - 160, sw, sh], fill=col)
    for tx, th, tw, tilt in [(360, 560, 180, 0.04), (1080, 740, 230, -0.05), (1860, 510, 170, 0.06), (2680, 790, 250, -0.03), (3440, 590, 195, 0.05)]:
        pts = [
            (tx - tw // 2, sh - 140),
            (tx - int(tw * 0.28) + int(th * tilt), sh - 140 - th),
            (tx + int(th * tilt), sh - 210 - th),
            (tx + int(tw * 0.28) + int(th * tilt), sh - 140 - th),
            (tx + tw // 2, sh - 140),
        ]
        dr.polygon(pts, fill=col)
    finalize_layer(img, 2048, 600, d / "far_dwaraka_towers.png", grain_amt=6.5, rim_rgb=(64, 148, 168), seed=301)

    img2 = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(img2)
    c2 = (13, 29, 40, 255)
    d2.rectangle([0, sh - 140, sw, sh], fill=c2)
    step = sw // 8  # Exact integer divisor of sw (512) -> 100% seamless wrap!
    for i in range(8):
        x = i * step + step // 2
        d2.rectangle([x - 36, sh - 520, x + 36, sh - 140], fill=c2)
        d2.polygon([(x - 56, sh - 520), (x + 56, sh - 520), (x + 42, sh - 560), (x - 42, sh - 560)], fill=c2)
        for ox in (0, -sw, sw):
            ax = x + ox
            d2.rectangle([ax, sh - 510, ax + step, sh - 440], fill=c2)
            d2.pieslice([ax + 60, sh - 480, ax + step - 60, sh - 260], 180, 360, fill=(0, 0, 0, 0))
    finalize_layer(img2, 2048, 600, d / "mid_nagara_arches.png", grain_amt=7.5, rim_rgb=(54, 132, 148), seed=302)
    make_foreground_framing(d / "fg_dwaraka_ribs.png", 2048, 1080, "dwaraka_ribs", (4, 9, 13, 232), 305)

    cb = Image.new("RGBA", (360, 440), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cb)
    cd.line([(180, 0), (180, 112)], fill=(45, 78, 92, 255), width=16)
    cd.polygon([(180, 108), (96, 296), (264, 296)], fill=(20, 42, 54, 255))
    cd.ellipse([88, 264, 272, 324], fill=(61, 242, 224, 235))
    cd.ellipse([156, 304, 204, 356], fill=(217, 167, 74, 245))
    finalize_layer(cb, 180, 220, d / "prop_conch_bell.png", grain_amt=5.0, rim_rgb=(110, 236, 224), save_normal=True, seed=310)

    gb = Image.new("RGBA", (560, 560), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gb)
    gd.arc([80, 60, 480, 460], 190, 350, fill=(18, 36, 48, 255), width=34)
    gd.arc([172, 172, 388, 520], 150, 30, fill=(217, 167, 74, 245), width=16)
    finalize_layer(gb, 280, 280, d / "shrine_gandiva.png", grain_amt=5.5, rim_rgb=(217, 167, 74), save_normal=True, seed=311)


def make_ch4_assets():
    d = ensure(ROOT / "ch4_himavat")
    make_ridge_layer(
        d / "far_himavat_peaks.png", 2048, 620, 360, 190,
        [(1, 0.35), (3, 0.42), (5, 0.28), (11, 0.14)],
        (35, 51, 70, 255), seed=401, jagged=0.72, rim_rgb=(162, 196, 224)
    )
    sw, sh = 2048 * 2, 600 * 2
    img = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    col = (21, 32, 46, 255)
    dr.rectangle([0, sh - 180, sw, sh], fill=col)
    rng = random.Random(402)
    # Periodic modulo wrap: draw every cedar at tx, tx - sw, tx + sw -> 0px seam!
    for x in range(0, sw, 115):
        tx_base = (x + rng.randint(-28, 28)) % sw
        th = rng.randint(240, 520)
        for ox in (0, -sw, sw):
            tx = tx_base + ox
            if tx < -220 or tx > sw + 220:
                continue
            for tier in range(5):
                ty = sh - 180 - int(th * (0.22 + tier * 0.18))
                tw = int((5 - tier) * 28 + 20)
                dr.polygon([(tx, ty - 95), (tx - tw, ty + 20), (tx + tw, ty + 20)], fill=col)
            dr.rectangle([tx - 9, sh - 260, tx + 9, sh - 170], fill=col)
    finalize_layer(img, 2048, 600, d / "mid_deodar_cedars.png", grain_amt=6.5, rim_rgb=(140, 174, 202), seed=402)
    make_foreground_framing(d / "fg_himavat_pines.png", 2048, 1080, "himavat_pines", (6, 9, 14, 228), 405)

    cr = Image.new("RGBA", (360, 320), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cr)
    for box in [(44, 220, 316, 308), (72, 156, 288, 236), (104, 100, 256, 172), (136, 56, 224, 112)]:
        cd.rounded_rectangle(box, radius=28, fill=(10, 16, 24, 255))
        cd.line([(box[0] + 24, box[1] + 4), (box[2] - 24, box[1] + 4)], fill=(196, 214, 228, 230), width=7)
    finalize_layer(cr, 180, 160, d / "prop_cairn.png", grain_amt=5.5, rim_rgb=(184, 206, 226), save_normal=True, seed=410)

    br = Image.new("RGBA", (320, 360), (0, 0, 0, 0))
    bd = ImageDraw.Draw(br)
    bd.line([(80, 348), (144, 184)], fill=(12, 16, 24, 255), width=16)
    bd.line([(240, 348), (176, 184)], fill=(12, 16, 24, 255), width=16)
    bd.line([(160, 348), (160, 192)], fill=(12, 16, 24, 255), width=14)
    bd.pieslice([76, 132, 244, 244], 0, 180, fill=(14, 18, 26, 255))
    bd.polygon([(160, 82), (124, 156), (196, 156)], fill=(255, 209, 128, 240))
    finalize_layer(br, 160, 180, d / "prop_brazier.png", grain_amt=5.0, rim_rgb=(255, 188, 102), save_normal=True, seed=411)


def make_ch5_assets():
    d = ensure(ROOT / "ch5_meru")
    make_ridge_layer(
        d / "far_meru_spires.png", 2048, 640, 380, 220,
        [(2, 0.40), (4, 0.38), (7, 0.25), (13, 0.14)],
        (26, 29, 54, 255), seed=501, jagged=0.84, rim_rgb=(132, 146, 206)
    )
    make_ridge_layer(
        d / "mid_salt_crags.png", 2048, 560, 360, 150,
        [(2, 0.35), (5, 0.40), (9, 0.22)],
        (14, 16, 36, 255), seed=502, jagged=0.68, rim_rgb=(110, 124, 186)
    )
    make_foreground_framing(d / "fg_meru_shards.png", 2048, 1080, "meru_shards", (5, 6, 13, 228), 505)

    # Upgraded 2x supersampled monoliths with carved silhouette notches & Sobel normal maps
    shapes = [
        ("stone_draupadi.png", [(32, 290), (54, 172), (108, 132), (180, 118), (252, 132), (306, 172), (328, 290)], (232, 164, 146)),
        ("stone_sahadeva.png", [(88, 290), (112, 110), (154, 48), (180, 24), (206, 48), (248, 110), (272, 290)], (176, 198, 238)),
        ("stone_nakula.png", [(68, 290), (98, 116), (160, 62), (222, 54), (274, 132), (292, 290)], (210, 196, 164)),
        ("stone_arjuna.png", [(62, 290), (86, 124), (144, 58), (180, 34), (216, 58), (274, 124), (298, 290)], (236, 196, 122)),
        ("stone_bhima.png", [(28, 290), (42, 102), (116, 62), (180, 56), (244, 62), (318, 102), (332, 290)], (218, 136, 118)),
    ]
    for idx, (fname, pts, glyph_rgb) in enumerate(shapes):
        st = Image.new("RGBA", (360, 300), (0, 0, 0, 0))
        sd = ImageDraw.Draw(st)
        sd.polygon(pts, fill=(14, 16, 34, 255))
        # Carved inner glowing cleft + lotus/shrine pedestal base
        sd.rectangle([38, 266, 322, 294], fill=(10, 12, 26, 255))
        sd.line([(180, 96), (180, 224)], fill=(*glyph_rgb, 235), width=7)
        sd.ellipse([166, 116, 194, 144], outline=(*glyph_rgb, 220), width=4)
        finalize_layer(st, 180, 150, d / fname, grain_amt=6.5, rim_rgb=glyph_rgb, save_normal=True, seed=510 + idx)


def make_ch6_assets():
    d = ensure(ROOT / "ch6_svarga")
    make_ridge_layer(
        d / "far_svarga_clouds.png", 2048, 560, 340, 110,
        [(1, 0.55), (2, 0.35), (4, 0.18)],
        (58, 53, 86, 220), seed=601, rim_rgb=(242, 206, 132)
    )
    make_foreground_framing(d / "fg_svarga_columns.png", 2048, 1080, "svarga_columns", (16, 14, 28, 155), 605)

    # Upgraded 2x supersampled Indra's Celestial Chariot (Vimana-Ratha) + normal map
    ch = Image.new("RGBA", (1040, 640), (0, 0, 0, 0))
    cd = ImageDraw.Draw(ch)
    dark = (22, 17, 20, 255)
    gold = (246, 200, 88, 245)
    # Ornate multi-spoked solar chariot wheel
    cd.ellipse([156, 296, 464, 604], outline=gold, width=16)
    cd.ellipse([188, 328, 432, 572], outline=dark, width=22)
    cd.ellipse([282, 422, 338, 478], fill=gold)
    for ang in range(0, 360, 22):
        r = math.radians(ang)
        cd.line([(310, 450), (310 + math.cos(r) * 144, 450 + math.sin(r) * 144)], fill=gold, width=6)
    # Curved lotus prow hull
    cd.polygon([(172, 420), (540, 420), (636, 284), (586, 266), (220, 286)], fill=dark)
    cd.line([(180, 286), (620, 276)], fill=gold, width=10)
    # Shikhara canopy pillars & stepped temple spire
    cd.rectangle([264, 128, 292, 296], fill=dark)
    cd.rectangle([488, 128, 516, 296], fill=dark)
    cd.polygon([(216, 140), (564, 140), (512, 92), (268, 92)], fill=dark, outline=gold)
    cd.polygon([(268, 92), (512, 92), (390, 22)], fill=dark, outline=gold)
    cd.ellipse([378, 6, 402, 30], fill=gold)
    # Yoke beam & two sculpted celestial steeds
    cd.line([(592, 376), (860, 352)], fill=gold, width=8)
    for hx, hy_off in [(750, 0), (856, -14)]:
        # Barrel chest + arched muscular neck + head crest + dynamic striding legs
        cd.ellipse([hx - 68, 314 + hy_off, hx + 66, 412 + hy_off], fill=dark)
        cd.polygon([
            (hx + 24, 338 + hy_off), (hx + 84, 242 + hy_off),
            (hx + 126, 258 + hy_off), (hx + 114, 284 + hy_off),
            (hx + 66, 374 + hy_off)
        ], fill=dark)
        cd.polygon([(hx - 64, 344 + hy_off), (hx - 118, 384 + hy_off), (hx - 94, 428 + hy_off), (hx - 54, 372 + hy_off)], fill=dark)
        cd.line([(hx - 40, 402 + hy_off), (hx - 62, 560 + hy_off)], fill=dark, width=14)
        cd.line([(hx - 12, 406 + hy_off), (hx - 18, 566 + hy_off)], fill=dark, width=13)
        cd.line([(hx + 34, 402 + hy_off), (hx + 72, 548 + hy_off)], fill=dark, width=14)
        cd.line([(hx + 52, 396 + hy_off), (hx + 104, 516 + hy_off)], fill=dark, width=12)
        cd.line([(hx + 84, 242 + hy_off), (hx + 124, 258 + hy_off)], fill=gold, width=4)
    finalize_layer(ch, 520, 320, d / "prop_indra_chariot.png", grain_amt=5.0, rim_rgb=(246, 200, 88), save_normal=True, seed=610)

    gl = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    pix = gl.load()
    for y in range(256):
        for x in range(256):
            dist = math.hypot(x - 127.5, y - 127.5) / 127.5
            a = int((max(0.0, 1.0 - dist) ** 2.2) * 255)
            pix[x, y] = (255, 245, 220, a)
    gl.save(d / "fx_radial_glow_256.png")


if __name__ == "__main__":
    make_ch2_assets()
    make_ch3_assets()
    make_ch4_assets()
    make_ch5_assets()
    make_ch6_assets()
    print("Generated upgraded grain+rim+DOF biome silhouettes, seamless cedars, and normal-mapped hero props!")
