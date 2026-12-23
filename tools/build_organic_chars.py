#!/usr/bin/env python3
"""
Generate 4x-supersampled organic Catmull-Rom / cubic Bezier character silhouettes
and Sobel 2D normal maps for Yudhishthira & the Indian Pariah dog.
Zero straight-edge polygonal facets — every contour is a smooth spline curve.
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = "assets/sprites/chars"
os.makedirs(OUT_DIR, exist_ok=True)
SS = 4  # 4x supersampling for silky anti-aliased edges


def catmull_rom_closed(pts, samples_per_seg=28):
    """Evaluate a closed centripetal-ish Catmull-Rom spline smoothly."""
    n = len(pts)
    out = []
    for i in range(n):
        p0 = np.array(pts[(i - 1) % n], dtype=np.float64)
        p1 = np.array(pts[i], dtype=np.float64)
        p2 = np.array(pts[(i + 1) % n], dtype=np.float64)
        p3 = np.array(pts[(i + 2) % n], dtype=np.float64)
        # Convert uniform Catmull-Rom segment to cubic Bezier (tau=0.5)
        b0 = p1
        b1 = p1 + (p2 - p0) / 6.0
        b2 = p2 - (p3 - p1) / 6.0
        b3 = p2
        for s in range(samples_per_seg):
            t = s / float(samples_per_seg)
            omt = 1.0 - t
            pt = (omt**3) * b0 + 3 * (omt**2) * t * b1 + 3 * omt * (t**2) * b2 + (t**3) * b3
            out.append((float(pt[0]), float(pt[1])))
    return out


def make_normal_map(alpha_arr, strength=2.6):
    """Generate a smooth tangent-space 2D normal map from silhouette alpha distance."""
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    mask = alpha_arr > 12
    dist = distance_transform_edt(mask).astype(np.float32)
    dist = np.clip(dist, 0.0, 26.0)
    dist = gaussian_filter(dist, sigma=2.4)
    gy, gx = np.gradient(dist)
    nx = -gx * strength * 0.25
    ny = -gy * strength * 0.25
    nz = np.ones_like(nx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    r = np.clip((nx / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    g = np.clip((-ny / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    b = np.clip((nz / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    a = np.where(mask, 255, 0).astype(np.uint8)
    return Image.fromarray(np.dstack([r, g, b, a]), mode="RGBA")


def shade_silhouette(mask_ss, base_rgb, top_rim_rgb, rim_strength=0.65, grad_strength=0.35):
    """Apply subtle directional internal shading + warm twilight rim light on 4x mask."""
    arr = np.array(mask_ss, dtype=np.float32)
    alpha = arr[..., 3] / 255.0
    h, w = alpha.shape

    # Left-right symmetric top-down ambient gradient so flip_h never breaks sun lighting
    # (directional left/right lighting is handled honestly by _normal.png + PointLight2D)
    yy, _xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ly = np.clip(1.0 - yy / max(h - 1, 1), 0.0, 1.0)

    r = base_rgb[0] + (top_rim_rgb[0] - base_rgb[0]) * ly * (grad_strength * 0.72)
    g = base_rgb[1] + (top_rim_rgb[1] - base_rgb[1]) * ly * (grad_strength * 0.72)
    b = base_rgb[2] + (top_rim_rgb[2] - base_rgb[2]) * ly * (grad_strength * 0.72)

    # Symmetric top-edge sky rim only (zero horizontal bias)
    shift_alpha = np.roll(alpha, shift=int(2.6 * SS), axis=0)
    rim = np.clip(alpha - shift_alpha, 0.0, 1.0)
    rim = np.array(Image.fromarray((rim * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius=1.2 * SS)), dtype=np.float32) / 255.0
    rim *= rim_strength * alpha

    r = np.clip(r * (1.0 - rim) + top_rim_rgb[0] * rim, 0, 255)
    g = np.clip(g * (1.0 - rim) + top_rim_rgb[1] * rim, 0, 255)
    b = np.clip(b * (1.0 - rim) + top_rim_rgb[2] * rim, 0, 255)

    out = np.dstack([r, g, b, arr[..., 3]]).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def render_spline_part(name, w, h, closed_ctrl_pts, base_rgb=(20, 14, 24), rim_rgb=(210, 138, 86),
                       extra_shapes=None, save_normal=True, rim_strength=0.62, grad_strength=0.22):
    """Render a closed smooth spline part at 4x supersampling, downsample with Lanczos."""
    sw, sh = w * SS, h * SS
    canvas = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)

    scaled = [(x * SS, y * SS) for x, y in closed_ctrl_pts]
    curve = catmull_rom_closed(scaled, samples_per_seg=28)
    draw.polygon(curve, fill=(255, 255, 255, 255))

    if extra_shapes:
        for shp in extra_shapes:
            kind = shp[0]
            if kind == "ellipse":
                x0, y0, x1, y1 = shp[1]
                draw.ellipse((x0 * SS, y0 * SS, x1 * SS, y1 * SS), fill=(255, 255, 255, 255))
            elif kind == "spline":
                spts = [(x * SS, y * SS) for x, y in shp[1]]
                draw.polygon(catmull_rom_closed(spts, samples_per_seg=28), fill=(255, 255, 255, 255))

    shaded = shade_silhouette(canvas, base_rgb, rim_rgb, rim_strength=rim_strength, grad_strength=grad_strength)
    final = shaded.resize((w, h), Image.Resampling.LANCZOS)
    path = os.path.join(OUT_DIR, f"{name}.png")
    final.save(path, "PNG")

    if save_normal:
        alpha_np = np.array(final)[..., 3]
        nmap = make_normal_map(alpha_np)
        nmap.save(os.path.join(OUT_DIR, f"{name}_normal.png"), "PNG")
    print(f"Generated {name}.png ({w}x{h})")
    return final


# ============================================================
# YUDHISHTHIRA — Graceful noble side-profile (facing +X right)
# ============================================================
# Head (pivot near neck base at x=46, y=82)
render_spline_part(
    "yudhi_head", 96, 96,
    [
        (36, 74), (30, 58), (28, 42), (34, 28),
        (48, 22), (62, 26), (68, 38), (69, 46),
        (74, 52), (71, 56), (68, 60), (67, 68),
        (58, 72), (55, 82), (46, 86), (37, 82),
    ],
    extra_shapes=[
        # Graceful royal hair bun (jatamukuta top-knot) behind cranium
        ("ellipse", (16, 16, 42, 42)),
        # Rounded neck socket cap so head rotates seamlessly on torso
        ("ellipse", (36, 68, 56, 88)),
    ],
    base_rgb=(20, 14, 24),
    rim_rgb=(228, 156, 98),
    rim_strength=0.72,
    grad_strength=0.25,
)

# Torso (broad dignified shoulders tapering smoothly to waist/pelvis, pivot at hip center x=52, y=104)
render_spline_part(
    "yudhi_torso", 104, 120,
    [
        (36, 102), (32, 82), (27, 56), (25, 32),
        (34, 18), (52, 13), (70, 19), (78, 34),
        (74, 58), (68, 82), (66, 102), (52, 110),
    ],
    extra_shapes=[
        # Rounded hip overlap circle
        ("ellipse", (35, 86, 69, 118)),
        # Rounded shoulder mass
        ("ellipse", (26, 16, 76, 56)),
    ],
    base_rgb=(20, 14, 24),
    rim_rgb=(220, 146, 92),
    rim_strength=0.65,
    grad_strength=0.24,
)

# Flowing pleated Dhoti skirt (pivot at waist x=56, y=18)
render_spline_part(
    "yudhi_dhoti", 112, 110,
    [
        (36, 14), (56, 10), (76, 15),
        (86, 42), (94, 78), (82, 92),
        (68, 86), (56, 96), (40, 88),
        (24, 92), (18, 74), (27, 42),
    ],
    extra_shapes=[
        ("ellipse", (34, 6, 78, 36)),
    ],
    base_rgb=(24, 17, 29),
    rim_rgb=(196, 130, 86),
    rim_strength=0.52,
    grad_strength=0.26,
)

# Organic Saffron Shoulder Wrap (Uttariya) — warm focal accent, never a polygon block!
render_spline_part(
    "yudhi_shawl_wrap", 96, 84,
    [
        (20, 22), (38, 12), (64, 16), (80, 30),
        (74, 48), (58, 62), (38, 68), (20, 56),
        (14, 38),
    ],
    base_rgb=(196, 74, 32),
    rim_rgb=(252, 168, 76),
    rim_strength=0.75,
    grad_strength=0.45,
)


# ============================================================
# INDIAN PARIAH DOG (INDog) — Lean, athletic, deep chest, tucked waist
# ============================================================
# Chest / Thorax (pivot near lumbar x=28, y=56, facing +X right)
render_spline_part(
    "dog_chest", 116, 88,
    [
        (18, 34), (38, 26), (62, 20), (80, 12),
        (94, 18), (98, 34), (92, 56), (76, 72),
        (52, 74), (30, 62), (16, 50),
    ],
    extra_shapes=[
        # Smooth rounded lumbar joint ball
        ("ellipse", (12, 28, 42, 60)),
        # Rounded proud chest curve
        ("ellipse", (54, 24, 96, 74)),
    ],
    base_rgb=(22, 16, 26),
    rim_rgb=(218, 148, 96),
    rim_strength=0.66,
    grad_strength=0.24,
)

# Pelvis / Haunch (pivot at lumbar x=70, y=38, facing +X right)
render_spline_part(
    "dog_pelvis", 96, 80,
    [
        (16, 30), (30, 18), (50, 16), (72, 20),
        (82, 34), (78, 52), (62, 58), (44, 62),
        (26, 66), (14, 54), (12, 40),
    ],
    extra_shapes=[
        ("ellipse", (56, 20, 86, 54)),
        ("ellipse", (18, 22, 58, 66)),
    ],
    base_rgb=(22, 16, 26),
    rim_rgb=(218, 148, 96),
    rim_strength=0.62,
    grad_strength=0.22,
)

# Wedge-shaped Indian Pariah Dog Head (pivot at neck base x=28, y=56, facing +X right)
render_spline_part(
    "dog_head", 112, 76,
    [
        (14, 48), (18, 28), (34, 14), (52, 16),
        (68, 26), (92, 32), (102, 38), (98, 45),
        (84, 50), (66, 54), (48, 60), (32, 64),
        (18, 60),
    ],
    extra_shapes=[
        # Smooth circular neck base cap
        ("ellipse", (12, 32, 42, 64)),
    ],
    base_rgb=(22, 16, 26),
    rim_rgb=(234, 166, 108),
    rim_strength=0.72,
    grad_strength=0.26,
)

# Semi-pricked graceful curved Indie dog ear (pivot at base x=28, y=54)
render_spline_part(
    "dog_ear", 56, 64,
    [
        (18, 56), (16, 36), (22, 14), (30, 8),
        (36, 22), (38, 42), (34, 56),
    ],
    extra_shapes=[
        ("ellipse", (16, 46, 36, 62)),
    ],
    base_rgb=(20, 14, 24),
    rim_rgb=(230, 162, 104),
    rim_strength=0.65,
    grad_strength=0.22,
)


# ============================================================
# VISUAL AUDIT SHEET — Inspect all organic parts & assembled silhouettes!
# ============================================================
def make_audit_sheet():
    bg = Image.new("RGBA", (1280, 680), (218, 168, 120, 255))
    d = ImageDraw.Draw(bg)
    parts = [
        "yudhi_head", "yudhi_torso", "yudhi_dhoti", "yudhi_shawl_wrap",
        "dog_chest", "dog_pelvis", "dog_head", "dog_ear",
    ]
    for i, name in enumerate(parts):
        im = Image.open(os.path.join(OUT_DIR, f"{name}.png")).convert("RGBA")
        x = (i % 4) * 310 + 35
        y = (i // 4) * 320 + 30
        d.rounded_rectangle((x - 8, y - 8, x + 260, y + 250), radius=12, outline=(70, 38, 22, 150), width=2)
        im_show = im.copy()
        im_show.thumbnail((230, 220))
        bg.alpha_composite(im_show, (x + (250 - im_show.width) // 2, y + (235 - im_show.height) // 2))
        d.text((x + 6, y + 260), f"{name}  {im.size}", fill=(34, 18, 12, 255))
    out_path = "/working_dir/c_438773081fe897d6/artifacts/file_generation/ttl=63d/intermediate/organic_chars_audit.png"
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bg.save(out_path)
    print("Saved audit sheet:", out_path)


if __name__ == "__main__":
    make_audit_sheet()
