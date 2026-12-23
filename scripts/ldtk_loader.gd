class_name LDtkLoader
extends RefCounted

## Zero-dependency LDtk (.ldtk JSON) level loader for ChapterBase.
## Converts IntGrid terrain runs into contoured ChapterBase slabs and maps
## LDtk Entity instances (PlayerSpawn, Checkpoint, Shrine, MovingRaft,
## MiragePlatform, PushBlock, ThermalUpdraft, PrayerFlags, WaterBand, ExitGate)
## directly into playable chapter geometry and mechanics.


static func load_into_chapter(chapter: ChapterBase, ldtk_path: String, level_identifier: String = "") -> Dictionary:
	if not FileAccess.file_exists(ldtk_path):
		push_error("LDtkLoader: File not found: %s" % ldtk_path)
		return {"ok": false, "error": "file_not_found"}

	var raw_text := FileAccess.get_file_as_string(ldtk_path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_error("LDtkLoader: Invalid JSON in %s" % ldtk_path)
		return {"ok": false, "error": "invalid_json"}

	var data: Dictionary = parsed
	var levels: Array = data.get("levels", [])
	if levels.is_empty():
		return {"ok": false, "error": "no_levels"}

	var target_level: Dictionary = levels[0]
	if level_identifier != "":
		for lv in levels:
			if lv is Dictionary and str(lv.get("identifier", "")) == level_identifier:
				target_level = lv
				break

	var world_x := float(target_level.get("worldX", 0.0))
	var world_y := float(target_level.get("worldY", 0.0))
	var px_wid := float(target_level.get("pxWid", 3200.0))
	if px_wid > 0.0:
		chapter.world_width = maxf(chapter.world_width, world_x + px_wid)

	var slabs_built: int = 0
	var entities_built: int = 0
	var layers: Array = target_level.get("layerInstances", [])

	for layer in layers:
		if not (layer is Dictionary):
			continue
		var ltype := str(layer.get("__type", ""))
		var grid_size := float(layer.get("__gridSize", 64.0))
		var c_wid := int(layer.get("__cWid", 0))
		var c_hei := int(layer.get("__cHei", 0))

		if ltype == "IntGrid" and c_wid > 0 and c_hei > 0:
			var csv: Array = layer.get("intGridCsv", [])
			slabs_built += _build_intgrid_slabs(chapter, csv, c_wid, c_hei, grid_size, world_x, world_y)
		elif ltype == "Entities":
			var ents: Array = layer.get("entityInstances", [])
			entities_built += _build_entities(chapter, ents, world_x, world_y)

	return {
		"ok": true,
		"level_id": str(target_level.get("identifier", "")),
		"slabs": slabs_built,
		"entities": entities_built,
	}


static func _build_intgrid_slabs(chapter: ChapterBase, csv: Array, c_wid: int, c_hei: int, grid_size: float, ox: float, oy: float) -> int:
	if csv.size() < c_wid * c_hei:
		return 0
	var count: int = 0
	# Merge contiguous horizontal IntGrid runs per row for clean minimal colliders
	for row in range(c_hei):
		var col := 0
		while col < c_wid:
			var val := int(csv[row * c_wid + col])
			if val <= 0:
				col += 1
				continue
			var run_start := col
			while col < c_wid and int(csv[row * c_wid + col]) == val:
				col += 1
			var run_len := col - run_start
			var sx := ox + float(run_start) * grid_size
			var sw := float(run_len) * grid_size
			var sy := oy + float(row) * grid_size
			var surface := "normal"
			if val == 2:
				surface = "ice"
			elif val == 3:
				surface = "mud"
			chapter.add_slab(sx, sw, sy, grid_size, Color(-1, 0, 0), Color(-1, 0, 0), surface)
			count += 1
	return count


static func _field_val(ent: Dictionary, field_id: String, default_val: Variant) -> Variant:
	var fields: Array = ent.get("fieldInstances", [])
	for f in fields:
		if f is Dictionary and str(f.get("__identifier", "")) == field_id:
			var v: Variant = f.get("__value", default_val)
			return default_val if v == null else v
	return default_val


static func _build_entities(chapter: ChapterBase, ents: Array, ox: float, oy: float) -> int:
	var count: int = 0
	for ent in ents:
		if not (ent is Dictionary):
			continue
		var eid := str(ent.get("__identifier", ""))
		var px_arr: Array = ent.get("px", [0, 0])
		var ex := ox + float(px_arr[0])
		var ey := oy + float(px_arr[1])
		var ew := float(ent.get("width", 128.0))
		var eh := float(ent.get("height", 64.0))

		match eid:
			"PlayerSpawn":
				chapter.spawn_x = ex
				chapter.spawn_y = ey
				count += 1
			"Checkpoint":
				var col_hex := str(_field_val(ent, "color", "#F2B859"))
				chapter.add_checkpoint(ex, ey, Color(col_hex))
				count += 1
			"Shrine":
				var tex := str(_field_val(ent, "texture", ""))
				var whisper := str(_field_val(ent, "whisper", ""))
				var flag := str(_field_val(ent, "flag", ""))
				var col_hex := str(_field_val(ent, "color", "#F2C775"))
				chapter.add_shrine(ex, ey, tex, whisper, flag, Color(col_hex))
				count += 1
			"MovingRaft":
				var end_x := ex + float(_field_val(ent, "travel_px", 480.0))
				var speed := float(_field_val(ent, "speed", 84.0))
				chapter.add_moving_raft(ex, end_x, ey, maxf(160.0, ew), speed)
				count += 1
			"MiragePlatform":
				var solid := bool(_field_val(ent, "is_solid", true))
				chapter.add_mirage_platform(ex, ey, maxf(120.0, ew), solid)
				count += 1
			"PushBlock":
				var min_x := ex - float(_field_val(ent, "left_range", 240.0))
				var max_x := ex + float(_field_val(ent, "right_range", 240.0))
				chapter.add_push_block(ex, ey, maxf(64.0, ew), maxf(56.0, eh), min_x, max_x)
				count += 1
			"ThermalUpdraft":
				chapter.add_thermal_updraft(ex, ey, maxf(96.0, ew), maxf(240.0, eh))
				count += 1
			"PrayerFlags":
				chapter.add_prayer_flag_line(ex, ex + maxf(180.0, ew), ey, 24.0)
				count += 1
			"WaterBand":
				var surf_hex := str(_field_val(ent, "surface_color", "#1E4C58"))
				var deep_hex := str(_field_val(ent, "deep_color", "#0A1B24"))
				var crest_hex := str(_field_val(ent, "crest_color", "#7ED6CC"))
				chapter.add_water_band(ex, ex + maxf(240.0, ew), ey, ey - 10.0, ey + 10.0, Color(surf_hex), Color(deep_hex), Color(crest_hex))
				count += 1
			"ExitGate":
				var col_hex := str(_field_val(ent, "color", "#F5C672"))
				chapter.add_exit_gate(ex, ey, Color(col_hex))
				count += 1
	return count
