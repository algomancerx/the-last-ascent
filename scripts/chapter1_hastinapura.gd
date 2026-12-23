extends Node2D

# World scale: 1920x1080 viewport, 11400px Chapter 1 Hastinapura pilgrimage
const WORLD_WIDTH := 11400.0
const GROUND_BASE_Y := 810.0

var _sky_mat: ShaderMaterial
var _mist_mat: ShaderMaterial
var _exit_mist_rect: ColorRect
var _unshaded_mat: CanvasItemMaterial

var _camera: CinematicCamera
var _player: Yudhishthira
var _dog: PariahDog
var _touch: TouchControls
var _ui: GameUI

# Interactive Beat Props
var _plinth_crown_sprite: Sprite2D
var _plinth_light: PointLight2D
var _diya_sprite: Sprite2D
var _diya_light: PointLight2D
var _lintel_body: StaticBody2D
var _lintel_sprite: Sprite2D
var _gate_light: PointLight2D

# Diegetic floating onboarding / interaction glyphs
var _hint_walk: _DiegeticGlyph
var _hint_jump: _DiegeticGlyph
var _hint_interact: _DiegeticGlyph

# Progression flags
var _in_gameplay: bool = false
var _beat_busy: bool = false
var _beat2_scout_triggered: bool = false
var _beat2_gap_triggered: bool = false
var _beat3_zoom_triggered: bool = false
var _beat4_triggered: bool = false
var _chapter_ended: bool = false
var _has_moved_far: bool = false
var _has_jumped_step: bool = false
var _dog_pause_timer: float = 0.0
var _dog_pause_cooldown: float = 0.0
var _active_interactable: String = ""
var _flicker_t: float = 0.0


func _ready() -> void:
	_unshaded_mat = CanvasItemMaterial.new()
	_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_build_sky_layer()
	_build_parallax_layers()
	_build_playable_terrain()
	_build_beat_props()
	_build_lighting_and_particles()
	_build_characters()
	_build_diegetic_hints()
	_build_post_process_layer()
	_build_ui_and_controls()

	AudioManager.start_chapter_1_soundscape(true)


func _build_sky_layer() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)

	var sky_rect := ColorRect.new()
	sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/sky_twilight.gdshader")
	sky_rect.material = _sky_mat
	sky_layer.add_child(sky_rect)


func _build_parallax_layers() -> void:
	# L1_FAR: Distant Hastinapura Nagara temple shikharas (0.14x, UNSHADED to preserve exact twilight value separation)
	var far_p := Parallax2D.new()
	far_p.scroll_scale = Vector2(0.14, 0.05)
	far_p.repeat_size = Vector2(2048, 0)
	far_p.repeat_times = 3
	far_p.follow_viewport = true
	far_p.ignore_camera_scroll = false
	far_p.z_index = -50
	add_child(far_p)

	var far_tex := load("res://assets/sprites/ch1_hastinapura/env_palace_shikharas_far.png") as Texture2D
	var far_sp := Sprite2D.new()
	far_sp.texture = far_tex
	far_sp.centered = false
	far_sp.position = Vector2(0, 175)
	far_sp.light_mask = 2
	far_sp.material = _unshaded_mat
	far_p.add_child(far_sp)

	# L1.5: Cheap scrolling atmospheric twilight mist
	var mist_p := Parallax2D.new()
	mist_p.scroll_scale = Vector2(0.24, 0.08)
	mist_p.repeat_size = Vector2(1920, 0)
	mist_p.repeat_times = 3
	mist_p.z_index = -35
	add_child(mist_p)

	var mist_rect := ColorRect.new()
	mist_rect.size = Vector2(1920, 560)
	mist_rect.position = Vector2(0, 340)
	mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mist_rect.light_mask = 2
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = load("res://shaders/scrolling_mist.gdshader")
	_mist_mat.set_shader_parameter("noise_tex", load("res://assets/sprites/fx/fx_noise_fog.png"))
	mist_rect.material = _mist_mat
	mist_p.add_child(mist_rect)

	# L2_MID: Weathered sandstone pillars & sprawling banyan silhouettes (0.38x, UNSHADED)
	var mid_p := Parallax2D.new()
	mid_p.scroll_scale = Vector2(0.38, 0.14)
	mid_p.repeat_size = Vector2(2800, 0)
	mid_p.repeat_times = 3
	mid_p.z_index = -20
	add_child(mid_p)

	var pillar_tex := load("res://assets/sprites/ch1_hastinapura/env_sandstone_pillars_mid.png") as Texture2D
	var banyan_tex := load("res://assets/sprites/ch1_hastinapura/env_banyan_mid.png") as Texture2D

	var p_sp := Sprite2D.new()
	p_sp.texture = pillar_tex
	p_sp.centered = false
	p_sp.position = Vector2(120, 150)
	p_sp.light_mask = 2
	p_sp.material = _unshaded_mat
	mid_p.add_child(p_sp)

	var b_sp := Sprite2D.new()
	b_sp.texture = banyan_tex
	b_sp.centered = false
	b_sp.position = Vector2(1380, 145)
	b_sp.light_mask = 2
	b_sp.material = _unshaded_mat
	mid_p.add_child(b_sp)

	# L4_FORE: Seamless painted overhanging banyan frame sweeping across foreground (1.26x, UNSHADED)
	var fg_p := Parallax2D.new()
	fg_p.scroll_scale = Vector2(1.26, 0.14)
	fg_p.repeat_size = Vector2(2048, 0)
	fg_p.repeat_times = 4
	fg_p.follow_viewport = true
	fg_p.z_index = 20
	add_child(fg_p)

	var fg_sp := Sprite2D.new()
	fg_sp.texture = load("res://assets/sprites/ch2_lauhitya/fg_banyan_frame.png") as Texture2D
	fg_sp.centered = false
	fg_sp.position = Vector2(0, -16)
	fg_sp.modulate = Color(0.95, 0.86, 0.82, 0.62)
	fg_sp.light_mask = 2
	fg_sp.material = _unshaded_mat
	fg_p.add_child(fg_sp)


func _build_playable_terrain() -> void:
	var cap_tex := ArtFactory.make_lit_texture("res://assets/sprites/ch1_hastinapura/env_terrain_cap.png")

	var segments := [
		# Beat 1: Palace Courtyard Terrace
		[0.0, 1820.0, 810.0],
		# Descending ceremonial steps
		[1820.0, 2020.0, 828.0],
		[2020.0, 2220.0, 846.0],
		[2220.0, 3040.0, 864.0],
		# Beat 2: First Broken Step-Up (delta -72px)
		[3040.0, 4140.0, 792.0],
		# Sunken causeway non-lethal bed & step-out stone
		[4140.0, 4340.0, 898.0],
		[4260.0, 4340.0, 848.0],
		# Old Colonnade Approach + Beat 3 Lower Shrine Path
		[4340.0, 7400.0, 810.0],
		# Outer Processional Road gently rising toward Eastern Gate
		[7400.0, 8200.0, 792.0],
		[8200.0, 9100.0, 776.0],
		# Beat 4: Eastern Boundary Gate Terrace
		[9100.0, 11400.0, 762.0],
	]

	for seg in segments:
		_add_stone_slab(seg[0], seg[1], seg[2], 1200.0, cap_tex, false)

	# Beat 3 Optional Upper Haste Path: ONE-WAY COLLISION so lower shrine path beneath is 100% unobstructed!
	_add_stone_slab(5480.0, 5630.0, 750.0, 34.0, cap_tex, true)
	_add_stone_slab(5640.0, 6940.0, 692.0, 34.0, cap_tex, true)

	var bedrock := Polygon2D.new()
	bedrock.polygon = PackedVector2Array([
		Vector2(-1200.0, 900.0),
		Vector2(WORLD_WIDTH + 1600.0, 900.0),
		Vector2(WORLD_WIDTH + 1600.0, 2600.0),
		Vector2(-1200.0, 2600.0),
	])
	bedrock.color = Color(0.068, 0.050, 0.084, 1.0)
	bedrock.z_index = -5
	bedrock.light_mask = 2
	bedrock.material = _unshaded_mat
	add_child(bedrock)

	_add_invisible_wall(80.0, 0.0, 1100.0)
	_add_invisible_wall(11340.0, 0.0, 1100.0)


func _add_stone_slab(x0: float, x1: float, top_y: float, height: float, cap_tex: Texture2D, one_way: bool) -> void:
	var width := x1 - x0
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x0 + width * 0.5, top_y + height * 0.5)
	add_child(body)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, height)
	col.shape = rect
	col.one_way_collision = one_way
	col.one_way_collision_margin = 12.0
	body.add_child(col)

	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-width * 0.5, -height * 0.5 + 12.0),
		Vector2(width * 0.5, -height * 0.5 + 12.0),
		Vector2(width * 0.5, height * 0.5),
		Vector2(-width * 0.5, height * 0.5),
	])
	poly.color = Color(0.085, 0.064, 0.102, 1.0)
	poly.light_mask = 1
	body.add_child(poly)

	var tile_w := 1024.0
	var cursor := 0.0
	while cursor < width:
		var slice_w := minf(tile_w, width - cursor)
		var sp := Sprite2D.new()
		sp.texture = cap_tex
		sp.region_enabled = true
		var uv_off := float(int(absf(body.position.x + cursor) * 1.37) % 512)
		sp.region_rect = Rect2(uv_off, 0, slice_w, minf(height + 16.0, 192.0))
		sp.centered = false
		sp.position = Vector2(-width * 0.5 + cursor, -height * 0.5 - 18.0)
		sp.light_mask = 1
		body.add_child(sp)
		cursor += slice_w


func _add_invisible_wall(x_pos: float, y0: float, y1: float) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.position = Vector2(x_pos, (y0 + y1) * 0.5)
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40.0, y1 - y0)
	col.shape = rect
	wall.add_child(col)
	add_child(wall)


func _build_beat_props() -> void:
	var glow_tex := load("res://assets/sprites/fx/fx_glow_radial_soft.png") as Texture2D

	# Beat 1: Carved Sandstone Plinth + Resting Crown (x = 1280, y = 810)
	var plinth := Sprite2D.new()
	plinth.texture = ArtFactory.make_lit_texture("res://assets/sprites/props/prop_stone_plinth.png")
	plinth.position = Vector2(1280, GROUND_BASE_Y - 52)
	plinth.light_mask = 1
	add_child(plinth)

	_plinth_crown_sprite = Sprite2D.new()
	_plinth_crown_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/props/prop_crown_gold.png")
	_plinth_crown_sprite.position = Vector2(1280, GROUND_BASE_Y - 122)
	_plinth_crown_sprite.visible = DharmaState.ch1_crown_laid
	_plinth_crown_sprite.material = _unshaded_mat
	add_child(_plinth_crown_sprite)

	_plinth_light = PointLight2D.new()
	_plinth_light.texture = glow_tex
	_plinth_light.position = Vector2(1280, GROUND_BASE_Y - 118)
	_plinth_light.color = Color(0.95, 0.72, 0.30)
	_plinth_light.energy = 1.15 if DharmaState.ch1_crown_laid else 0.55
	_plinth_light.texture_scale = 1.05
	_plinth_light.range_item_cull_mask = 1
	add_child(_plinth_light)

	# Environmental Storytelling Landmarks along the route (ancient boundary plinths)
	for landmark_x in [3580.0, 8180.0]:
		var lm := Sprite2D.new()
		lm.texture = ArtFactory.make_lit_texture("res://assets/sprites/props/prop_stone_plinth.png")
		lm.position = Vector2(landmark_x, (792.0 if landmark_x < 5000.0 else 776.0) - 44.0)
		lm.scale = Vector2(0.82, 0.82)
		lm.modulate = Color(0.76, 0.70, 0.78)
		lm.z_index = -2
		lm.light_mask = 1
		add_child(lm)

	# Beat 3: Wayside Clay Diya (x = 6020, y = 810)
	_diya_sprite = Sprite2D.new()
	var diya_path := "res://assets/sprites/props/prop_wayside_diya_lit.png" if DharmaState.ch1_diya_lit else "res://assets/sprites/props/prop_wayside_diya_unlit.png"
	_diya_sprite.texture = ArtFactory.make_lit_texture(diya_path, "res://assets/sprites/props/prop_wayside_diya_unlit_normal.png")
	_diya_sprite.position = Vector2(6020, GROUND_BASE_Y - 46)
	_diya_sprite.light_mask = 1
	add_child(_diya_sprite)

	_diya_light = PointLight2D.new()
	_diya_light.texture = glow_tex
	_diya_light.position = Vector2(6038, GROUND_BASE_Y - 76)
	_diya_light.color = Color(0.95, 0.52, 0.22)
	_diya_light.energy = 1.35 if DharmaState.ch1_diya_lit else 0.28
	_diya_light.texture_scale = 1.35 if DharmaState.ch1_diya_lit else 0.42
	_diya_light.range_item_cull_mask = 1
	add_child(_diya_light)

	# Beat 3: Fallen Sandstone Lintel blocking the lower path (x = 6460)
	_lintel_body = StaticBody2D.new()
	_lintel_body.collision_layer = 1
	_lintel_body.position = Vector2(6460 if not DharmaState.ch1_waited_for_dog else 6690, GROUND_BASE_Y - 50)
	add_child(_lintel_body)

	var lcol := CollisionShape2D.new()
	var lrect := RectangleShape2D.new()
	lrect.size = Vector2(142, 94)
	lcol.shape = lrect
	lcol.disabled = DharmaState.ch1_waited_for_dog
	_lintel_body.add_child(lcol)

	_lintel_sprite = Sprite2D.new()
	_lintel_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/props/prop_fallen_lintel.png")
	_lintel_sprite.light_mask = 1
	if DharmaState.ch1_waited_for_dog:
		_lintel_sprite.modulate = Color(0.68, 0.62, 0.70, 0.72)
		_lintel_sprite.z_index = -3
	_lintel_body.add_child(_lintel_sprite)

	# Beat 4: Monumental Ancient Banyan Eastern Boundary Gate (x = 10200, y = 762)
	var gate := Sprite2D.new()
	gate.texture = ArtFactory.make_lit_texture("res://assets/sprites/ch1_hastinapura/env_eastern_archway.png")
	gate.position = Vector2(10200, 762 - 346)
	gate.z_index = 4
	gate.light_mask = 1
	add_child(gate)

	_gate_light = PointLight2D.new()
	_gate_light.texture = glow_tex
	_gate_light.position = Vector2(10420, 620)
	_gate_light.color = Color(0.95, 0.74, 0.42)
	_gate_light.energy = 1.35
	_gate_light.texture_scale = 2.4
	_gate_light.range_item_cull_mask = 1
	add_child(_gate_light)


func _build_lighting_and_particles() -> void:
	var mod := CanvasModulate.new()
	mod.color = Color(0.72, 0.62, 0.74, 1.0)
	add_child(mod)

	_camera = CinematicCamera.new()
	add_child(_camera)

	# Mid-band drifting twilight embers / ash
	var embers := CPUParticles2D.new()
	embers.position = Vector2(0, 60)
	embers.amount = 34
	embers.lifetime = 6.5
	embers.preprocess = 4.0
	embers.texture = load("res://assets/sprites/fx/fx_ember_soft.png")
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(1060, 520)
	embers.direction = Vector2(-1.0, -0.35)
	embers.spread = 22.0
	embers.initial_velocity_min = 16.0
	embers.initial_velocity_max = 44.0
	embers.gravity = Vector2(-6.0, -8.0)
	embers.scale_amount_min = 0.08
	embers.scale_amount_max = 0.22
	embers.color = Color(0.94, 0.58, 0.30, 0.44)
	embers.z_index = 8
	embers.material = _unshaded_mat
	_camera.add_child(embers)


func _build_characters() -> void:
	_player = Yudhishthira.new()
	_player.position = Vector2(520, GROUND_BASE_Y)
	_player.set_wearing_crown(not DharmaState.ch1_crown_laid)
	_player.input_locked = true
	_player.z_index = 3
	add_child(_player)

	var hero_rim := PointLight2D.new()
	hero_rim.texture = load("res://assets/sprites/fx/fx_glow_radial_soft.png")
	hero_rim.position = Vector2(14, -128)
	hero_rim.color = Color(0.94, 0.66, 0.42)
	hero_rim.energy = 0.55
	hero_rim.texture_scale = 0.95
	hero_rim.range_item_cull_mask = 1
	_player.add_child(hero_rim)

	_dog = PariahDog.new()
	_dog.position = Vector2(880, GROUND_BASE_Y)
	_dog.target_player = _player
	_player.jump_started.connect(_dog.on_player_jump)
	_player.kneel_changed.connect(_dog.on_player_kneel)
	_dog.state = PariahDog.AIState.TITLE_SIT
	_dog.z_index = 3
	add_child(_dog)
	_player.set_biome_atmosphere(Color(0.96, 0.66, 0.38, 0.56), Color(0.18, 0.10, 0.14, 1.0), 0.12)
	_dog.set_biome_atmosphere(Color(0.96, 0.66, 0.38, 0.52), Color(0.18, 0.10, 0.14, 1.0), 0.12)

	_camera.follow_target = _player


func _build_diegetic_hints() -> void:
	_hint_walk = _DiegeticGlyph.new()
	_hint_walk.glyph_type = "walk"
	_hint_walk.position = Vector2(520, GROUND_BASE_Y - 245)
	_hint_walk.visible = false
	_hint_walk.z_index = 15
	_hint_walk.material = _unshaded_mat
	add_child(_hint_walk)

	_hint_jump = _DiegeticGlyph.new()
	_hint_jump.glyph_type = "jump"
	_hint_jump.position = Vector2(2980, 745)
	_hint_jump.visible = false
	_hint_jump.z_index = 15
	_hint_jump.material = _unshaded_mat
	add_child(_hint_jump)

	_hint_interact = _DiegeticGlyph.new()
	_hint_interact.glyph_type = "interact"
	_hint_interact.visible = false
	_hint_interact.z_index = 15
	_hint_interact.material = _unshaded_mat
	add_child(_hint_interact)


func _build_post_process_layer() -> void:
	var post_layer := CanvasLayer.new()
	post_layer.layer = 50
	add_child(post_layer)

	var post_rect := ColorRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/post_grain_vignette.gdshader")
	post_rect.material = pmat
	post_layer.add_child(post_rect)

	_exit_mist_rect = ColorRect.new()
	_exit_mist_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_mist_rect.color = Color(0.92, 0.70, 0.42, 0.0)
	post_layer.add_child(_exit_mist_rect)


func _build_ui_and_controls() -> void:
	_touch = TouchControls.new()
	_touch.jump_requested.connect(func(): _player.queue_touch_jump())
	_touch.interact_requested.connect(_attempt_interact)
	add_child(_touch)

	_ui = GameUI.new()
	_ui.set_active_chapter(1)
	_ui.begin_pressed.connect(_on_begin_fresh)
	_ui.continue_pressed.connect(_on_continue_saved)
	_ui.chapter_selected.connect(func(ch: int):
		if ch == 1:
			_on_begin_fresh()
		else:
			DharmaState.set_chapter(ch, false)
			get_tree().change_scene_to_file(ChapterBase.CHAPTER_SCENES[ch])
	)
	_ui.next_chapter_pressed.connect(func():
		DharmaState.set_chapter(2, false)
		get_tree().change_scene_to_file(ChapterBase.CHAPTER_SCENES[2])
	)
	_ui.restart_pressed.connect(_on_restart_chapter)
	_ui.return_to_title_pressed.connect(_on_return_to_title)
	add_child(_ui)


func _on_begin_fresh() -> void:
	DharmaState.reset_chapter_1()
	_reset_world_state(520.0)
	_start_zero_cut_transition()


func _on_continue_saved() -> void:
	if DharmaState.current_chapter > 1:
		get_tree().change_scene_to_file(ChapterBase.CHAPTER_SCENES[clampi(DharmaState.current_chapter, 1, 6)])
		return
	_reset_world_state(DharmaState.checkpoint_x)
	_start_zero_cut_transition()


func _on_restart_chapter() -> void:
	DharmaState.reset_chapter_1()
	_reset_world_state(520.0)
	_in_gameplay = true
	_player.input_locked = false
	_touch.enabled = true
	_dog.state = PariahDog.AIState.FOLLOW
	_camera.transition_to_gameplay(1.1)
	AudioManager.set_gameplay_mix(true)


func _on_return_to_title() -> void:
	_in_gameplay = false
	_player.input_locked = true
	_touch.enabled = false
	_reset_world_state(520.0)
	_dog.position = Vector2(880, GROUND_BASE_Y)
	_dog.state = PariahDog.AIState.TITLE_SIT
	_camera.return_to_title(1.5)
	_ui.show_title()
	AudioManager.set_gameplay_mix(false)


func _reset_world_state(spawn_x: float) -> void:
	_beat_busy = false
	_beat2_scout_triggered = spawn_x > 2900.0
	_beat2_gap_triggered = spawn_x > 4100.0
	_beat3_zoom_triggered = spawn_x > 5500.0
	_beat4_triggered = false
	_chapter_ended = false
	_has_moved_far = spawn_x > 680.0
	_has_jumped_step = spawn_x > 3150.0
	_exit_mist_rect.color.a = 0.0

	_player.position = Vector2(spawn_x, GROUND_BASE_Y - 12.0)
	_player.velocity = Vector2.ZERO
	_player.facing = 1
	_player.anim_override = ""
	_player.set_wearing_crown(not DharmaState.ch1_crown_laid)
	_player.reset_shawl()

	_dog.position = Vector2(spawn_x + 160.0 if spawn_x < 600.0 else spawn_x - 110.0, GROUND_BASE_Y - 10.0)
	_dog.velocity = Vector2.ZERO
	_dog.is_blocked_by_lintel = false

	_plinth_crown_sprite.visible = DharmaState.ch1_crown_laid
	_plinth_light.energy = 1.15 if DharmaState.ch1_crown_laid else 0.55

	var diya_path := "res://assets/sprites/props/prop_wayside_diya_lit.png" if DharmaState.ch1_diya_lit else "res://assets/sprites/props/prop_wayside_diya_unlit.png"
	_diya_sprite.texture = ArtFactory.make_lit_texture(diya_path, "res://assets/sprites/props/prop_wayside_diya_unlit_normal.png")
	_diya_light.energy = 1.35 if DharmaState.ch1_diya_lit else 0.28
	_diya_light.texture_scale = 1.35 if DharmaState.ch1_diya_lit else 0.42

	_lintel_body.position.x = 6690.0 if DharmaState.ch1_waited_for_dog else 6460.0
	var lcol := _lintel_body.get_child(0) as CollisionShape2D
	if lcol:
		lcol.disabled = DharmaState.ch1_waited_for_dog
	_lintel_sprite.modulate = Color(0.68, 0.62, 0.70, 0.72) if DharmaState.ch1_waited_for_dog else Color.WHITE
	_lintel_sprite.z_index = -3 if DharmaState.ch1_waited_for_dog else 0


func _start_zero_cut_transition() -> void:
	AudioManager.play_sfx("ui_begin_swell", -4.0)
	AudioManager.set_gameplay_mix(true)
	_ui.fade_out_title_for_gameplay()
	_camera.transition_to_gameplay(2.1)

	get_tree().create_timer(0.75).timeout.connect(func():
		if is_instance_valid(_dog) and _dog.state == PariahDog.AIState.TITLE_SIT:
			_dog.command_scout_to(1080.0, false)
	)
	get_tree().create_timer(1.5).timeout.connect(func():
		_in_gameplay = true
		if is_instance_valid(_player):
			_player.input_locked = false
		if is_instance_valid(_touch):
			_touch.enabled = true
	)


func _process(delta: float) -> void:
	_flicker_t += delta
	# Living oil-lamp flicker on diya & subtle pulse on plinth light
	if _diya_light:
		var base_e := 1.48 if DharmaState.ch1_diya_lit else 0.24
		var amp := 0.14 if DharmaState.ch1_diya_lit else 0.09
		_diya_light.energy = base_e + sin(_flicker_t * 9.5) * amp + cos(_flicker_t * 15.2) * (amp * 0.45)

	var px := _player.global_position.x
	var prog := clampf(px / WORLD_WIDTH, 0.0, 1.0)
	_sky_mat.set_shader_parameter("progress_x", prog)
	_sky_mat.set_shader_parameter("dharma_warmth", DharmaState.get_dharma_warmth())
	AudioManager.set_wind_openness(clampf((px - 1600.0) / 8500.0, 0.0, 1.0))

	if not _in_gameplay:
		return

	if Input.is_action_just_pressed("pause"):
		_ui.show_pause()
		return

	_player.touch_move_x = _touch.move_axis
	_player.touch_jump_held = _touch.jump_held

	if Input.is_action_just_pressed("interact"):
		_attempt_interact()

	_update_diegetic_onboarding(px)
	_update_interactables(px)
	_update_story_beats(px, delta)


func _update_diegetic_onboarding(px: float) -> void:
	if px > 660.0:
		_has_moved_far = true
	_hint_walk.visible = SettingsManager.touch_hints_enabled and not _has_moved_far and not _beat_busy
	if _hint_walk.visible:
		_hint_walk.position = _player.global_position + Vector2(0, -245)

	if _player.global_position.y < 805.0 and px > 3040.0:
		_has_jumped_step = true
	_hint_jump.visible = SettingsManager.touch_hints_enabled and not _has_jumped_step and px > 2760.0 and px < 3120.0


func _update_interactables(px: float) -> void:
	_active_interactable = ""
	if _beat_busy:
		_hint_interact.visible = false
		_touch.interact_available = false
		return

	if not DharmaState.ch1_crown_laid and absf(px - 1280.0) < 125.0:
		_active_interactable = "crown_plinth"
		_hint_interact.position = Vector2(1280.0, GROUND_BASE_Y - 190.0)
	elif not DharmaState.ch1_diya_lit and absf(px - 6020.0) < 115.0 and _player.global_position.y > 760.0:
		_active_interactable = "wayside_diya"
		_hint_interact.position = Vector2(6020.0, GROUND_BASE_Y - 145.0)
	elif not DharmaState.ch1_waited_for_dog and absf(px - 6360.0) < 120.0 and _player.global_position.y > 760.0:
		_active_interactable = "fallen_lintel"
		_hint_interact.position = Vector2(6460.0, GROUND_BASE_Y - 150.0)

	_hint_interact.visible = not _active_interactable.is_empty()
	_touch.interact_available = _hint_interact.visible


func _attempt_interact() -> void:
	if _beat_busy or _active_interactable.is_empty():
		return
	match _active_interactable:
		"crown_plinth":
			_play_crown_renunciation_beat()
		"wayside_diya":
			_play_diya_relight_beat()
		"fallen_lintel":
			_play_lintel_push_beat()


func _play_crown_renunciation_beat() -> void:
	_beat_busy = true
	_player.input_locked = true
	_player.velocity = Vector2.ZERO
	_player.facing = 1 if _player.global_position.x <= 1280.0 else -1
	_player.anim_override = "kneel"
	_camera.set_story_zoom(1.24, Vector2(40, -110), 1.4)
	_dog.command_sniff_at(1185.0)

	await get_tree().create_timer(0.95).timeout
	_player.set_wearing_crown(false)
	_plinth_crown_sprite.visible = true
	DharmaState.record_crown_laid()
	AudioManager.play_sfx("crown_chime", -2.5)
	AudioManager.duck_music_for_beat(-5.0, 1.8, 3.0)
	SettingsManager.trigger_haptic(35)

	var ltw := create_tween()
	ltw.tween_property(_plinth_light, "energy", 2.1, 0.35)
	ltw.tween_property(_plinth_light, "energy", 1.2, 1.4)

	await get_tree().create_timer(1.6).timeout
	_player.anim_override = ""
	_camera.set_story_zoom(1.10, Vector2(0, -135), 1.6)
	_player.input_locked = false
	_beat_busy = false


func _play_diya_relight_beat() -> void:
	_beat_busy = true
	_player.input_locked = true
	_player.velocity = Vector2.ZERO
	_player.anim_override = "kneel"
	_camera.set_story_zoom(1.22, Vector2(20, -110), 1.2)
	_dog.command_sniff_at(5930.0)

	await get_tree().create_timer(0.75).timeout
	DharmaState.record_diya_lit()
	_diya_sprite.texture = ArtFactory.make_lit_texture(
		"res://assets/sprites/props/prop_wayside_diya_lit.png",
		"res://assets/sprites/props/prop_wayside_diya_unlit_normal.png"
	)
	AudioManager.play_sfx("diya_relight", -2.0)
	SettingsManager.trigger_haptic(26)
	var tw := create_tween()
	tw.tween_property(_diya_light, "texture_scale", 1.45, 0.7)

	await get_tree().create_timer(1.0).timeout
	_player.anim_override = ""
	_camera.set_story_zoom(1.10, Vector2(0, -135), 1.3)
	_player.input_locked = false
	_beat_busy = false


func _play_lintel_push_beat() -> void:
	_beat_busy = true
	_player.input_locked = true
	_player.velocity = Vector2.ZERO
	_player.facing = 1
	_player.anim_override = "push"
	AudioManager.play_sfx("stone_slide", -3.0)
	SettingsManager.trigger_haptic(45)

	var lcol := _lintel_body.get_child(0) as CollisionShape2D
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_lintel_body, "position:x", 6690.0, 1.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_lintel_sprite, "modulate", Color(0.68, 0.62, 0.70, 0.72), 1.55)
	tw.tween_property(_player, "position:x", _player.position.x + 115.0, 1.55).set_trans(Tween.TRANS_SINE)
	await tw.finished

	if lcol:
		lcol.disabled = true
	_lintel_sprite.z_index = -3
	DharmaState.record_waited_for_dog()
	_dog.is_blocked_by_lintel = false
	_dog.follow_offset_x = 82.0
	_dog.release_to_follow()

	_player.anim_override = ""
	_player.input_locked = false
	_beat_busy = false


func _update_story_beats(px: float, delta: float) -> void:
	if not DharmaState.ch1_crown_laid and px > 1680.0:
		_player.global_position.x = 1680.0
		_player.velocity.x = minf(_player.velocity.x, 0.0)
		_plinth_light.energy = 1.45 + sin(_flicker_t * 8.0) * 0.35

	if not _beat2_scout_triggered and px > 2720.0:
		_beat2_scout_triggered = true
		_dog.command_scout_to(3140.0, true)

	if not _beat2_gap_triggered and px > 3940.0:
		_beat2_gap_triggered = true
		_dog.command_scout_to(4410.0, true)

	if not _beat3_zoom_triggered and px > 5420.0:
		_beat3_zoom_triggered = true
		if not DharmaState.ch1_waited_for_dog:
			_dog.is_blocked_by_lintel = true

	if px > 6850.0 and not DharmaState.ch1_waited_for_dog:
		_dog.follow_offset_x = -195.0

	_dog_pause_cooldown = maxf(0.0, _dog_pause_cooldown - delta)
	if absf(_player.velocity.x) < 8.0 and absf(_player.global_position.x - _dog.global_position.x) < 120.0 and not _beat_busy:
		_dog_pause_timer += delta
		if _dog_pause_timer >= 2.0 and _dog_pause_cooldown <= 0.0:
			DharmaState.record_pause_with_dog()
			_dog_pause_cooldown = 10.0
			_dog_pause_timer = 0.0
	else:
		_dog_pause_timer = 0.0

	if not _beat4_triggered and px > 9550.0:
		_beat4_triggered = true
		_camera.set_story_zoom(0.94, Vector2(90, -155), 2.5)
		AudioManager.play_eastern_sea_teaser()
		var align := DharmaState.get_ch1_alignment()
		if align == "compassionate":
			_gate_light.color = Color(0.98, 0.82, 0.50)
			_gate_light.energy = 1.85
			_exit_mist_rect.color = Color(0.95, 0.78, 0.48, 0.0)
			_dog.follow_offset_x = 76.0
		elif align == "partial":
			_gate_light.color = Color(0.90, 0.65, 0.38)
			_gate_light.energy = 1.35
			_exit_mist_rect.color = Color(0.88, 0.66, 0.42, 0.0)
			_dog.follow_offset_x = -48.0
		else:
			_gate_light.color = Color(0.72, 0.50, 0.48)
			_gate_light.energy = 0.95
			_exit_mist_rect.color = Color(0.68, 0.50, 0.48, 0.0)
			_dog.follow_offset_x = -180.0

	if px > 10300.0:
		var mist_t := clampf((px - 10300.0) / 760.0, 0.0, 0.90)
		_exit_mist_rect.color.a = mist_t

	if not _chapter_ended and px >= 11040.0:
		_chapter_ended = true
		_in_gameplay = false
		_player.input_locked = true
		_touch.enabled = false
		DharmaState.record_ch1_completed()
		AudioManager.play_sfx("crown_chime", -4.0, 0.88, 0.92)
		AudioManager.set_gameplay_mix(false)
		_ui.show_chapter_complete()


class _DiegeticGlyph extends Node2D:
	var glyph_type: String = "walk"
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var pulse := 0.55 + 0.35 * sin(_t * 3.2)
		var col := Color(0.96, 0.90, 0.83, pulse)
		if glyph_type == "walk":
			draw_polyline(PackedVector2Array([Vector2(-24, -8), Vector2(-34, 0), Vector2(-24, 8)]), col, 2.4, true)
			draw_polyline(PackedVector2Array([Vector2(24, -8), Vector2(34, 0), Vector2(24, 8)]), col, 2.4, true)
			draw_circle(Vector2(sin(_t * 2.2) * 14.0, 0.0), 3.5, col)
		elif glyph_type == "jump":
			var bob := sin(_t * 3.6) * 5.0
			draw_polyline(PackedVector2Array([Vector2(-12, 6 + bob), Vector2(0, -8 + bob), Vector2(12, 6 + bob)]), col, 2.6, true)
		elif glyph_type == "interact":
			var gold := Color(0.95, 0.72, 0.30, pulse)
			draw_arc(Vector2.ZERO, 16.0 + sin(_t * 3.0) * 3.0, 0.0, TAU, 32, gold, 2.4, true)
			draw_circle(Vector2.ZERO, 4.5, gold)
