# LDtk Level Authoring Guide for *The Last Ascent*

`scripts/ldtk_loader.gd` (`LDtkLoader`) lets you design new rooms or rework existing chapters visually in **LDtk (Level Designer Toolkit)** and load them directly into any `ChapterBase` scene with zero external plugins:

```gdscript
var stats := LDtkLoader.load_into_chapter(self, "res://levels/sample_room.ldtk", "Sanctuary_Sample_Room")
```

## Supported Layers
1. **`IntGrid` layer** (`__gridSize`: 64 px recommended):
   - Value `1`: Contoured stone/earth terrain (`normal` surface)
   - Value `2`: Glacial ice terrain (`ice` surface)
   - Value `3`: Monsoon riverbank mud (`mud` surface)
   - Contiguous horizontal runs are automatically merged into minimal `StaticBody2D` slabs with organic top silhouettes.

2. **`Entities` layer**:
   - `PlayerSpawn`
   - `Checkpoint` (`color`)
   - `Shrine` (`texture`, `whisper`, `flag`, `color`)
   - `MovingRaft` (`travel_px`, `speed`)
   - `MiragePlatform` (`is_solid`)
   - `PushBlock` (`left_range`, `right_range`)
   - `ThermalUpdraft`
   - `PrayerFlags`
   - `WaterBand` (`surface_color`, `deep_color`, `crest_color`)
   - `ExitGate` (`color`)
