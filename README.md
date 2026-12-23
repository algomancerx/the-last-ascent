# The Last Ascent

Godot 4.3+ mobile game repository (Path B colored 2D silhouettes, Android + iOS first).

## Project Structure

- `scenes/` — Scene files (`.tscn`), starting with `scenes/main.tscn`
- `scripts/` — GDScript files
- `assets/sprites/` — 2D sprites and silhouette assets
- `assets/audio/` — Sound effects and music
- `shaders/` — Custom shaders
- `autoload/` — Autoload singletons
- `patches/` — Incoming `.patch` files

## Local Android Debug Export

If building locally with Godot 4.3+ and Android export templates installed:

```bash
godot --headless --export-debug "Android" build/the-last-ascent-debug.apk
```
