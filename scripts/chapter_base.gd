class_name ChapterBase
extends Node2D

@export var chapter_num: int = 2
@export var world_width: float = 32000.0
@export var spawn_x: float = 200.0
@export var spawn_y: float = 760.0
@export var fall_kill_y: float = 1120.0
@export var ground_fill_color: Color = Color(0.05, 0.04, 0.06, 1.0)
@export var ground_rim_color: Color = Color(0.45, 0.42, 0.52, 0.85)
@export var default_surface: String = "stone"
@export var warmth_enabled: bool = false
@export var exit_x: float = 31600.0

var sky_mat: ShaderMaterial
var mist_mat: ShaderMaterial
var unshaded_mat: CanvasItemMaterial
var camera: CinematicCamera
var player: Yudhishthira
var dog: PariahDog
var touch: TouchControls
var ui: GameUI

var in_gameplay: bool = false
var chapter_ended: bool = false
var active_checkpoint: Vector2 = Vector2(200.0, 760.0)
var _respawning: bool = false
var _transitioning: bool = false
var _elapsed_t: float = 0.0
var _pause_still_timer: float = 0.0
var _shrine_hold_timer: float = 0.0
var _reveal_cooldown: float = 0.0
var _warmth: float = 100.0
var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _dog_mirage_alert_cd: float = 0.0

# Dynamic mechanic registries
var _checkpoints: Array[Dictionary] = []
var _shrines: Array[Dictionary] = []
var _rafts: Array[Dictionary] = []
var _bob_plats: Array[Dictionary] = []
var _crumble_plats: Array[Dictionary] = []
var _updrafts: Array[Dictionary] = []
var _mirages: Array[Dictionary] = []
var _bell_gates: Array[Dictionary] = []
var _paired_bell_gates: Array[Dictionary] = []
var _push_blocks: Array[Dictionary] = []
var _cloud_steps: Array[Dictionary] = []
var _boulders: Array[Dictionary] = []
var _water_bands: Array[Dictionary] = []
var _surface_zones: Array[Dictionary] = []
var _camera_zones: Array[Dictionary] = []
var _char_atmo_cfg: Dictionary = {}
var _drifting_lanterns: Array[Dictionary] = []
var _darting_fish: Array[Dictionary] = []
var _prayer_flags: Array[Dictionary] = []
var _pandava_ribbons: Array[Dictionary] = []
var _current_wind_factor: float = 0.35
var _wind_cfg: Dictionary = {}
var _windbreaks: Array[Vector2] = []
var _boulder_shelters: Array[Vector2] = []
var _weather_particles: CPUParticles2D
var _canvas_mod: CanvasModulate
var _exit_rect: ColorRect
var _glow_tex: Texture2D
var _shared_glow_mat: CanvasItemMaterial
var _chapter_lights: Array[PointLight2D] = []
var _far_sprite: Sprite2D
var _mid_sprite: Sprite2D
var _footprint_pool: Array[Sprite2D] = []
var _footprint_cursor: int = 0
var _footprint_tex: Texture2D
var _prompt_ring: _WorldPromptRing

const CHAPTER_SCENES := {
	1: "res://scenes/main.tscn",
	2: "res://scenes/chapter2_lauhitya.tscn",
	3: "res://scenes/chapter3_dwaraka.tscn",
	4: "res://scenes/chapter4_himavat.tscn",
	5: "res://scenes/chapter5_meru.tscn",
	6: "res://scenes/chapter6_svarga.tscn",
}


func _ready() -> void:
	unshaded_mat = CanvasItemMaterial.new()
	unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow_tex = load("res://assets/sprites/ch6_svarga/fx_radial_glow_256.png") as Texture2D
	_shared_glow_mat = CanvasItemMaterial.new()
	_shared_glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shared_glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if ResourceLoader.exists("res://assets/sprites/fx/fx_footprint_soft.png"):
		_footprint_tex = load("res://assets/sprites/fx/fx_footprint_soft.png") as Texture2D

	_canvas_mod = CanvasModulate.new()
	_canvas_mod.color = Color(0.84, 0.84, 0.88, 1.0)
	add_child(_canvas_mod)

	_build_sky_layer()
	_build_world()
	_build_characters()
	_build_prompt_ring()
	_build_post_fx()
	_build_ui_and_controls()

	DharmaState.set_chapter(chapter_num, false)
	var saved_x := DharmaState.get_checkpoint(chapter_num)
	if saved_x > spawn_x + 40.0 and saved_x < exit_x - 200.0:
		active_checkpoint = Vector2(saved_x, _find_ground_y(saved_x, spawn_y))
	else:
		active_checkpoint = Vector2(spawn_x, spawn_y)
	player.global_position = active_checkpoint + Vector2(0, -10)
	dog.global_position = active_checkpoint + Vector2(-72, -10)

	AudioManager.current_surface = default_surface
	AudioManager.play_chapter_soundscape(chapter_num, false)
	_begin_gameplay()


func _build_world() -> void:
	pass


func _chapter_update(_delta: float, _px: float, _py: float) -> void:
	pass


func _build_sky_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)

	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky_biome.gdshader")
	rect.material = sky_mat
	layer.add_child(rect)


func setup_sky(top_c: Color, mid_c: Color, hor_c: Color, sun_c: Color, sun_pos: Vector2 = Vector2(0.76, 0.58), stars: float = 0.25, sun_str: float = 0.35) -> void:
	sky_mat.set_shader_parameter("color_top", top_c)
	sky_mat.set_shader_parameter("color_mid", mid_c)
	sky_mat.set_shader_parameter("color_horizon", hor_c)
	sky_mat.set_shader_parameter("sun_color", sun_c)
	sky_mat.set_shader_parameter("sun_pos", sun_pos)
	sky_mat.set_shader_parameter("star_strength", stars)
	sky_mat.set_shader_parameter("sun_strength", sun_str)


func setup_parallax(far_path: String, far_y: float, far_scale: float, mid_path: String, mid_y: float, mid_scale: float, fg_path: String = "", mist_tint: Color = Color(0.75, 0.72, 0.78, 0.20)) -> void:
	if ResourceLoader.exists(far_path):
		var far_p := Parallax2D.new()
		far_p.scroll_scale = Vector2(far_scale, 0.04)
		far_p.repeat_size = Vector2(2048, 0)
		far_p.repeat_times = 4
		far_p.follow_viewport = true
		far_p.z_index = -50
		add_child(far_p)
		var fsp := Sprite2D.new()
		fsp.texture = load(far_path)
		fsp.centered = false
		fsp.position = Vector2(0, far_y)
		fsp.material = unshaded_mat
		fsp.light_mask = 2
		far_p.add_child(fsp)
		_far_sprite = fsp

	# Scrolling atmospheric mist between far & mid layers
	if ResourceLoader.exists("res://shaders/scrolling_mist.gdshader") and ResourceLoader.exists("res://assets/sprites/fx/fx_noise_fog.png"):
		var mist_p := Parallax2D.new()
		mist_p.scroll_scale = Vector2(0.22, 0.06)
		mist_p.repeat_size = Vector2(1920, 0)
		mist_p.repeat_times = 4
		mist_p.follow_viewport = true
		mist_p.z_index = -38
		add_child(mist_p)
		var mist_r := ColorRect.new()
		mist_r.size = Vector2(1920, 560)
		mist_r.position = Vector2(0, 320)
		mist_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mist_mat = ShaderMaterial.new()
		mist_mat.shader = load("res://shaders/scrolling_mist.gdshader")
		mist_mat.set_shader_parameter("noise_tex", load("res://assets/sprites/fx/fx_noise_fog.png"))
		mist_mat.set_shader_parameter("fog_color", mist_tint)
		mist_r.material = mist_mat
		mist_r.light_mask = 2
		mist_p.add_child(mist_r)

	if ResourceLoader.exists(mid_path):
		var mid_p := Parallax2D.new()
		mid_p.scroll_scale = Vector2(mid_scale, 0.10)
		mid_p.repeat_size = Vector2(2048, 0)
		mid_p.repeat_times = 4
		mid_p.follow_viewport = true
		mid_p.z_index = -30
		add_child(mid_p)
		var msp := Sprite2D.new()
		msp.texture = load(mid_path)
		msp.centered = false
		msp.position = Vector2(0, mid_y)
		msp.material = unshaded_mat
		msp.light_mask = 2
		mid_p.add_child(msp)
		_mid_sprite = msp

	# Foreground occlusion parallax layer (LIMBO/INSIDE silhouette framing at 1.32x scroll)
	if fg_path != "" and ResourceLoader.exists(fg_path):
		var fg_p := Parallax2D.new()
		fg_p.scroll_scale = Vector2(1.32, 0.16)
		fg_p.repeat_size = Vector2(2048, 0)
		fg_p.repeat_times = 5
		fg_p.follow_viewport = true
		fg_p.z_index = 26
		add_child(fg_p)
		var fgsp := Sprite2D.new()
		fgsp.texture = load(fg_path)
		fgsp.centered = false
		fgsp.position = Vector2(0, 0)
		fgsp.material = unshaded_mat
		fgsp.light_mask = 2
		fg_p.add_child(fgsp)


func set_parallax_tint(far_col: Color, mid_col: Color) -> void:
	if _far_sprite:
		_far_sprite.modulate = far_col
	if _mid_sprite:
		_mid_sprite.modulate = mid_col


func add_god_rays(ray_col: Color = Color(0.98, 0.82, 0.56, 0.08)) -> void:
	var rp := Parallax2D.new()
	rp.scroll_scale = Vector2(0.18, 0.05)
	rp.repeat_size = Vector2(2048, 0)
	rp.repeat_times = 4
	rp.follow_viewport = true
	rp.z_index = -34
	add_child(rp)
	for rx in [340.0, 920.0, 1540.0]:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(rx, -40.0),
			Vector2(rx + 180.0, -40.0),
			Vector2(rx - 140.0, 980.0),
			Vector2(rx - 360.0, 980.0),
		])
		poly.vertex_colors = PackedColorArray([
			Color(ray_col.r, ray_col.g, ray_col.b, ray_col.a),
			Color(ray_col.r, ray_col.g, ray_col.b, ray_col.a * 0.7),
			Color(ray_col.r, ray_col.g, ray_col.b, 0.0),
			Color(ray_col.r, ray_col.g, ray_col.b, 0.0),
		])
		poly.material = _shared_glow_mat
		poly.light_mask = 2
		rp.add_child(poly)


func add_bedrock_underlay(col: Color, top_y: float = 1040.0) -> void:
	var r := ColorRect.new()
	r.position = Vector2(-1200, top_y)
	r.size = Vector2(world_width + 2400, 1400)
	r.color = col
	r.z_index = -8
	r.material = unshaded_mat
	add_child(r)


func add_camera_zone(x_start: float, x_end: float, zoom_val: float, offset_y: float = -135.0) -> void:
	_camera_zones.append({
		"x1": x_start,
		"x2": x_end,
		"zoom": zoom_val,
		"offset_y": offset_y,
	})


func _make_point_light(pos: Vector2, col: Color, energy: float = 1.25, tex_scale: float = 2.2) -> PointLight2D:
	var pl := PointLight2D.new()
	pl.texture = _glow_tex
	pl.position = pos
	pl.color = col
	pl.energy = energy
	pl.texture_scale = tex_scale
	pl.blend_mode = Light2D.BLEND_MODE_ADD
	pl.range_item_cull_mask = 1
	pl.z_index = 4
	_chapter_lights.append(pl)
	return pl


func _make_glow(pos: Vector2, col: Color, scale_val: float = 1.1, alpha: float = 0.42) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _glow_tex
	sp.position = pos
	sp.scale = Vector2(scale_val, scale_val)
	sp.modulate = Color(col.r, col.g, col.b, alpha)
	sp.material = _shared_glow_mat
	sp.z_index = 3
	return sp


func _make_organic_slab_polygon(width: float, depth: float, seed_val: float, bevel: float = 16.0) -> PackedVector2Array:
	var hw := width * 0.5
	var hd := depth * 0.5
	var pts := PackedVector2Array()
	var steps := clampi(int(width / 64.0), 4, 32)
	# Beveled left shoulder + organic subtle undulating top contour
	pts.append(Vector2(-hw - bevel * 0.3, -hd + bevel))
	pts.append(Vector2(-hw + bevel * 0.6, -hd + 2.0))
	for i in range(1, steps):
		var u := float(i) / float(steps)
		var lx := lerpf(-hw + bevel * 0.6, hw - bevel * 0.6, u)
		var relief := sin(u * PI * 3.0 + seed_val) * 3.2 + cos(u * PI * 7.0 + seed_val * 1.7) * 1.8
		pts.append(Vector2(lx, -hd + relief))
	pts.append(Vector2(hw - bevel * 0.6, -hd + 2.0))
	pts.append(Vector2(hw + bevel * 0.3, -hd + bevel))
	# Tapered rock base
	pts.append(Vector2(hw + bevel * 0.6, hd))
	pts.append(Vector2(-hw - bevel * 0.6, hd))
	return pts


func add_slab(x_start: float, width: float, top_y: float, depth: float = 920.0, fill_c: Color = Color(-1, 0, 0), rim_c: Color = Color(-1, 0, 0), surface: String = "normal") -> StaticBody2D:
	var fc := ground_fill_color if fill_c.r < 0.0 else fill_c
	var rc := ground_rim_color if rim_c.r < 0.0 else rim_c

	var sb := StaticBody2D.new()
	sb.position = Vector2(x_start + width * 0.5, top_y + depth * 0.5)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, depth)
	cs.shape = sh
	sb.add_child(cs)
	add_child(sb)

	# Contoured organic rock/ice/mud silhouette polygon (no flat ColorRect!)
	var poly := Polygon2D.new()
	var seed_v := x_start * 0.013
	poly.polygon = _make_organic_slab_polygon(width, depth, seed_v, minf(18.0, width * 0.14))
	poly.color = fc
	poly.z_index = 0
	sb.add_child(poly)

	# Contoured surface rim highlight following the exact organic top ridge
	var rim := Line2D.new()
	var full_pts := poly.polygon
	var rim_pts := PackedVector2Array()
	for i in range(1, full_pts.size() - 3):
		rim_pts.append(full_pts[i])
	rim.points = rim_pts
	rim.width = 5.5 if surface != "ice" else 8.0
	rim.default_color = rc
	rim.antialiased = true
	rim.z_index = 1
	sb.add_child(rim)

	if surface != "normal":
		_surface_zones.append({
			"x1": x_start,
			"x2": x_start + width,
			"y": top_y,
			"type": surface,
		})
	return sb


func _find_ground_y(x_pos: float, fallback_y: float) -> float:
	for cp in _checkpoints:
		if absf(float(cp["x"]) - x_pos) < 120.0:
			return float(cp["y"]) - 20.0
	return fallback_y


func add_checkpoint(x: float, y: float, glow_col: Color = Color(0.95, 0.72, 0.35)) -> void:
	# Carved stone plinth silhouette
	var plinth := Polygon2D.new()
	plinth.position = Vector2(x, y)
	plinth.polygon = PackedVector2Array([
		Vector2(-16, 0), Vector2(-11, -46), Vector2(-18, -54),
		Vector2(18, -54), Vector2(11, -46), Vector2(16, 0)
	])
	plinth.color = Color(0.08, 0.07, 0.11, 1.0)
	plinth.z_index = 2
	add_child(plinth)

	var flame := Polygon2D.new()
	flame.position = Vector2(x, y - 56)
	flame.polygon = PackedVector2Array([Vector2(-7, 2), Vector2(0, -18), Vector2(7, 2)])
	flame.color = Color(glow_col.r, glow_col.g, glow_col.b, 0.35)
	flame.z_index = 3
	add_child(flame)

	var glow := _make_glow(Vector2(x, y - 62), glow_col, 0.9, 0.0)
	add_child(glow)
	var light := _make_point_light(Vector2(x, y - 66), glow_col, 0.25, 2.1)
	add_child(light)

	_checkpoints.append({
		"x": x,
		"y": y,
		"active": false,
		"flame": flame,
		"glow": glow,
		"light": light,
		"col": glow_col,
	})


func add_shrine(x: float, y: float, tex_path: String, whisper: String, flag_name: String = "", glow_col: Color = Color(0.95, 0.78, 0.46), dog_bond: bool = false, scale_v: float = 0.85, is_resting_stone: bool = false) -> void:
	if tex_path != "" and ResourceLoader.exists(tex_path):
		var sp := Sprite2D.new()
		var tex := ArtFactory.make_lit_texture(tex_path)
		sp.texture = tex
		var th := float(tex.get_height()) if tex else 140.0
		sp.position = Vector2(x, y - th * 0.5 * scale_v + 4.0)
		sp.scale = Vector2(scale_v, scale_v)
		sp.z_index = 2
		add_child(sp)
	var glow := _make_glow(Vector2(x, y - 64), glow_col, 1.4, 0.22)
	add_child(glow)
	var light := _make_point_light(Vector2(x, y - 72), glow_col, 0.95, 2.8)
	add_child(light)
	_shrines.append({
		"x": x,
		"y": y,
		"whisper": whisper,
		"flag": flag_name,
		"is_choice": flag_name != "",
		"is_resting_stone": is_resting_stone,
		"stone_id": tex_path.get_file().get_basename(),
		"dog_bond": dog_bond,
		"triggered": false,
		"glow": glow,
		"light": light,
	})


func add_push_block(x: float, y: float, width: float = 76.0, height: float = 68.0, min_x: float = 0.0, max_x: float = 32000.0) -> void:
	var body := CharacterBody2D.new()
	body.position = Vector2(x, y - height * 0.5)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, height)
	cs.shape = sh
	body.add_child(cs)
	var poly := Polygon2D.new()
	var hw := width * 0.5
	var hh := height * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-hw, hh), Vector2(-hw + 4, -hh + 4), Vector2(hw - 4, -hh + 4), Vector2(hw, hh)
	])
	poly.color = Color(0.14, 0.13, 0.18, 1.0)
	body.add_child(poly)
	var rim := Line2D.new()
	rim.points = PackedVector2Array([Vector2(-hw + 4, -hh + 4), Vector2(hw - 4, -hh + 4)])
	rim.width = 4.5
	rim.default_color = Color(0.86, 0.72, 0.52, 0.85)
	body.add_child(rim)
	add_child(body)
	_push_blocks.append({
		"body": body,
		"start_pos": body.position,
		"width": width,
		"height": height,
		"min_x": min_x,
		"max_x": max_x,
	})


func add_moving_raft(x_start: float, x_end: float, y: float, width: float = 240.0, speed: float = 82.0, bob_amp: float = 7.0, bob_period: float = 2.8, fill_c: Color = Color(0.16, 0.10, 0.08)) -> void:
	var body := AnimatableBody2D.new()
	body.position = Vector2(x_start + width * 0.5, y)
	body.sync_to_physics = true
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 28.0)
	cs.shape = sh
	body.add_child(cs)
	var hw := width * 0.5
	var hull := Polygon2D.new()
	hull.polygon = PackedVector2Array([
		Vector2(-hw - 14, -14), Vector2(hw + 14, -14), Vector2(hw - 8, 14), Vector2(-hw + 8, 14)
	])
	hull.color = fill_c
	body.add_child(hull)
	# Lantern mast on raft with real PointLight2D!
	var mast := Line2D.new()
	mast.points = PackedVector2Array([Vector2(-hw * 0.45, -14), Vector2(-hw * 0.45, -104), Vector2(-hw * 0.45 + 24, -96)])
	mast.width = 5.0
	mast.default_color = Color(0.14, 0.09, 0.08, 1.0)
	body.add_child(mast)
	body.add_child(_make_point_light(Vector2(-hw * 0.45 + 24, -84), Color("#F2B86B"), 1.05, 1.9))
	add_child(body)

	_rafts.append({
		"body": body,
		"x_min": x_start + width * 0.5,
		"x_max": x_end - width * 0.5,
		"base_y": y,
		"speed": speed,
		"dir": 1.0,
		"bob_amp": bob_amp,
		"bob_period": bob_period,
		"active": false,
		"width": width,
	})


func add_bobbing_platform(x: float, y: float, width: float = 135.0, amp: float = 14.0, period: float = 3.2, phase: float = 0.0, sinks: bool = false, fill_c: Color = Color(0.15, 0.14, 0.16)) -> void:
	var body := AnimatableBody2D.new()
	body.position = Vector2(x + width * 0.5, y)
	body.sync_to_physics = true
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 24.0)
	cs.shape = sh
	body.add_child(cs)
	var hw := width * 0.5
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array([
		Vector2(-hw - 8, -4), Vector2(-hw + 12, -12), Vector2(hw - 12, -12),
		Vector2(hw + 8, -4), Vector2(hw - 18, 12), Vector2(-hw + 18, 12)
	])
	vis.color = fill_c
	body.add_child(vis)
	var rim := Line2D.new()
	rim.points = PackedVector2Array([Vector2(-hw + 10, -11), Vector2(hw - 10, -11)])
	rim.width = 4.0
	rim.default_color = Color(0.75, 0.62, 0.52, 0.88) if not sinks else Color(0.86, 0.52, 0.34, 0.88)
	vis.add_child(rim)
	add_child(body)

	_bob_plats.append({
		"body": body,
		"col": cs,
		"vis": vis,
		"base_y": y,
		"x_center": x + width * 0.5,
		"width": width,
		"amp": amp,
		"period": period,
		"phase": phase,
		"sinks": sinks,
		"state": "idle",
		"timer": 0.0,
	})


func add_crumbling_slate(x: float, y: float, width: float = 160.0, shake_sec: float = 0.58, respawn_sec: float = 2.4, fill_c: Color = Color(0.08, 0.08, 0.16)) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x + width * 0.5, y + 12.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 24.0)
	cs.shape = sh
	body.add_child(cs)
	var hw := width * 0.5
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array([
		Vector2(-hw, -10), Vector2(hw, -10), Vector2(hw - 14, 14), Vector2(4, 18), Vector2(-hw + 16, 12)
	])
	vis.color = fill_c
	body.add_child(vis)
	var rim := Line2D.new()
	rim.points = PackedVector2Array([Vector2(-hw, -10), Vector2(hw, -10)])
	rim.width = 4.0
	rim.default_color = Color(0.62, 0.60, 0.80, 0.90)
	vis.add_child(rim)
	add_child(body)

	_crumble_plats.append({
		"body": body,
		"col": cs,
		"vis": vis,
		"x_center": x + width * 0.5,
		"y_top": y,
		"width": width,
		"shake_sec": shake_sec,
		"respawn_sec": respawn_sec,
		"state": "idle",
		"timer": 0.0,
	})


func add_thermal_updraft(x: float, bottom_y: float, width: float = 115.0, height: float = 340.0, target_vy: float = -390.0, cycle_on: float = 4.2, cycle_off: float = 1.6, phase: float = 0.0, col: Color = Color(0.24, 0.95, 0.88, 0.24)) -> void:
	var rect := ColorRect.new()
	rect.position = Vector2(x, bottom_y - height)
	rect.size = Vector2(width, height)
	rect.color = col
	rect.z_index = -2
	add_child(rect)

	var p := CPUParticles2D.new()
	p.position = Vector2(x + width * 0.5, bottom_y - 10.0)
	p.amount = 28
	p.lifetime = 0.85
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.44, 12.0)
	p.direction = Vector2(0, -1)
	p.spread = 8.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 190.0
	p.initial_velocity_max = 320.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.2
	p.color = Color(col.r, col.g, col.b, 0.76)
	add_child(p)

	_updrafts.append({
		"x1": x,
		"x2": x + width,
		"y_top": bottom_y - height,
		"y_bot": bottom_y,
		"target_vy": target_vy,
		"cycle_on": cycle_on,
		"cycle_off": cycle_off,
		"phase": phase,
		"rect": rect,
		"particles": p,
		"active": true,
	})


func add_mirage_platform(x: float, y: float, width: float = 180.0, is_solid: bool = true) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x + width * 0.5, y + 12.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 24.0)
	cs.shape = sh
	# Unrevealed illusions hold briefly (0.14s) before collapsing!
	cs.disabled = false
	body.add_child(cs)

	var vis := ColorRect.new()
	vis.position = Vector2(-width * 0.5, -12.0)
	vis.size = Vector2(width, 24.0)
	vis.color = Color(0.72, 0.78, 0.94, 0.72)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mirage_shimmer.gdshader")
	vis.material = mat
	body.add_child(vis)
	add_child(body)

	_mirages.append({
		"body": body,
		"col": cs,
		"vis": vis,
		"mat": mat,
		"x_center": x + width * 0.5,
		"y_top": y,
		"width": width,
		"is_solid": is_solid,
		"reveal_timer": 0.0,
		"illusion_grace": -1.0,
	})


func add_conch_bell_gate(bell_x: float, bell_y: float, bridge_x: float, bridge_y: float, bridge_w: float = 320.0) -> void:
	var path := "res://assets/sprites/ch3_dwaraka/prop_conch_bell.png"
	if ResourceLoader.exists(path):
		var bell_sp := Sprite2D.new()
		bell_sp.texture = load(path)
		bell_sp.position = Vector2(bell_x, bell_y - 60)
		bell_sp.scale = Vector2(0.7, 0.7)
		add_child(bell_sp)
	var glow := _make_glow(Vector2(bell_x, bell_y - 54), Color(0.24, 0.95, 0.88), 0.95, 0.35)
	add_child(glow)
	add_child(_make_point_light(Vector2(bell_x, bell_y - 54), Color(0.24, 0.95, 0.88), 1.0, 2.2))

	var body := StaticBody2D.new()
	body.position = Vector2(bridge_x + bridge_w * 0.5, bridge_y + 220.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(bridge_w, 28.0)
	cs.shape = sh
	cs.disabled = true
	body.add_child(cs)
	var hw := bridge_w * 0.5
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array([Vector2(-hw, -14), Vector2(hw, -14), Vector2(hw - 12, 14), Vector2(-hw + 12, 14)])
	vis.color = Color(0.10, 0.24, 0.30, 0.55)
	body.add_child(vis)
	var rim := Line2D.new()
	rim.points = PackedVector2Array([Vector2(-hw, -13), Vector2(hw, -13)])
	rim.width = 5.0
	rim.default_color = Color(0.24, 0.95, 0.88, 0.92)
	body.add_child(rim)
	add_child(body)

	_bell_gates.append({
		"bell_x": bell_x,
		"bell_y": bell_y,
		"glow": glow,
		"body": body,
		"col": cs,
		"vis": vis,
		"target_y": bridge_y + 14.0,
		"rung": false,
	})


func add_paired_bell_gate(bell_a_x: float, bell_a_y: float, bell_b_x: float, bell_b_y: float, bridge_x: float, bridge_y: float, bridge_w: float = 380.0, window_sec: float = 8.0) -> void:
	var path := "res://assets/sprites/ch3_dwaraka/prop_conch_bell.png"
	var glows := []
	for pos in [Vector2(bell_a_x, bell_a_y), Vector2(bell_b_x, bell_b_y)]:
		if ResourceLoader.exists(path):
			var sp := Sprite2D.new()
			sp.texture = load(path)
			sp.position = pos + Vector2(0, -60)
			sp.scale = Vector2(0.7, 0.7)
			add_child(sp)
		var g := _make_glow(pos + Vector2(0, -54), Color(0.24, 0.95, 0.88), 0.95, 0.32)
		add_child(g)
		add_child(_make_point_light(pos + Vector2(0, -54), Color(0.24, 0.95, 0.88), 0.9, 2.0))
		glows.append(g)

	var body := StaticBody2D.new()
	body.position = Vector2(bridge_x + bridge_w * 0.5, bridge_y + 220.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(bridge_w, 28.0)
	cs.shape = sh
	cs.disabled = true
	body.add_child(cs)
	var hw := bridge_w * 0.5
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array([Vector2(-hw, -14), Vector2(hw, -14), Vector2(hw - 12, 14), Vector2(-hw + 12, 14)])
	vis.color = Color(0.10, 0.24, 0.30, 0.55)
	body.add_child(vis)
	var rim := Line2D.new()
	rim.points = PackedVector2Array([Vector2(-hw, -13), Vector2(hw, -13)])
	rim.width = 5.0
	rim.default_color = Color(0.24, 0.95, 0.88, 0.92)
	body.add_child(rim)
	add_child(body)

	_paired_bell_gates.append({
		"ax": bell_a_x, "ay": bell_a_y,
		"bx": bell_b_x, "by": bell_b_y,
		"glow_a": glows[0], "glow_b": glows[1],
		"t_a": 0.0, "t_b": 0.0,
		"window": window_sec,
		"body": body, "col": cs, "vis": vis,
		"target_y": bridge_y + 14.0,
		"locked": false,
	})


func add_cloud_step(x: float, y: float, width: float = 240.0, radius: float = 290.0) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x + width * 0.5, y + 12.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 24.0)
	cs.shape = sh
	cs.disabled = true
	body.add_child(cs)

	var hw := width * 0.5
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array([
		Vector2(-hw - 10, 0), Vector2(-hw + 18, -12), Vector2(hw - 18, -12),
		Vector2(hw + 10, 0), Vector2(hw - 22, 14), Vector2(-hw + 22, 14)
	])
	vis.color = Color(1.0, 0.95, 0.84, 0.16)
	body.add_child(vis)
	add_child(body)

	_cloud_steps.append({
		"body": body,
		"col": cs,
		"vis": vis,
		"radius": radius,
		"solid": false,
		"timer": 0.0,
	})


func add_rolling_boulder_lane(spawn_x_pos: float, end_x_pos: float, y: float, radius: float = 44.0, speed: float = 290.0, period: float = 7.2) -> void:
	var vis := Node2D.new()
	vis.position = Vector2(spawn_x_pos, y - radius)
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a := TAU * float(i) / 18.0
		var r := radius * (0.94 + 0.08 * sin(float(i) * 2.7))
		pts.append(Vector2(cos(a) * r, sin(a) * r))
	poly.polygon = pts
	poly.color = Color(0.14, 0.16, 0.22, 1.0)
	vis.add_child(poly)
	vis.z_index = 4
	vis.visible = false
	add_child(vis)

	_boulders.append({
		"vis": vis,
		"spawn_x": spawn_x_pos,
		"end_x": end_x_pos,
		"y": y - radius,
		"radius": radius,
		"speed": speed,
		"period": period,
		"timer": randf_range(0.5, 2.0),
		"rolling": false,
	})


func add_boulder_shelter(x_start: float, x_end: float, y: float) -> void:
	_boulder_shelters.append(Vector2(x_start, x_end))
	var arch := Polygon2D.new()
	arch.polygon = PackedVector2Array([
		Vector2(x_start, y), Vector2(x_start, y - 118),
		Vector2((x_start + x_end) * 0.5, y - 138),
		Vector2(x_end, y - 118), Vector2(x_end, y)
	])
	arch.color = Color(0.03, 0.05, 0.09, 0.86)
	arch.z_index = -1
	add_child(arch)


func add_water_band(x_start: float, x_end: float, base_y: float, high_y: float, low_y: float, surf_c: Color, deep_c: Color, crest_c: Color, cycle_period: float = 0.0) -> void:
	var rect := ColorRect.new()
	rect.position = Vector2(x_start, base_y)
	rect.size = Vector2(x_end - x_start, 680.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water_surface.gdshader")
	mat.set_shader_parameter("surface_color", surf_c)
	mat.set_shader_parameter("deep_color", deep_c)
	mat.set_shader_parameter("crest_color", crest_c)
	rect.material = mat
	rect.z_index = 5
	add_child(rect)

	# Subtle mirrored skyline reflection band along upper water surface
	var refl := Polygon2D.new()
	var rw := x_end - x_start
	refl.polygon = PackedVector2Array([
		Vector2(0.0, 2.0), Vector2(rw, 2.0), Vector2(rw, 78.0), Vector2(0.0, 78.0)
	])
	refl.vertex_colors = PackedColorArray([
		Color(crest_c.r, crest_c.g, crest_c.b, 0.22),
		Color(crest_c.r, crest_c.g, crest_c.b, 0.22),
		Color(deep_c.r, deep_c.g, deep_c.b, 0.0),
		Color(deep_c.r, deep_c.g, deep_c.b, 0.0),
	])
	refl.material = _shared_glow_mat
	rect.add_child(refl)

	_water_bands.append({
		"x1": x_start,
		"x2": x_end,
		"base_y": base_y,
		"high_y": high_y,
		"low_y": low_y,
		"cycle_period": cycle_period,
		"rect": rect,
		"cur_y": base_y,
	})


func setup_wind(calm_s: float, tele_s: float, gust_s: float, push_vx: float) -> void:
	_wind_cfg = {
		"calm": calm_s,
		"tele": tele_s,
		"gust": gust_s,
		"push_vx": push_vx,
	}


func add_windbreak(x_start: float, x_end: float, y: float, tex_path: String = "") -> void:
	_windbreaks.append(Vector2(x_start, x_end))
	if tex_path != "" and ResourceLoader.exists(tex_path):
		var sp := Sprite2D.new()
		sp.texture = load(tex_path)
		sp.position = Vector2((x_start + x_end) * 0.5, y - 58.0)
		sp.scale = Vector2(0.85, 0.85)
		sp.z_index = 1
		add_child(sp)
	else:
		var blk := Polygon2D.new()
		blk.polygon = PackedVector2Array([
			Vector2(x_start, y), Vector2(x_start + 12, y - 105),
			Vector2(x_end - 14, y - 108), Vector2(x_end, y)
		])
		blk.color = Color(0.08, 0.11, 0.16, 1.0)
		add_child(blk)


func add_weather_particles(mode: String, col: Color) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)

	var p := CPUParticles2D.new()
	p.position = Vector2(960, -20)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1280, 20)
	if mode == "rain":
		if ResourceLoader.exists("res://assets/sprites/fx/fx_rain_streak.png"):
			p.texture = load("res://assets/sprites/fx/fx_rain_streak.png")
		p.amount = 140
		p.lifetime = 1.4
		p.direction = Vector2(-0.35, 1.0)
		p.spread = 6.0
		p.initial_velocity_min = 680.0
		p.initial_velocity_max = 880.0
		p.scale_amount_min = 0.55
		p.scale_amount_max = 0.95
	elif mode == "snow":
		if ResourceLoader.exists("res://assets/sprites/fx/fx_snow_puff.png"):
			p.texture = load("res://assets/sprites/fx/fx_snow_puff.png")
		p.amount = 115
		p.lifetime = 4.2
		p.direction = Vector2(-0.55, 0.85)
		p.spread = 22.0
		p.initial_velocity_min = 160.0
		p.initial_velocity_max = 260.0
		p.scale_amount_min = 0.22
		p.scale_amount_max = 0.48
	elif mode == "embers":
		if ResourceLoader.exists("res://assets/sprites/fx/fx_ember_soft.png"):
			p.texture = load("res://assets/sprites/fx/fx_ember_soft.png")
		p.position = Vector2(960, 1060)
		p.amount = 85
		p.lifetime = 3.8
		p.direction = Vector2(-0.25, -1.0)
		p.spread = 24.0
		p.initial_velocity_min = 70.0
		p.initial_velocity_max = 150.0
		p.scale_amount_min = 0.18
		p.scale_amount_max = 0.42
	else:
		if ResourceLoader.exists("res://assets/sprites/fx/fx_snow_puff.png"):
			p.texture = load("res://assets/sprites/fx/fx_snow_puff.png")
		p.position = Vector2(960, 540)
		p.emission_rect_extents = Vector2(1280, 560)
		p.amount = 75
		p.lifetime = 5.0
		p.direction = Vector2(0.0, -1.0)
		p.spread = 180.0
		p.gravity = Vector2(0, -12)
		p.initial_velocity_min = 12.0
		p.initial_velocity_max = 32.0
		p.scale_amount_min = 0.16
		p.scale_amount_max = 0.36
	p.color = col
	layer.add_child(p)
	_weather_particles = p


func add_exit_gate(x: float, y: float, glow_col: Color) -> void:
	exit_x = x
	var torana := Polygon2D.new()
	torana.position = Vector2(x, y)
	torana.polygon = PackedVector2Array([
		Vector2(-74, 0), Vector2(-74, -242), Vector2(-94, -248), Vector2(-88, -276),
		Vector2(88, -276), Vector2(94, -248), Vector2(74, -242), Vector2(74, 0),
		Vector2(48, 0), Vector2(48, -236), Vector2(-48, -236), Vector2(-48, 0)
	])
	torana.color = Color(0.06, 0.05, 0.09, 1.0)
	torana.z_index = 2
	add_child(torana)
	add_child(_make_glow(Vector2(x, y - 125), glow_col, 2.4, 0.48))
	add_child(_make_point_light(Vector2(x, y - 125), glow_col, 1.55, 3.6))


func set_character_atmosphere(rim_col: Color, haze_col: Color, haze_amt: float = 0.12, cold_breath: bool = false, golden_paws: bool = false) -> void:
	_char_atmo_cfg = {
		"rim": rim_col,
		"haze": haze_col,
		"amt": haze_amt,
		"breath": cold_breath,
		"paws": golden_paws,
	}
	_apply_character_atmosphere()


func _apply_character_atmosphere() -> void:
	if _char_atmo_cfg.is_empty():
		return
	var rim_c: Color = _char_atmo_cfg["rim"]
	var haze_c: Color = _char_atmo_cfg["haze"]
	var amt: float = float(_char_atmo_cfg["amt"])
	var breath: bool = bool(_char_atmo_cfg["breath"])
	var paws: bool = bool(_char_atmo_cfg["paws"])
	if player:
		player.set_biome_atmosphere(rim_c, haze_c, amt)
		player.set_cold_breath(breath)
	if dog:
		dog.set_biome_atmosphere(rim_c, haze_c, amt)
		dog.set_cold_breath(breath)
		dog.set_golden_paws(paws)


func add_drifting_lanterns(x_start: float, x_end: float, base_y: float, count: int = 18, col: Color = Color("#F5BE6B")) -> void:
	var span := maxf(200.0, x_end - x_start)
	for i in range(count):
		var lx := x_start + span * (float(i) + 0.5) / float(max(count, 1))
		var ly := base_y - 26.0 - fmod(float(i * 73), 130.0)
		var root := Node2D.new()
		root.position = Vector2(lx, ly)
		root.z_index = 4
		var body := Polygon2D.new()
		body.polygon = PackedVector2Array([
			Vector2(-6, -10), Vector2(6, -10), Vector2(8, 2), Vector2(4, 9), Vector2(-4, 9), Vector2(-8, 2)
		])
		body.color = Color(col.r, col.g, col.b, 0.88)
		body.material = unshaded_mat
		root.add_child(body)
		var halo := _make_glow(Vector2.ZERO, col, 0.42, 0.34)
		root.add_child(halo)
		add_child(root)
		_drifting_lanterns.append({
			"node": root,
			"base_x": lx,
			"base_y": ly,
			"phase": float(i) * 1.17,
			"drift_amp": 28.0 + fmod(float(i * 19), 26.0),
			"bob_amp": 10.0 + fmod(float(i * 11), 12.0),
		})


func add_darting_fish(x_start: float, x_end: float, water_y: float, count: int = 16, col: Color = Color("#46E5D4")) -> void:
	var span := maxf(200.0, x_end - x_start)
	for i in range(count):
		var fx := x_start + span * (float(i) + 0.5) / float(max(count, 1))
		var fy := water_y + 38.0 + fmod(float(i * 47), 95.0)
		var fish := Polygon2D.new()
		fish.position = Vector2(fx, fy)
		fish.polygon = PackedVector2Array([
			Vector2(14, 0), Vector2(4, -5), Vector2(-8, -3), Vector2(-15, -7),
			Vector2(-11, 0), Vector2(-15, 7), Vector2(-8, 3), Vector2(4, 5)
		])
		fish.color = Color(col.r, col.g, col.b, 0.46)
		fish.material = _shared_glow_mat
		fish.z_index = 6
		add_child(fish)
		_darting_fish.append({
			"node": fish,
			"base_x": fx,
			"base_y": fy,
			"phase": float(i) * 0.93,
			"range": 90.0 + fmod(float(i * 29), 110.0),
			"speed": 0.45 + fmod(float(i * 13), 45.0) * 0.01,
		})


func add_prayer_flag_line(x_start: float, x_end: float, y: float, sag: float = 28.0) -> void:
	var cord := Line2D.new()
	cord.width = 2.0
	cord.default_color = Color(0.12, 0.16, 0.24, 0.85)
	cord.z_index = 2
	var pts := PackedVector2Array()
	var segs := 10
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var px_l := lerpf(x_start, x_end, u)
		var py_l := y - 92.0 + sin(u * PI) * sag
		pts.append(Vector2(px_l, py_l))
	cord.points = pts
	add_child(cord)

	# End poles
	for px_p in [x_start, x_end]:
		var pole := Line2D.new()
		pole.points = PackedVector2Array([Vector2(px_p, y + 6.0), Vector2(px_p, y - 98.0)])
		pole.width = 4.0
		pole.default_color = Color(0.08, 0.11, 0.18, 0.95)
		pole.z_index = 1
		add_child(pole)

	var palette := [
		Color(0.32, 0.56, 0.84, 0.78),
		Color(0.88, 0.90, 0.94, 0.72),
		Color(0.84, 0.34, 0.28, 0.78),
		Color(0.36, 0.68, 0.50, 0.76),
		Color(0.92, 0.74, 0.34, 0.80),
	]
	var flags: Array[Polygon2D] = []
	for i in range(1, segs):
		var anchor := pts[i]
		var flag := Polygon2D.new()
		flag.position = anchor
		flag.polygon = PackedVector2Array([
			Vector2(-7, 0), Vector2(7, 0), Vector2(9, 18), Vector2(-5, 16)
		])
		flag.color = palette[i % palette.size()]
		flag.z_index = 2
		add_child(flag)
		flags.append(flag)

	_prayer_flags.append({
		"x_center": (x_start + x_end) * 0.5,
		"flags": flags,
		"phase": x_start * 0.017,
	})


func add_pandava_ribbon(x: float, y: float, ribbon_col: Color) -> void:
	var pole := Line2D.new()
	pole.points = PackedVector2Array([Vector2(x + 34.0, y + 4.0), Vector2(x + 38.0, y - 92.0)])
	pole.width = 3.5
	pole.default_color = Color(0.10, 0.10, 0.16, 0.95)
	pole.z_index = 2
	add_child(pole)

	var rib := Line2D.new()
	rib.width = 9.0
	rib.begin_cap_mode = Line2D.LINE_CAP_ROUND
	rib.end_cap_mode = Line2D.LINE_CAP_ROUND
	rib.default_color = ribbon_col
	rib.material = unshaded_mat
	rib.z_index = 3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.25))
	rib.width_curve = curve
	add_child(rib)
	_pandava_ribbons.append({
		"line": rib,
		"origin": Vector2(x + 38.0, y - 88.0),
		"phase": x * 0.011,
	})


func _update_micro_life(px: float) -> void:
	for lt in _drifting_lanterns:
		var n: Node2D = lt["node"]
		var bx: float = float(lt["base_x"])
		if absf(bx - px) > 1900.0:
			n.visible = false
			continue
		n.visible = true
		var ph: float = float(lt["phase"])
		n.position = Vector2(
			bx + sin(_elapsed_t * 0.35 + ph) * float(lt["drift_amp"]),
			float(lt["base_y"]) + cos(_elapsed_t * 0.62 + ph * 1.3) * float(lt["bob_amp"])
		)

	for fi in _darting_fish:
		var fn: Polygon2D = fi["node"]
		var bx: float = float(fi["base_x"])
		if absf(bx - px) > 1900.0:
			fn.visible = false
			continue
		fn.visible = true
		var ph: float = float(fi["phase"])
		var spd: float = float(fi["speed"])
		var s := sin(_elapsed_t * spd + ph)
		var c := cos(_elapsed_t * spd + ph)
		fn.position = Vector2(bx + s * float(fi["range"]), float(fi["base_y"]) + sin(_elapsed_t * 1.4 + ph) * 10.0)
		fn.scale.x = 1.0 if c >= 0.0 else -1.0

	var wf := clampf(_current_wind_factor, 0.2, 2.2)
	for pf in _prayer_flags:
		if absf(float(pf["x_center"]) - px) > 1950.0:
			continue
		var ph: float = float(pf["phase"])
		var flags: Array = pf["flags"]
		for idx in range(flags.size()):
			var fl: Polygon2D = flags[idx]
			fl.rotation = -0.35 * wf + sin(_elapsed_t * (4.2 + wf * 3.8) + ph + float(idx) * 0.65) * (0.28 + 0.24 * wf)

	for pr in _pandava_ribbons:
		var orig: Vector2 = pr["origin"]
		if absf(orig.x - px) > 1950.0:
			continue
		var line: Line2D = pr["line"]
		var ph: float = float(pr["phase"])
		var pts := PackedVector2Array()
		for seg in range(7):
			var t := float(seg) / 6.0
			var rx := orig.x - t * (34.0 + 38.0 * wf)
			var ry := orig.y + t * 14.0 + sin(_elapsed_t * (5.2 + wf * 2.5) + ph - t * 3.8) * (4.0 + 9.0 * t * wf)
			pts.append(Vector2(rx, ry))
		line.points = pts


func _build_characters() -> void:
	player = Yudhishthira.new()
	player.position = Vector2(spawn_x, spawn_y - 10)
	player.crown_visible = false
	player.z_index = 10
	add_child(player)

	dog = PariahDog.new()
	dog.position = Vector2(spawn_x - 72, spawn_y - 10)
	dog.target_player = player
	dog.follow_offset_x = -76.0
	dog.z_index = 9
	add_child(dog)
	player.jump_started.connect(dog.on_player_jump)
	player.kneel_changed.connect(dog.on_player_kneel)
	player.landed_impact.connect(func(imp: float):
		if imp > 0.55 and camera:
			camera.add_shake(0.14 * imp)
	)
	player.footstep_planted.connect(_on_player_footstep_planted)

	camera = CinematicCamera.new()
	camera.follow_target = player
	camera.title_mode = false
	camera.title_anchor = player.position + Vector2(120, -140)
	add_child(camera)
	camera.limit_left = 0
	camera.limit_right = int(world_width)
	camera.limit_top = -1200
	camera.limit_bottom = 1160
	camera.global_position = player.position + Vector2(120, -140)
	camera.set_story_zoom(1.06, Vector2(0, -135), 0.1)
	camera.make_current()
	_apply_character_atmosphere()


func _build_prompt_ring() -> void:
	_prompt_ring = _WorldPromptRing.new()
	_prompt_ring.visible = false
	_prompt_ring.z_index = 18
	_prompt_ring.material = unshaded_mat
	add_child(_prompt_ring)


func _build_post_fx() -> void:
	var post_layer := CanvasLayer.new()
	post_layer.layer = 40
	add_child(post_layer)

	var grain_rect := ColorRect.new()
	grain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/post_grain_vignette.gdshader")
	grain_rect.material = gmat
	post_layer.add_child(grain_rect)

	_exit_rect = ColorRect.new()
	_exit_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_rect.color = Color(0.95, 0.84, 0.62, 0.0)
	post_layer.add_child(_exit_rect)


func _build_ui_and_controls() -> void:
	touch = TouchControls.new()
	touch.jump_requested.connect(func():
		if in_gameplay and player:
			player.queue_touch_jump()
	)
	touch.interact_requested.connect(_on_interact_pressed)
	add_child(touch)

	ui = GameUI.new()
	ui.set_active_chapter(chapter_num)
	ui.resume_pressed.connect(func():
		touch.enabled = in_gameplay
	)
	ui.restart_pressed.connect(func():
		DharmaState.set_chapter(chapter_num, true)
		_transition_to_scene(CHAPTER_SCENES[chapter_num])
	)
	ui.chapter_selected.connect(func(ch: int):
		DharmaState.set_chapter(ch, false)
		_transition_to_scene(CHAPTER_SCENES[ch])
	)
	ui.next_chapter_pressed.connect(func():
		var next_ch := mini(chapter_num + 1, 6)
		DharmaState.set_chapter(next_ch, false)
		_transition_to_scene(CHAPTER_SCENES[next_ch])
	)
	ui.return_to_title_pressed.connect(func():
		_transition_to_scene(CHAPTER_SCENES[1])
	)
	add_child(ui)


func _transition_to_scene(scene_path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw := ui.fade_to_black(0.45)
	await tw.finished
	get_tree().change_scene_to_file(scene_path)


func _begin_gameplay() -> void:
	in_gameplay = true
	player.input_locked = false
	touch.enabled = true
	ui.hide_title_for_gameplay()
	ui.fade_from_black(0.65)
	ui.show_chapter_banner(chapter_num)


func _spawn_dust_puff(pos: Vector2, col: Color, count: int = 10) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = count
	p.lifetime = 0.45
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 115.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.5
	p.color = col
	p.z_index = 12
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.65).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)


func _on_interact_pressed() -> void:
	if not in_gameplay:
		return
	var px := player.global_position.x
	var py := player.global_position.y

	# 1. Optional Dharma Choice Shrines
	for sh in _shrines:
		if not sh["triggered"] and sh["is_choice"] and absf(px - float(sh["x"])) < 150.0 and absf(py - float(sh["y"])) < 150.0:
			_trigger_shrine(sh, true)
			return

	# 2. Single & Paired Conch Bells
	for bg in _bell_gates:
		if not bg["rung"] and absf(px - float(bg["bell_x"])) < 160.0:
			_ring_bell_gate(bg)
			return
	for pbg in _paired_bell_gates:
		if not pbg["locked"]:
			if absf(px - float(pbg["ax"])) < 150.0:
				_ring_paired_bell(pbg, "a")
				return
			elif absf(px - float(pbg["bx"])) < 150.0:
				_ring_paired_bell(pbg, "b")
				return

	# 3. Mirage reveal via dog bark
	if _mirages.size() > 0 and _reveal_cooldown <= 0.0:
		_trigger_mirage_reveal(dog.global_position)
		_reveal_cooldown = 1.3
		AudioManager.play_sfx("dog_bark_soft", -4.0, 0.92, 1.08)
		return

	# 4. Player-initiated bond with the stray dog when standing beside it
	if dog and absf(player.global_position.x - dog.global_position.x) < 120.0 and absf(player.velocity.x) < 35.0:
		dog.trigger_pet_bond()


func _on_player_footstep_planted(world_pos: Vector2, surface: String) -> void:
	if not _footprint_tex or surface == "cloud" or surface == "water":
		return
	if _footprint_pool.size() < 24:
		var sp := Sprite2D.new()
		sp.texture = _footprint_tex
		sp.z_index = 1
		add_child(sp)
		_footprint_pool.append(sp)
	var fp := _footprint_pool[_footprint_cursor]
	_footprint_cursor = (_footprint_cursor + 1) % _footprint_pool.size()
	fp.global_position = world_pos + Vector2(0.0, 1.0)
	fp.scale = Vector2(0.85, 0.72)
	fp.modulate = Color(0.10, 0.14, 0.22, 0.55) if surface == "ice" else Color(0.14, 0.08, 0.06, 0.52)
	var tw := create_tween()
	tw.tween_property(fp, "modulate:a", 0.0, 4.5)


func _trigger_shrine(sh: Dictionary, do_kneel: bool) -> void:
	sh["triggered"] = true
	if str(sh["whisper"]) != "":
		ui.show_whisper(str(sh["whisper"]), 4.4)
	AudioManager.play_sfx("shrine_whisper", -5.0, 0.95, 1.05)
	AudioManager.duck_music_for_beat(-4.2, 1.4, 2.2)
	if str(sh["flag"]) != "":
		DharmaState.set_flag(str(sh["flag"]), true)
	if sh["is_resting_stone"]:
		DharmaState.honor_meru_stone(str(sh.get("stone_id", str(int(sh["x"])))))
	if sh["dog_bond"]:
		dog.follow_offset_x = 46.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sh["glow"], "modulate:a", 0.78, 0.9)
	tw.tween_property(sh["light"], "energy", 1.75, 0.9)
	if do_kneel:
		player.anim_override = "kneel"
		get_tree().create_timer(1.15).timeout.connect(func():
			if is_instance_valid(player) and player.anim_override == "kneel":
				player.anim_override = ""
		)


func _ring_bell_gate(bg: Dictionary) -> void:
	bg["rung"] = true
	AudioManager.play_sfx("conch_bell", -2.0, 0.94, 1.04)
	camera.add_shake(0.28)
	SettingsManager.trigger_haptic(35)
	var body: StaticBody2D = bg["body"]
	var cs: CollisionShape2D = bg["col"]
	var vis: Polygon2D = bg["vis"]
	cs.set_deferred("disabled", false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(body, "position:y", float(bg["target_y"]), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(vis, "color:a", 0.96, 0.7)
	tw.tween_property(bg["glow"], "scale", Vector2(2.2, 2.2), 0.7)


func _ring_paired_bell(pbg: Dictionary, which: String) -> void:
	AudioManager.play_sfx("conch_bell", -2.0, 0.96 if which == "a" else 1.12, 1.04 if which == "a" else 1.18)
	camera.add_shake(0.22)
	if which == "a":
		pbg["t_a"] = float(pbg["window"])
		(pbg["glow_a"] as Sprite2D).scale = Vector2(1.9, 1.9)
	else:
		pbg["t_b"] = float(pbg["window"])
		(pbg["glow_b"] as Sprite2D).scale = Vector2(1.9, 1.9)
	if float(pbg["t_a"]) > 0.0 and float(pbg["t_b"]) > 0.0:
		pbg["locked"] = true
		camera.add_shake(0.40)
		SettingsManager.trigger_haptic(45)
		(pbg["col"] as CollisionShape2D).set_deferred("disabled", false)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(pbg["body"], "position:y", float(pbg["target_y"]), 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(pbg["vis"], "color:a", 0.96, 0.7)


func _trigger_mirage_reveal(origin: Vector2) -> void:
	var any_hit := false
	for m in _mirages:
		var b: StaticBody2D = m["body"]
		if b.global_position.distance_to(origin) < 820.0:
			m["reveal_timer"] = 5.2
			var mat: ShaderMaterial = m["mat"]
			if m["is_solid"]:
				mat.set_shader_parameter("reveal_state", 1.0)
				(m["col"] as CollisionShape2D).set_deferred("disabled", false)
				any_hit = true
			else:
				mat.set_shader_parameter("reveal_state", -1.0)
				(m["col"] as CollisionShape2D).set_deferred("disabled", true)
				any_hit = true
	if any_hit:
		AudioManager.play_sfx("mirage_ping", -5.0, 0.96, 1.06)
		_spawn_dust_puff(origin + Vector2(0, -32), Color(0.84, 0.90, 1.0, 0.75), 14)


func _physics_process(delta: float) -> void:
	_elapsed_t += delta
	_reveal_cooldown = maxf(0.0, _reveal_cooldown - delta)
	_dog_mirage_alert_cd = maxf(0.0, _dog_mirage_alert_cd - delta)
	if not in_gameplay or not player or _respawning:
		return

	if touch:
		player.touch_move_axis = touch.move_axis
		player.touch_jump_held = touch.jump_held

	var px := player.global_position.x
	var py := player.global_position.y

	# Landing dust & micro-shake juice
	if player.is_on_floor() and not _was_on_floor and _prev_vy > 360.0:
		_spawn_dust_puff(player.global_position, Color(ground_rim_color.r, ground_rim_color.g, ground_rim_color.b, 0.65), 8)
		if _prev_vy > 560.0:
			camera.add_shake(0.18)
	_was_on_floor = player.is_on_floor()
	_prev_vy = player.velocity.y

	# 1. Surface awareness (mud / ice / cloud / stone)
	var cur_surface := default_surface
	for sz in _surface_zones:
		if px >= float(sz["x1"]) and px <= float(sz["x2"]) and absf(py - float(sz["y"])) < 22.0:
			cur_surface = sz["type"]
			break
	AudioManager.current_surface = cur_surface
	if cur_surface == "mud" and absf(player.velocity.x) > 120.0:
		player.velocity.x *= 0.56
	elif cur_surface == "ice" and absf(player.touch_move_axis) < 0.05 and not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"):
		player.velocity.x = move_toward(player.velocity.x, 0.0, 115.0 * delta)

	# 2. Scripted Camera Vista Zones
	var desired_zoom := 1.06
	var desired_off_y := -135.0
	for cz in _camera_zones:
		if px >= float(cz["x1"]) and px <= float(cz["x2"]):
			desired_zoom = float(cz["zoom"])
			desired_off_y = float(cz["offset_y"])
			break
	camera.set_story_zoom(desired_zoom, Vector2(0, desired_off_y), 1.8)

	# 3. Wind & Himavat Warmth System
	var wind_strength := 0.0
	var shielded := false
	for wb in _windbreaks:
		if px >= wb.x and px <= wb.y:
			shielded = true
			break
	if not _wind_cfg.is_empty():
		var calm: float = _wind_cfg["calm"]
		var tele: float = _wind_cfg["tele"]
		var gust: float = _wind_cfg["gust"]
		var total_p := calm + tele + gust + 0.8
		var ph := fmod(_elapsed_t, total_p)
		if ph > calm and ph <= calm + tele:
			wind_strength = (ph - calm) / maxf(0.01, tele) * 0.35
		elif ph > calm + tele and ph <= calm + tele + gust:
			wind_strength = 1.0
		elif ph > calm + tele + gust:
			wind_strength = 1.0 - (ph - calm - tele - gust) / 0.8
		if wind_strength > 0.05 and not shielded:
			var push: float = float(_wind_cfg["push_vx"]) * wind_strength
			player.velocity.x += push * delta * 2.1
			if _weather_particles:
				_weather_particles.direction.x = lerpf(-0.35, -1.75, wind_strength)
			dog.follow_offset_x = -46.0 # dog tucks tighter in wind
		else:
			if _weather_particles:
				_weather_particles.direction.x = -0.35

	if warmth_enabled:
		var near_fire := false
		for cp in _checkpoints:
			if cp["active"] and absf(px - float(cp["x"])) < 220.0:
				near_fire = true
				break
		if near_fire:
			_warmth = minf(100.0, _warmth + 42.0 * delta)
		elif shielded:
			_warmth = minf(100.0, _warmth + 14.0 * delta)
		else:
			_warmth = maxf(0.0, _warmth - (2.4 + wind_strength * 7.2) * delta)
		ui.set_frost_intensity((1.0 - _warmth / 100.0) * 0.30)
		if _warmth < 25.0:
			player.velocity.x = clampf(player.velocity.x, -165.0, 165.0)

	# Spatial culling for PointLight2D (keeps <=4 active lights in viewport under gl_compatibility)
	for pl in _chapter_lights:
		if is_instance_valid(pl):
			pl.enabled = absf(pl.global_position.x - px) < 1450.0
	AudioManager.set_wind_openness(clampf(0.30 + (px / maxf(world_width, 1.0)) * 0.45 + wind_strength * 0.25, 0.0, 1.0))

	# 4. Push Blocks
	var pushing_now := false
	for pb in _push_blocks:
		var b: CharacterBody2D = pb["body"]
		var dx := b.global_position.x - px
		if absf(dx) < float(pb["width"]) * 0.5 + 30.0 and absf(b.global_position.y - (py - 32.0)) < 48.0:
			if (dx > 0.0 and player.velocity.x > 40.0) or (dx < 0.0 and player.velocity.x < -40.0):
				var push_v := signf(player.velocity.x) * 110.0
				b.position.x = clampf(b.position.x + push_v * delta, float(pb["min_x"]), float(pb["max_x"]))
				pushing_now = true
	if pushing_now:
		player.anim_override = "push"
	elif player.anim_override == "push":
		player.anim_override = ""

	# 5. Ferry Rafts
	for r in _rafts:
		var body: AnimatableBody2D = r["body"]
		if absf(body.global_position.x - px) > 2200.0:
			continue
		if not r["active"] and absf(px - body.global_position.x) < float(r["width"]) * 0.52 and absf(py - body.global_position.y) < 42.0:
			r["active"] = true
			AudioManager.play_sfx("stone_slide", -8.0, 0.9, 1.05)
		if r["active"]:
			var spd: float = r["speed"]
			body.position.x += spd * float(r["dir"]) * delta
			if body.position.x >= float(r["x_max"]):
				body.position.x = float(r["x_max"])
				r["dir"] = -1.0
			elif body.position.x <= float(r["x_min"]):
				body.position.x = float(r["x_min"])
				r["dir"] = 1.0
		body.position.y = float(r["base_y"]) + sin(_elapsed_t * TAU / float(r["bob_period"])) * float(r["bob_amp"])

	# 6. Bobbing / Sinking Lotus & Reed Platforms
	for bp in _bob_plats:
		var body: AnimatableBody2D = bp["body"]
		var cs: CollisionShape2D = bp["col"]
		var vis: Polygon2D = bp["vis"]
		if bp["state"] == "idle":
			body.position.y = float(bp["base_y"]) + sin(_elapsed_t * TAU / float(bp["period"]) + float(bp["phase"])) * float(bp["amp"])
			if bp["sinks"] and absf(px - float(bp["x_center"])) < float(bp["width"]) * 0.5 and absf(py - body.position.y) < 28.0:
				bp["state"] = "shaking"
				bp["timer"] = 0.65
				AudioManager.play_sfx("slate_crack", -10.0, 0.9, 1.1)
		elif bp["state"] == "shaking":
			bp["timer"] = float(bp["timer"]) - delta
			vis.position.x = sin(_elapsed_t * 58.0) * 3.0
			if float(bp["timer"]) <= 0.0:
				bp["state"] = "sunk"
				bp["timer"] = 2.4
				cs.set_deferred("disabled", true)
				vis.modulate.a = 0.18
		else:
			bp["timer"] = float(bp["timer"]) - delta
			if float(bp["timer"]) <= 0.0:
				bp["state"] = "idle"
				cs.set_deferred("disabled", false)
				vis.modulate.a = 1.0
				vis.position.x = 0.0

	# 7. Crumbling Slate Ledges
	for cp in _crumble_plats:
		var cs: CollisionShape2D = cp["col"]
		var vis: Polygon2D = cp["vis"]
		if cp["state"] == "idle":
			if absf(px - float(cp["x_center"])) < float(cp["width"]) * 0.52 and absf(py - float(cp["y_top"])) < 26.0 and player.is_on_floor():
				cp["state"] = "shaking"
				cp["timer"] = float(cp["shake_sec"])
				AudioManager.play_sfx("slate_crack", -6.0, 0.92, 1.08)
				camera.add_shake(0.14)
		elif cp["state"] == "shaking":
			cp["timer"] = float(cp["timer"]) - delta
			vis.position.x = sin(_elapsed_t * 64.0) * 3.5
			if float(cp["timer"]) <= 0.0:
				cp["state"] = "falling"
				cp["timer"] = float(cp["respawn_sec"])
				cs.set_deferred("disabled", true)
				vis.modulate.a = 0.12
		else:
			cp["timer"] = float(cp["timer"]) - delta
			if float(cp["timer"]) <= 0.0:
				cp["state"] = "idle"
				cs.set_deferred("disabled", false)
				vis.modulate.a = 1.0
				vis.position.x = 0.0

	# 8. Thermal Updrafts & Geysers
	for up in _updrafts:
		var per: float = float(up["cycle_on"]) + float(up["cycle_off"])
		var ph := fmod(_elapsed_t + float(up["phase"]), per)
		var active := ph <= float(up["cycle_on"])
		up["active"] = active
		(up["rect"] as ColorRect).color.a = 0.24 if active else 0.04
		(up["particles"] as CPUParticles2D).emitting = active
		if active and px >= float(up["x1"]) and px <= float(up["x2"]) and py >= float(up["y_top"]) and py <= float(up["y_bot"]):
			player.velocity.y = move_toward(player.velocity.y, float(up["target_vy"]), 2200.0 * delta)

	# 9. Mirage Platforms (real solid vs illusion + dog alert!)
	var near_mirage := false
	if _mirages.size() > 0:
		if absf(player.velocity.x) < 12.0 and player.is_on_floor():
			_pause_still_timer += delta
			if _pause_still_timer >= 0.75 and _reveal_cooldown <= 0.0:
				_trigger_mirage_reveal(player.global_position)
				_reveal_cooldown = 2.0
		else:
			_pause_still_timer = 0.0

		for m in _mirages:
			var dx := absf(px - float(m["x_center"]))
			if dx < 420.0:
				near_mirage = true
				# Active dog companion warns you on unrevealed illusions!
				if not m["is_solid"] and float(m["reveal_timer"]) <= 0.0 and _dog_mirage_alert_cd <= 0.0 and dx < 280.0:
					_dog_mirage_alert_cd = 6.5
					AudioManager.play_sfx("dog_bark_soft", -5.0, 1.02, 1.12)
					_trigger_mirage_reveal(dog.global_position)
			# Stepping on unrevealed illusion collapses after 0.14s grace
			if not m["is_solid"] and not (m["col"] as CollisionShape2D).disabled:
				if dx < float(m["width"]) * 0.5 and absf(py - float(m["y_top"])) < 26.0 and player.is_on_floor():
					if float(m["illusion_grace"]) < 0.0:
						m["illusion_grace"] = 0.14
				if float(m["illusion_grace"]) >= 0.0:
					m["illusion_grace"] = float(m["illusion_grace"]) - delta
					if float(m["illusion_grace"]) <= 0.0:
						(m["col"] as CollisionShape2D).set_deferred("disabled", true)
						(m["mat"] as ShaderMaterial).set_shader_parameter("reveal_state", -1.0)
						m["reveal_timer"] = 4.2
						m["illusion_grace"] = -1.0
						AudioManager.play_sfx("slate_crack", -7.0, 1.1, 1.25)
			if float(m["reveal_timer"]) > 0.0:
				m["reveal_timer"] = float(m["reveal_timer"]) - delta
				if float(m["reveal_timer"]) <= 0.0:
					(m["mat"] as ShaderMaterial).set_shader_parameter("reveal_state", 0.0)
					(m["col"] as CollisionShape2D).set_deferred("disabled", false)

	# 10. Paired Conch Bells timer decay
	for pbg in _paired_bell_gates:
		if not pbg["locked"]:
			if float(pbg["t_a"]) > 0.0:
				pbg["t_a"] = maxf(0.0, float(pbg["t_a"]) - delta)
				if float(pbg["t_a"]) == 0.0:
					(pbg["glow_a"] as Sprite2D).scale = Vector2(0.95, 0.95)
			if float(pbg["t_b"]) > 0.0:
				pbg["t_b"] = maxf(0.0, float(pbg["t_b"]) - delta)
				if float(pbg["t_b"]) == 0.0:
					(pbg["glow_b"] as Sprite2D).scale = Vector2(0.95, 0.95)

	# 11. Rolling Boulders + Camera Shake
	var in_shelter := false
	for sh in _boulder_shelters:
		if px >= sh.x and px <= sh.y:
			in_shelter = true
			break
	for b in _boulders:
		var vis: Node2D = b["vis"]
		if not b["rolling"]:
			b["timer"] = float(b["timer"]) - delta
			if float(b["timer"]) <= 0.0:
				b["rolling"] = true
				vis.visible = true
				vis.position = Vector2(float(b["spawn_x"]), float(b["y"]))
				if absf(px - float(b["spawn_x"])) < 1600.0:
					AudioManager.play_sfx("boulder_rumble", -6.0, 0.9, 1.05)
					camera.add_shake(0.24)
		else:
			vis.position.x -= float(b["speed"]) * delta
			vis.rotation -= float(b["speed"]) * delta / float(b["radius"])
			var dist_b := vis.position.distance_to(player.global_position + Vector2(0, -45))
			if dist_b < 260.0:
				camera.add_shake(0.08)
			if not in_shelter and dist_b < float(b["radius"]) + 18.0:
				_respawn_at_checkpoint("boulder")
			if vis.position.x < float(b["end_x"]):
				b["rolling"] = false
				vis.visible = false
				b["timer"] = float(b["period"])

	# 12. Water Bands & Periodic Tides
	for w in _water_bands:
		var rect: ColorRect = w["rect"]
		var cur_y: float = w["base_y"]
		if float(w["cycle_period"]) > 0.0:
			var t_wave := 0.5 + 0.5 * sin(_elapsed_t * TAU / float(w["cycle_period"]))
			cur_y = lerpf(float(w["low_y"]), float(w["high_y"]), t_wave)
		w["cur_y"] = cur_y
		rect.position.y = cur_y
		if px >= float(w["x1"]) and px <= float(w["x2"]) and py > cur_y + 48.0:
			_respawn_at_checkpoint("water")

	# 13. Svarga Cloud-Steps
	for cl in _cloud_steps:
		var body: StaticBody2D = cl["body"]
		var cs: CollisionShape2D = cl["col"]
		var vis: Polygon2D = cl["vis"]
		var dist := body.global_position.distance_to(dog.global_position)
		if dist <= float(cl["radius"]):
			cl["timer"] = 1.9
			if not cl["solid"]:
				cl["solid"] = true
				cs.set_deferred("disabled", false)
				vis.color.a = 0.92
				AudioManager.play_sfx("cloud_chime", -12.0, 0.90, 1.15)
		elif cl["solid"]:
			cl["timer"] = float(cl["timer"]) - delta
			if float(cl["timer"]) <= 0.0:
				cl["solid"] = false
				cs.set_deferred("disabled", true)
				vis.color.a = 0.16

	# 14. Checkpoints (ignite PointLight2D!)
	for cp in _checkpoints:
		if not cp["active"] and absf(px - float(cp["x"])) < 95.0:
			cp["active"] = true
			active_checkpoint = Vector2(float(cp["x"]), float(cp["y"]) - 20.0)
			DharmaState.record_checkpoint(chapter_num, float(cp["x"]))
			var col: Color = cp["col"]
			(cp["flame"] as Polygon2D).color = Color(col.r, col.g, col.b, 1.0)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(cp["glow"], "modulate:a", 0.65, 0.5)
			tw.tween_property(cp["light"], "energy", 1.55, 0.5)
			AudioManager.play_sfx("brazier_ignite", -8.0, 0.94, 1.08)

	# 15. Shrines & Mobile Interact Prompt Ring
	var interact_target := Vector2.ZERO
	var has_interact := near_mirage
	for sh in _shrines:
		if not sh["triggered"]:
			var d_sh := absf(px - float(sh["x"]))
			if d_sh < 145.0 and absf(py - float(sh["y"])) < 145.0:
				if sh["is_choice"]:
					has_interact = true
					interact_target = Vector2(float(sh["x"]), float(sh["y"]) - 125.0)
					# Also allow quiet pause (1.6s stillness) as diegetic non-button activation
					if absf(player.velocity.x) < 12.0 and player.is_on_floor():
						_shrine_hold_timer += delta
						if _shrine_hold_timer >= 1.6:
							_shrine_hold_timer = 0.0
							_trigger_shrine(sh, true)
					else:
						_shrine_hold_timer = 0.0
				else:
					_trigger_shrine(sh, false)
	for bg in _bell_gates:
		if not bg["rung"] and absf(px - float(bg["bell_x"])) < 155.0:
			has_interact = true
			interact_target = Vector2(float(bg["bell_x"]), float(bg["bell_y"]) - 110.0)
	for pbg in _paired_bell_gates:
		if not pbg["locked"]:
			if absf(px - float(pbg["ax"])) < 150.0:
				has_interact = true
				interact_target = Vector2(float(pbg["ax"]), float(pbg["ay"]) - 110.0)
			elif absf(px - float(pbg["bx"])) < 150.0:
				has_interact = true
				interact_target = Vector2(float(pbg["bx"]), float(pbg["by"]) - 110.0)

	if touch:
		touch.interact_available = has_interact
	if interact_target != Vector2.ZERO and SettingsManager.touch_hints_enabled:
		_prompt_ring.visible = true
		_prompt_ring.global_position = interact_target
	else:
		_prompt_ring.visible = false

	# 16. Fall out of world safety
	if py > fall_kill_y:
		_respawn_at_checkpoint("fall")

	# 17. Chapter Exit Gate
	if px > exit_x - 700.0:
		var t_fade := clampf((px - (exit_x - 700.0)) / 700.0, 0.0, 0.85)
		_exit_rect.color.a = t_fade
	if not chapter_ended and px >= exit_x and chapter_num < 6:
		chapter_ended = true
		in_gameplay = false
		player.input_locked = true
		touch.enabled = false
		DharmaState.record_chapter_completed(chapter_num)
		AudioManager.play_sfx("crown_chime", -4.0, 0.9, 0.96)
		AudioManager.set_gameplay_mix(false)
		ui.show_chapter_complete(chapter_num)

	_update_micro_life(px)
	if warmth_enabled and dog:
		var near_fire := false
		for cp in _checkpoints:
			if bool(cp["active"]) and absf(px - float(cp["x"])) < 140.0:
				near_fire = true
				break
		dog.set_brazier_huddle(near_fire)
	_chapter_update(delta, px, py)


func _respawn_at_checkpoint(reason: String) -> void:
	if _respawning:
		return
	_respawning = true
	player.input_locked = true
	if reason == "water":
		AudioManager.play_sfx("water_splash", -4.0, 0.9, 1.08)
		_spawn_dust_puff(player.global_position, Color(0.75, 0.92, 0.96, 0.8), 16)
	else:
		AudioManager.play_sfx("land_stone", -4.0, 0.8, 0.95)
	camera.add_shake(0.32)
	SettingsManager.trigger_haptic(35)

	var tw_out := ui.fade_to_black(0.24)
	await tw_out.finished

	# Reset rafts so player is never softlocked after falling mid-crossing!
	for r in _rafts:
		var body: AnimatableBody2D = r["body"]
		body.position.x = float(r["x_min"])
		r["active"] = false
		r["dir"] = 1.0
	for cp in _crumble_plats:
		cp["state"] = "idle"
		(cp["col"] as CollisionShape2D).set_deferred("disabled", false)
		(cp["vis"] as Polygon2D).modulate.a = 1.0
	_warmth = 100.0
	ui.set_frost_intensity(0.0)

	player.global_position = active_checkpoint
	player.velocity = Vector2.ZERO
	dog.global_position = active_checkpoint + Vector2(-68, 0)

	var tw_in := ui.fade_from_black(0.32)
	await tw_in.finished
	player.input_locked = false
	_respawning = false


class _WorldPromptRing extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var pulse := 0.55 + 0.35 * sin(_t * 3.4)
		var col := Color(0.96, 0.78, 0.38, pulse)
		draw_arc(Vector2.ZERO, 16.0 + sin(_t * 3.0) * 3.5, 0.0, TAU, 32, col, 2.5, true)
		draw_circle(Vector2.ZERO, 4.5, col)
