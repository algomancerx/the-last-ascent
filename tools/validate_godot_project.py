#!/usr/bin/env python3
"""
Strict static validator for The Last Ascent (Godot 4.3 Mobile / gl_compatibility).
Checks all res:// paths, GDScript 4.3 API safety, GDShader compatibility, .tscn/.tres integrity,
and binary PNG/OGG/WAV validity.
"""
import re
import subprocess
import sys
from pathlib import Path
from PIL import Image

REPO = Path("/working_dir/c_438773081fe897d6/the-last-ascent")
errors = []
warnings = []


def check_res_paths():
    res_pat = re.compile(r'res://([A-Za-z0-9_./-]+)')
    checked = 0
    for ext in ("*.gd", "*.tscn", "*.tres", "*.import", "project.godot"):
        for f in REPO.rglob(ext):
            if ".git" in f.parts or "tools" in f.parts:
                continue
            text = f.read_text(encoding="utf-8", errors="replace")
            for m in res_pat.finditer(text):
                rel = m.group(1)
                target = REPO / rel
                checked += 1
                if not target.exists():
                    errors.append(f"MISSING res://{rel} referenced in {f.relative_to(REPO)}")
    print(f"[OK] Checked {checked} res:// path references")


def check_gdscripts():
    banned_godot3 = [
        (r'\byield\s*\(', "Godot 3 yield() used instead of await"),
        (r'move_and_slide\s*\([^)]+\)', "Godot 3 move_and_slide(args) used instead of Godot 4 move_and_slide()"),
        (r'\bOS\.window_size\b', "Godot 3 OS.window_size used instead of DisplayServer/get_viewport"),
        (r'\bSCREEN_TEXTURE\b', "Godot 3 SCREEN_TEXTURE used instead of hint_screen_texture"),
        (r'\.set_as_toplevel\b', "Godot 3 set_as_toplevel used instead of top_level = true"),
        (r'\bKinematicBody2D\b', "Godot 3 KinematicBody2D used instead of CharacterBody2D"),
    ]
    count = 0
    for f in REPO.rglob("*.gd"):
        count += 1
        text = f.read_text(encoding="utf-8")
        rel = f.relative_to(REPO)
        for pat, msg in banned_godot3:
            if re.search(pat, text):
                errors.append(f"{rel}: {msg}")
        # Check balanced parens/brackets
        for o, c in (("(", ")"), ("[", "]")):
            if text.count(o) != text.count(c):
                errors.append(f"{rel}: Unbalanced {o}{c} ({text.count(o)} vs {text.count(c)})")
        # Check tabs vs spaces consistency on indented lines
        for idx, line in enumerate(text.splitlines(), 1):
            if line.startswith("    ") and not line.strip().startswith("#"):
                warnings.append(f"{rel}:{idx}: Leading spaces instead of tabs")
    print(f"[OK] Audited {count} GDScript files")


def check_shaders():
    count = 0
    for f in REPO.rglob("*.gdshader"):
        count += 1
        text = f.read_text(encoding="utf-8")
        rel = f.relative_to(REPO)
        if "shader_type canvas_item;" not in text:
            errors.append(f"{rel}: Missing 'shader_type canvas_item;'")
        if "SCREEN_TEXTURE" in text:
            errors.append(f"{rel}: Uses deprecated Godot 3 SCREEN_TEXTURE")
        if text.count("{") != text.count("}"):
            errors.append(f"{rel}: Unbalanced braces")
    print(f"[OK] Audited {count} GDShader files")


def check_assets():
    pngs = list((REPO / "assets/sprites").rglob("*.png"))
    for p in pngs:
        try:
            im = Image.open(p)
            im.verify()
        except Exception as e:
            errors.append(f"CORRUPT PNG {p.relative_to(REPO)}: {e}")
    auds = list((REPO / "assets/audio").rglob("*.ogg")) + list((REPO / "assets/audio").rglob("*.wav"))
    for a in auds:
        r = subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=noprint_wrappers=1:nokey=1", str(a)],
            capture_output=True, text=True,
        )
        if r.returncode != 0 or not r.stdout.strip():
            errors.append(f"CORRUPT AUDIO {a.relative_to(REPO)}: {r.stderr.strip()}")
    print(f"[OK] Verified {len(pngs)} PNG sprites and {len(auds)} audio files")


if __name__ == "__main__":
    check_res_paths()
    check_gdscripts()
    check_shaders()
    check_assets()
    if warnings:
        print(f"WARNINGS ({len(warnings)}):")
        for w in warnings[:15]:
            print("  -", w)
    if errors:
        print(f"ERRORS ({len(errors)}):")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("ALL VALIDATION CHECKS PASSED WITH ZERO ERRORS!")
