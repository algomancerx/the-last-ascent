# The Last Ascent

An atmospheric 2D silhouette mobile game built in **Godot 4.3 (`gl_compatibility`, Mobile renderer, `1920x1080` expand aspect)** inspired by the *Mahaprasthanika Parva* and *Svargarohanika Parva* of the Mahabharata.

## Full 6-Chapter Pilgrimage (`163,400 px` | `~71 min` First-Time Playtime)

| Chapter | Title | Biome | Length | Est. First-Time | Signature Mechanics |
| --- | --- | --- | --- | --- | --- |
| I | **Hastinapura** | Twilight Palace & Road East | `11,400 px` | `~8 min` | Crown renunciation, diya relight, lintel push, dog reunion |
| II | **Lauhitya** | Monsoon Red River Basin | `32,000 px` | `~12 min` | Ferry rafts, bobbing lotus & sinking reeds, mud drag, monsoon gusts |
| III | **Dwaraka** | Submerged Golden City | `32,000 px` | `~13 min` | Receding tide cycle, water geysers, conch-bell resonance bridges, Gandiva shrine |
| IV | **Himavat** | Cedar Forests & High Snow | `34,000 px` | `~14 min` | Periodic blizzard gusts + cairn windbreaks, low-friction glare ice, rolling boulders + alcoves |
| V | **Meru** | Cold Desert & Glass Peak | `32,000 px` | `~14 min` | Crumbling slate ledges, thermal updrafts, mirage ledges (reveal via dog bark or pause), 5 resting stones |
| VI | **Svarga** | Cloud-Steps & Naraka Test | `22,000 px` | `~10 min` | Dog-proximity cloud-steps, Indra's chariot & the Dog Test, Naraka clarity walk, 3 endings + Epilogue |

**Totals**: `163,400 px` of playable terrain (`12.10 min` uninterrupted pure walking at `225 px/s`, `~71.0 min` realistic first-time completion across puzzles, tide/wind/boulder waits, shrines, and story beats).

## Key Features
- **Organic Bezier Silhouette Characters**: 4x-supersampled silhouettes with Sobel 2D normal maps, analytical 2-bone Law of Cosines IK, Verlet cloth/tail physics, and reactive Indian Pariah dog companion AI.
- **Mobile-First Controls**: Left-half floating touch drag (`10 px` deadzone), right-half jump with variable height + coyote time, context interact/bark ring, keyboard fallback (`A/D`, `Space/W`, `E`).
- **Silent Dharma System & 3 Endings**: Tracked invisibly across all 6 chapters (`DharmaState`) with persistent JSON saves, chapter select, pause/settings overlays, and a full Pilgrimage Summary epilogue (*Dawn Beyond the Mountain*, *A Quiet Ember in the Sky*, or *The Empty Golden Hall*).
- **Original Procedural Art & Audio**: Custom `gl_compatibility`-safe shaders (`sky_biome.gdshader`, `water_surface.gdshader`, `mirage_shimmer.gdshader`), unique parallax silhouette art per biome, 6 looping raga music tracks, 6 ambience beds, and 27 WAV SFX.

## Verification
- `python3 tools/validate_godot_project.py` (458 `res://` refs, 17 GDScripts, 6 GDShaders, 67 PNGs, 40 audio files, 0 errors)
- `python3 tools/verify_reachability_and_playtime.py` (reachability audit & playtime math)
- `Godot_v4.3-stable_linux.x86_64 --headless --path . --import` & 60-frame headless smoke tests across all 6 chapters (0 script/parse/runtime errors)
