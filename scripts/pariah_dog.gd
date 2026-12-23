class_name PariahDog
extends CharacterBody2D

enum AIState {
	TITLE_SIT,
	FOLLOW,
	LEAD_SCOUT,
	WAIT_LOOKBACK,
	SNIFF_SHRINE,
	IDLE_SIT,
	IDLE_CURL,
	BLOCKED_WHIMPER,
}

# Authentic Indian Pariah Dog proportions (lean landrace, ~58px shoulder height)
const BODY_COLOR := Color(0.086, 0.062, 0.100, 1.0)
const BODY_BACK_COLOR := Color(0.060, 0.044, 0.072, 1.0)
const RIM_COLOR := Color(0.90, 0.64, 0.42, 0.48)

const WALK_SPEED: float = 115.0
const TROT_SPEED: float = 235.0
const GALLOP_SPEED: float = 355.0
const GRAVITY: float = 1280.0

# Forelimb bone lengths (scapula sling -> humerus -> elbow [BACK] -> forearm -> paw)
const FORE_L1: float = 19.0
const FORE_L2: float = 21.0
# Hindlimb S-curve bone lengths (hip -> femur -> stifle [FWD] -> tibia -> hock [BACK] -> metatarsus -> paw)
const HIND_L1: float = 19.5
const HIND_L2: float = 19.5
const HIND_META_LEN: float = 15.0

const STAND_CHEST_Y: float = -34.0
const STAND_PELVIS_Y: float = -34.0
const CHEST_HALF_SPAN: float = 19.0
const PELVIS_HALF_SPAN: float = 20.0

const TAIL_SEGS: int = 7
const TAIL_SEG_LEN: float = 7.2

var mode: AIState = AIState.TITLE_SIT
var state: AIState:
	get: return mode
	set(v): mode = v
var is_blocked_by_lintel: bool = false:
	set(v):
		is_blocked_by_lintel = v
		if v:
			mode = AIState.BLOCKED_WHIMPER
		elif mode == AIState.BLOCKED_WHIMPER:
			mode = AIState.FOLLOW
var target_player: Yudhishthira
var follow_offset_x: float = -78.0
var scout_target_x: float = 0.0
var look_target_world: Vector2 = Vector2.ZERO
var facing: float = 1.0

var _time: float = 0.0
var _gait_phase: float = 0.0
var _last_paw_step: int = 0
var _player_idle_timer: float = 0.0
var _whimper_timer: float = 0.0
var _bark_timer: float = 0.0
var _head_glance_timer: float = 0.0
var _glance_at_player: bool = false
var _reaction_hop_cd: float = 0.0
var _player_is_kneeling: bool = false

# Second-order springs for organic canine motion
var _chest_y_spring: RigMath.SecondOrder1D
var _pelvis_y_spring: RigMath.SecondOrder1D
var _chest_pitch_spring: RigMath.SecondOrder1D
var _pelvis_pitch_spring: RigMath.SecondOrder1D
var _head_angle_spring: RigMath.SecondOrder1D
var _ear_f_spring: RigMath.SecondOrder1D
var _ear_b_spring: RigMath.SecondOrder1D
var _sit_spring: RigMath.SecondOrder1D
var _wag_energy: float = 0.35
var _curl_mood: float = 1.0  # +1 curled sickle, 0 flat, -0.6 tucked

# Visual nodes (pure Node2D + Bezier silhouettes + smooth capsule IK)
var _rig_root: Node2D
var _limbs_back: Node2D
var _limbs_front: Node2D
var _pelvis_pivot: Node2D
var _pelvis_sprite: Sprite2D
var _chest_pivot: Node2D
var _chest_sprite: Sprite2D
var _head_pivot: Node2D
var _head_sprite: Sprite2D
var _ear_f: Sprite2D
var _ear_b: Sprite2D
var _contact_shadow: Sprite2D
var _pet_glow_timer: float = 0.0
var _tail_line: Line2D
var _breath_particles: CPUParticles2D
var _char_atmo_mat: ShaderMaterial
var _biome_body_col: Color = BODY_COLOR
var _biome_back_col: Color = BODY_BACK_COLOR
var _biome_rim_col: Color = RIM_COLOR
var _golden_paws_enabled: bool = false
var _brazier_huddle: bool = false

# Verlet sickle tail points
var _tail_pts: PackedVector2Array = PackedVector2Array()
var _tail_prev: PackedVector2Array = PackedVector2Array()

# Solved leg IK dictionaries (LF, RF, LH, RH)
var _chest_pos: Vector2 = Vector2(CHEST_HALF_SPAN, STAND_CHEST_Y)
var _pelvis_pos: Vector2 = Vector2(-PELVIS_HALF_SPAN, STAND_PELVIS_Y)
var _ik_lf: Dictionary = {}
var _ik_rf: Dictionary = {}
var _ik_lh: Dictionary = {}
var _ik_rh: Dictionary = {}
var _paw_lh: Vector2 = Vector2.ZERO
var _paw_rh: Vector2 = Vector2.ZERO
var _paw_lf: Vector2 = Vector2.ZERO
var _paw_rf: Vector2 = Vector2.ZERO
var _sh_lf: Vector2 = Vector2.ZERO
var _sh_rf: Vector2 = Vector2.ZERO
var _hip_lh: Vector2 = Vector2.ZERO
var _hip_rh: Vector2 = Vector2.ZERO


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 12.0

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 38)
	col.shape = rect
	col.position = Vector2(0, -19)
	add_child(col)

	_chest_y_spring = RigMath.SecondOrder1D.new(STAND_CHEST_Y, 4.2, 0.72, 0.0)
	_pelvis_y_spring = RigMath.SecondOrder1D.new(STAND_PELVIS_Y, 4.0, 0.74, 0.0)
	_chest_pitch_spring = RigMath.SecondOrder1D.new(0.0, 3.2, 0.78, 0.0)
	_pelvis_pitch_spring = RigMath.SecondOrder1D.new(0.0, 3.2, 0.78, 0.0)
	_head_angle_spring = RigMath.SecondOrder1D.new(0.0, 2.2, 0.92, 0.0)
	_ear_f_spring = RigMath.SecondOrder1D.new(0.0, 4.2, 0.48, 0.5)
	_ear_b_spring = RigMath.SecondOrder1D.new(-0.08, 4.0, 0.46, 0.5)
	_sit_spring = RigMath.SecondOrder1D.new(1.0 if mode == AIState.TITLE_SIT else 0.0, 2.6, 0.85, 0.0)

	_build_visual_rig()
	_build_sickle_tail()


func _build_visual_rig() -> void:
	_rig_root = Node2D.new()
	_rig_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_rig_root)

	if ResourceLoader.exists("res://shaders/char_atmosphere.gdshader"):
		_char_atmo_mat = ShaderMaterial.new()
		_char_atmo_mat.shader = load("res://shaders/char_atmosphere.gdshader")

	# Far-side legs (LF, LH when facing right) drawn behind trunk
	_limbs_back = _DogLimbLayer.new(self, true)
	_limbs_back.z_index = 0
	_rig_root.add_child(_limbs_back)

	# Pelvis / Haunch segment
	_pelvis_pivot = Node2D.new()
	_pelvis_pivot.z_index = 1
	_rig_root.add_child(_pelvis_pivot)

	_pelvis_sprite = Sprite2D.new()
	_pelvis_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_pelvis.png")
	_pelvis_sprite.scale = Vector2(0.56, 0.56)
	_pelvis_sprite.offset = Vector2(-4, -2)
	_pelvis_sprite.light_mask = 1
	if _char_atmo_mat:
		_pelvis_sprite.material = _char_atmo_mat
	_pelvis_pivot.add_child(_pelvis_sprite)

	# Chest / Thorax segment (independent spine pitch!)
	_chest_pivot = Node2D.new()
	_chest_pivot.z_index = 2
	_rig_root.add_child(_chest_pivot)

	_chest_sprite = Sprite2D.new()
	_chest_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_chest.png")
	_chest_sprite.scale = Vector2(0.56, 0.56)
	_chest_sprite.offset = Vector2(6, -6)
	_chest_sprite.light_mask = 1
	if _char_atmo_mat:
		_chest_sprite.material = _char_atmo_mat
	_chest_pivot.add_child(_chest_sprite)

	# Head pivot (wedge-shaped Indie skull)
	_head_pivot = Node2D.new()
	_head_pivot.z_index = 3
	_chest_pivot.add_child(_head_pivot)

	_ear_b = Sprite2D.new()
	_ear_b.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_ear.png")
	_ear_b.scale = Vector2(0.46, 0.46)
	_ear_b.offset = Vector2(0, -18)
	_ear_b.modulate = Color(0.82, 0.80, 0.85, 1.0)
	_ear_b.z_index = 2
	_head_pivot.add_child(_ear_b)

	_head_sprite = Sprite2D.new()
	_head_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_head.png")
	_head_sprite.scale = Vector2(0.50, 0.50)
	_head_sprite.offset = Vector2(22, -6)
	_head_sprite.z_index = 3
	_head_sprite.light_mask = 1
	if _char_atmo_mat:
		_head_sprite.material = _char_atmo_mat
	_head_pivot.add_child(_head_sprite)

	_ear_f = Sprite2D.new()
	_ear_f.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_ear.png")
	_ear_f.scale = Vector2(0.48, 0.48)
	_ear_f.offset = Vector2(0, -19)
	_ear_f.z_index = 4
	if _char_atmo_mat:
		_ear_f.material = _char_atmo_mat
		_ear_b.material = _char_atmo_mat
	_head_pivot.add_child(_ear_f)

	_breath_particles = CPUParticles2D.new()
	_breath_particles.emitting = false
	_breath_particles.amount = 5
	_breath_particles.lifetime = 0.95
	_breath_particles.position = Vector2(26.0, -4.0)
	_breath_particles.direction = Vector2(1.0, -0.3)
	_breath_particles.spread = 20.0
	_breath_particles.gravity = Vector2(0.0, -12.0)
	_breath_particles.initial_velocity_min = 10.0
	_breath_particles.initial_velocity_max = 22.0
	_breath_particles.scale_amount_min = 0.06
	_breath_particles.scale_amount_max = 0.16
	_breath_particles.color = Color(0.88, 0.94, 1.0, 0.25)
	if ResourceLoader.exists("res://assets/sprites/fx/fx_snow_puff.png"):
		_breath_particles.texture = load("res://assets/sprites/fx/fx_snow_puff.png")
	_head_pivot.add_child(_breath_particles)

	# Near-side legs (RF, RH when facing right) drawn over trunk
	_limbs_front = _DogLimbLayer.new(self, false)
	_limbs_front.z_index = 4
	_rig_root.add_child(_limbs_front)


func _build_sickle_tail() -> void:
	_tail_line = Line2D.new()
	_tail_line.top_level = true
	_tail_line.z_index = 2
	_tail_line.width = 9.0
	_tail_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_tail_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_tail_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_tail_line.default_color = BODY_COLOR
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.6, 0.72))
	curve.add_point(Vector2(1.0, 0.30))
	_tail_line.width_curve = curve
	add_child(_tail_line)

	_tail_pts.resize(TAIL_SEGS)
	_tail_prev.resize(TAIL_SEGS)
	var base := _get_tail_anchor_world()
	for i in range(TAIL_SEGS):
		var p := base + Vector2(-facing * i * TAIL_SEG_LEN * 0.6, -i * TAIL_SEG_LEN * 0.75)
		_tail_pts[i] = p
		_tail_prev[i] = p
	_tail_line.points = _tail_pts


func _get_tail_anchor_world() -> Vector2:
	if _pelvis_pivot:
		return _pelvis_pivot.to_global(Vector2(-facing * 18.0, -7.0))
	return global_position + Vector2(-facing * 36.0, -38.0)


func on_player_jump() -> void:
	# Excited ear prick + playful micro-hop when player jumps!
	_ear_f_spring.yd -= 6.0
	_ear_b_spring.yd -= 5.0
	_wag_energy = minf(1.0, _wag_energy + 0.55)
	if is_on_floor() and _reaction_hop_cd <= 0.0 and mode in [AIState.FOLLOW, AIState.WAIT_LOOKBACK, AIState.IDLE_SIT]:
		velocity.y = -215.0
		_reaction_hop_cd = 1.6


func on_player_kneel(active: bool) -> void:
	_player_is_kneeling = active
	if active and mode in [AIState.FOLLOW, AIState.IDLE_SIT]:
		_wag_energy = 0.75



func command_scout_to(x_pos: float, _look_back: bool = false) -> void:
	scout_target_x = x_pos
	mode = AIState.LEAD_SCOUT

func command_sniff_at(x_pos: float, _duration: float = 0.0) -> void:
	scout_target_x = x_pos
	mode = AIState.SNIFF_SHRINE

func release_to_follow() -> void:
	if mode != AIState.TITLE_SIT:
		mode = AIState.FOLLOW

func set_mode(new_mode: AIState, scout_x: float = 0.0) -> void:
	mode = new_mode
	if scout_x > 0.0:
		scout_target_x = scout_x


func _physics_process(delta: float) -> void:
	_time += delta
	_reaction_hop_cd = maxf(0.0, _reaction_hop_cd - delta)
	_head_glance_timer += delta

	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)

	var desired_vx: float = 0.0
	var want_sit: float = 0.0
	var want_sniff: bool = false
	var want_whimper: bool = false
	var want_lookback: bool = false
	var look_world: Vector2 = Vector2.ZERO

	if target_player:
		var dist_to_player: float = target_player.global_position.x - global_position.x
		var abs_dist: float = absf(dist_to_player)
		if absf(target_player.velocity.x) < 12.0:
			_player_idle_timer += delta
		else:
			_player_idle_timer = 0.0

		look_world = target_player.global_position + Vector2(0, -108)
		if _player_is_kneeling and abs_dist > 70.0 and mode in [AIState.FOLLOW, AIState.IDLE_SIT]:
			# Trot curiously closer when Yudhishthira kneels!
			desired_vx = signf(dist_to_player) * TROT_SPEED * 0.72
			facing = 1.0 if dist_to_player > 0.0 else -1.0

		match mode:
			AIState.TITLE_SIT:
				desired_vx = 0.0
				facing = 1.0
				want_sit = 1.0
				_wag_energy = 0.30
				_curl_mood = 0.90

			AIState.FOLLOW:
				var goal_x: float = target_player.global_position.x + follow_offset_x
				var dx: float = goal_x - global_position.x
				if absf(dx) > 36.0:
					var spd: float = GALLOP_SPEED if absf(dx) > 280.0 else (TROT_SPEED if absf(dx) > 120.0 else WALK_SPEED)
					desired_vx = signf(dx) * spd
					facing = 1.0 if dx > 0.0 else -1.0
					_curl_mood = 0.95
					_wag_energy = lerpf(_wag_energy, 0.45, delta * 2.0)
				else:
					facing = target_player.facing
					if _player_idle_timer > 3.2:
						mode = AIState.IDLE_SIT
				if abs_dist > 960.0:
					global_position = target_player.global_position + Vector2(follow_offset_x, -20.0)
					velocity = Vector2.ZERO
					var ta := _get_tail_anchor_world()
					for ti in range(_tail_pts.size()):
						_tail_pts[ti] = ta + Vector2(-facing * ti * 4.0, -ti * 2.0)
						_tail_prev[ti] = _tail_pts[ti]

			AIState.IDLE_SIT:
				desired_vx = 0.0
				want_sit = 1.0
				_curl_mood = 0.85
				_wag_energy = 0.55 if _player_is_kneeling else 0.35
				if abs_dist > 145.0 or absf(target_player.velocity.x) > 35.0:
					mode = AIState.FOLLOW
				elif _player_idle_timer > 11.0:
					mode = AIState.IDLE_CURL

			AIState.IDLE_CURL:
				desired_vx = 0.0
				want_sit = 1.0
				_curl_mood = 0.2
				_wag_energy = 0.10
				if abs_dist > 130.0 or absf(target_player.velocity.x) > 25.0:
					mode = AIState.FOLLOW

			AIState.LEAD_SCOUT:
				var dx_s: float = scout_target_x - global_position.x
				if absf(dx_s) > 28.0:
					desired_vx = signf(dx_s) * (GALLOP_SPEED if absf(dx_s) > 260.0 else TROT_SPEED)
					facing = 1.0 if dx_s > 0.0 else -1.0
					_curl_mood = 1.05
				else:
					mode = AIState.WAIT_LOOKBACK

			AIState.WAIT_LOOKBACK:
				desired_vx = 0.0
				facing = 1.0
				want_lookback = true
				_curl_mood = 1.0
				_wag_energy = 0.72
				if target_player.global_position.x > global_position.x - 105.0:
					mode = AIState.FOLLOW

			AIState.SNIFF_SHRINE:
				var dx_sh: float = scout_target_x - global_position.x
				if absf(dx_sh) > 28.0:
					desired_vx = signf(dx_sh) * WALK_SPEED * 1.1
					facing = 1.0 if dx_sh > 0.0 else -1.0
				else:
					desired_vx = 0.0
					want_sniff = true
					_curl_mood = 0.15
					_wag_energy = 0.25

			AIState.BLOCKED_WHIMPER:
				desired_vx = 0.0
				facing = 1.0
				want_whimper = true
				_curl_mood = -0.55
				_wag_energy = 0.08
				_whimper_timer += delta
				_bark_timer += delta
				if _head_glance_timer > 2.6:
					_head_glance_timer = 0.0
					_glance_at_player = not _glance_at_player
				want_lookback = _glance_at_player
				if _whimper_timer > 4.2:
					_whimper_timer = 0.0
					AudioManager.play_sfx("dog_whimper_far", -11.0, randf_range(0.95, 1.06))
				if _bark_timer > 6.8:
					_bark_timer = 0.0
					AudioManager.play_sfx("dog_bark_soft", -12.0, randf_range(0.92, 1.04))

	if look_target_world != Vector2.ZERO and not want_lookback:
		look_world = look_target_world

	velocity.x = lerpf(velocity.x, desired_vx, 1.0 - exp(-9.0 * delta))
	move_and_slide()

	# Simple wall anticipation hop
	if is_on_floor() and is_on_wall() and absf(desired_vx) > 25.0:
		velocity.y = -425.0

	_update_gait_and_ik(delta, want_sit, want_sniff, want_whimper, want_lookback, look_world)
	_update_sickle_tail(delta)
	_limbs_back.queue_redraw()
	_limbs_front.queue_redraw()


func trigger_pet_bond() -> void:
	_wag_energy = 1.0
	_curl_mood = 1.15
	_pet_glow_timer = 1.4
	if is_on_floor():
		velocity.y = -210.0
	AudioManager.play_sfx("dog_bark_soft", -10.5, 1.02, 1.12)
	SettingsManager.trigger_haptic(18)


func set_biome_atmosphere(rim_col: Color, haze_col: Color, haze_amt: float = 0.12) -> void:
	_biome_rim_col = rim_col
	_biome_body_col = BODY_COLOR.lerp(haze_col, clampf(haze_amt, 0.0, 0.35))
	_biome_back_col = BODY_BACK_COLOR.lerp(haze_col, clampf(haze_amt * 1.1, 0.0, 0.38))
	if _tail_line:
		_tail_line.default_color = _biome_body_col
	if _char_atmo_mat:
		_char_atmo_mat.set_shader_parameter("rim_color", rim_col)
		_char_atmo_mat.set_shader_parameter("haze_color", haze_col)
		_char_atmo_mat.set_shader_parameter("haze_amount", clampf(haze_amt, 0.0, 0.38))


func set_cold_breath(enabled: bool) -> void:
	if _breath_particles:
		_breath_particles.emitting = enabled


func set_golden_paws(enabled: bool) -> void:
	_golden_paws_enabled = enabled


func set_brazier_huddle(active: bool) -> void:
	_brazier_huddle = active
	if active and is_on_floor() and absf(velocity.x) < 12.0:
		_wag_energy = maxf(_wag_energy, 0.45)


func _spawn_golden_paw_ripple() -> void:
	if not get_parent() or not ResourceLoader.exists("res://assets/sprites/ch6_svarga/fx_radial_glow_256.png"):
		return
	var rip := Sprite2D.new()
	rip.texture = load("res://assets/sprites/ch6_svarga/fx_radial_glow_256.png")
	rip.global_position = global_position + Vector2(facing * 10.0, 2.0)
	rip.scale = Vector2(0.14, 0.045)
	rip.modulate = Color(1.0, 0.90, 0.62, 0.58)
	rip.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	rip.material = mat
	get_parent().add_child(rip)
	var tw := rip.create_tween().set_parallel(true)
	tw.tween_property(rip, "scale", Vector2(0.42, 0.11), 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(rip, "modulate:a", 0.0, 0.72)
	tw.chain().tween_callback(rip.queue_free)


func _sample_dog_ground_y(local_x: float) -> float:
	var space := get_world_2d().direct_space_state
	var origin: Vector2 = global_position + Vector2(local_x, -26.0)
	var dest: Vector2 = origin + Vector2(0.0, 48.0)
	var q := PhysicsRayQueryParameters2D.create(origin, dest, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return 0.0
	return clampf(hit.position.y - global_position.y, -16.0, 18.0)


func _leg_swing_offset(phase: float, duty: float, stride: float, step_h: float) -> Vector2:
	var p: float = fposmod(phase, 1.0)
	if p < duty:
		# Stance phase: foot sweeps smoothly backward on ground
		var u: float = p / maxf(duty, 0.05)
		return Vector2((0.5 - u) * stride, 0.0)
	else:
		# Swing phase: skewed bell curve lifts paw rapidly and sets down softly
		var u: float = (p - duty) / maxf(1.0 - duty, 0.05)
		var x: float = lerpf(-0.5 * stride, 0.5 * stride, smoothstep(0.0, 1.0, u))
		var y: float = -step_h * sin(PI * clampf(u, 0.0, 1.0))
		return Vector2(x, y)


func _update_gait_and_ik(
	delta: float,
	want_sit: float,
	want_sniff: bool,
	want_whimper: bool,
	want_lookback: bool,
	look_world: Vector2
) -> void:
	var speed: float = absf(velocity.x)
	var move_ratio: float = clampf(speed / GALLOP_SPEED, 0.0, 1.0)
	var sit_w: float = _sit_spring.step(want_sit, delta)
	var breath: float = sin(_time * 2.1) * 1.3

	# Blend smoothly between 4-beat Walk -> 2-beat Diagonal Trot -> Rotary Gallop!
	var trot_t: float = clampf((speed - 90.0) / 110.0, 0.0, 1.0)
	var gallop_t: float = clampf((speed - 250.0) / 100.0, 0.0, 1.0)

	var cycle_hz: float = lerpf(1.2, 2.3, trot_t)
	cycle_hz = lerpf(cycle_hz, 3.1, gallop_t)
	var duty: float = lerpf(0.75, 0.50, trot_t)
	duty = lerpf(duty, 0.38, gallop_t)
	var stride: float = lerpf(24.0, 36.0, trot_t)
	stride = lerpf(stride, 48.0, gallop_t)
	var step_h: float = lerpf(9.0, 15.0, trot_t)
	step_h = lerpf(step_h, 22.0, gallop_t)

	if is_on_floor() and speed > 10.0:
		_gait_phase = fposmod(_gait_phase + delta * cycle_hz, 1.0)
		var paw_step: int = int(floor(_gait_phase * (4.0 if trot_t < 0.5 else 2.0)))
		if paw_step != _last_paw_step:
			_last_paw_step = paw_step
			var d_atten := 1.0 - clampf((absf(global_position.x - target_player.global_position.x) if target_player else 0.0) / 720.0, 0.0, 0.85)
			AudioManager.play_dog_paw(d_atten)
			if _golden_paws_enabled:
				_spawn_golden_paw_ripple()

	# Split spine bob & gallop flexion/extension!
	var gallop_flex: float = sin(_gait_phase * TAU) * gallop_t
	var trot_bob: float = absf(sin(_gait_phase * TAU)) * (4.5 * move_ratio)
	var chest_y_t: float = STAND_CHEST_Y - trot_bob + breath * 0.6 + sit_w * (-5.0)
	var pelvis_y_t: float = STAND_PELVIS_Y - trot_bob * 0.85 + sit_w * 15.0 + breath * 0.4
	if want_sniff:
		chest_y_t += 6.0
	if want_whimper:
		chest_y_t += 8.0
		pelvis_y_t += 10.0

	var chest_pitch_t: float = facing * (gallop_flex * 0.22 - sit_w * 0.52)
	var pelvis_pitch_t: float = facing * (-gallop_flex * 0.24 + sit_w * 0.58)
	if want_sniff:
		chest_pitch_t += facing * 0.26

	_chest_pos = Vector2(facing * CHEST_HALF_SPAN, _chest_y_spring.step(chest_y_t, delta))
	_pelvis_pos = Vector2(-facing * PELVIS_HALF_SPAN, _pelvis_y_spring.step(pelvis_y_t, delta))
	var chest_rot: float = _chest_pitch_spring.step(chest_pitch_t, delta)
	var pelvis_rot: float = _pelvis_pitch_spring.step(pelvis_pitch_t, delta)

	_chest_pivot.position = _chest_pos
	_chest_pivot.rotation = chest_rot
	_pelvis_pivot.position = _pelvis_pos
	_pelvis_pivot.rotation = pelvis_rot

	# Breathing ribcage expansion
	_chest_sprite.scale = Vector2(0.56, 0.56 * (1.0 + sin(_time * 2.1) * 0.032))
	var flip: bool = facing < 0.0
	_chest_sprite.flip_h = flip
	_pelvis_sprite.flip_h = flip
	_head_sprite.flip_h = flip
	_head_sprite.offset = Vector2(facing * 22.0, -6.0)
	if _breath_particles:
		_breath_particles.position = Vector2(facing * 26.0, -4.0)
		_breath_particles.direction = Vector2(facing * 0.9, -0.35)
	_ear_f.flip_h = flip
	_ear_b.flip_h = flip

	# Smooth head aim (look_at player, glance back, sniff bob, or whimper dip!)
	_head_pivot.position = Vector2(facing * 15.0, -14.0)
	var head_target_a: float = 0.0
	if want_sniff:
		head_target_a = facing * (0.62 + sin(_time * 16.0) * 0.06)
	elif want_whimper:
		head_target_a = facing * 0.34
	elif want_lookback:
		head_target_a = -facing * 0.32
	elif look_world != Vector2.ZERO:
		var rel: Vector2 = look_world - _head_pivot.global_position
		var local_angle: float = Vector2(maxf(absf(rel.x), 12.0), rel.y).angle()
		head_target_a = clampf(local_angle, -0.42, 0.36) * facing * 0.42
	head_target_a -= chest_rot * 0.72
	_head_pivot.rotation = _head_angle_spring.step(head_target_a, delta)

	# Spring-damped semi-pricked ears reacting to velocity & mood
	var ear_mood: float = -0.78 if want_whimper else (0.18 if want_sniff else 0.05)
	var ear_vel: float = clampf(velocity.y * 0.0008, -0.35, 0.45)
	_ear_f.position = Vector2(facing * 6.0, -16.0)
	_ear_b.position = Vector2(facing * 1.0, -15.0)
	_ear_f.rotation = _ear_f_spring.step(facing * (ear_mood + ear_vel), delta)
	_ear_b.rotation = _ear_b_spring.step(facing * (ear_mood - 0.10 + ear_vel * 0.9), delta)

	# --- 4-LEG GAIT PHASE OFFSETS ---
	# 4-beat walk: LH=0.00, LF=0.25, RH=0.50, RF=0.75
	# 2-beat diagonal trot: LF=0.00, RH=0.00, RF=0.50, LH=0.50
	# Rotary gallop: LH=0.00, RH=0.14, RF=0.52, LF=0.66
	var ph_lh: float = _gait_phase
	var ph_lf: float = lerpf(0.25, 0.00, trot_t)
	ph_lf = lerpf(ph_lf, 0.66, gallop_t)
	var ph_rh: float = lerpf(0.50, 0.00, trot_t)
	ph_rh = lerpf(ph_rh, 0.14, gallop_t)
	var ph_rf: float = lerpf(0.75, 0.50, trot_t)
	ph_rf = lerpf(ph_rf, 0.52, gallop_t)

	var active_move: float = 1.0 if speed > 10.0 else 0.0
	var off_lf := _leg_swing_offset(_gait_phase + ph_lf, duty, stride, step_h) * active_move
	var off_rf := _leg_swing_offset(_gait_phase + ph_rf, duty, stride, step_h) * active_move
	var off_lh := _leg_swing_offset(_gait_phase + ph_lh, duty, stride, step_h) * active_move
	var off_rh := _leg_swing_offset(_gait_phase + ph_rh, duty, stride, step_h) * active_move

	# Scapula sling micro-shift on forelimbs
	_sh_lf = _chest_pos + Vector2(facing * 4.0, 5.0 + off_lf.y * 0.10)
	_sh_rf = _chest_pos + Vector2(facing * 10.0, 6.0 + off_rf.y * 0.10)
	_hip_lh = _pelvis_pos + Vector2(-facing * 6.0, 4.0)
	_hip_rh = _pelvis_pos + Vector2(-facing * 2.0, 5.0)

	var fg_y := _sample_dog_ground_y(facing * 18.0)
	var bg_y := _sample_dog_ground_y(-facing * 18.0)
	if not is_on_floor():
		# Distinct airborne leap pose (forepaws reach forward, hindpaws tuck back)
		_paw_lf = Vector2(_sh_lf.x + facing * 16.0, -12.0)
		_paw_rf = Vector2(_sh_rf.x + facing * 22.0, -8.0)
		_paw_lh = Vector2(_hip_lh.x - facing * 14.0, -10.0)
		_paw_rh = Vector2(_hip_rh.x - facing * 10.0, -14.0)
	else:
		_paw_lf = Vector2(_sh_lf.x + off_lf.x * facing + facing * 1.0, off_lf.y + fg_y)
		_paw_rf = Vector2(_sh_rf.x + off_rf.x * facing + facing * 3.0, off_rf.y + fg_y)
		if want_whimper and sin(_time * 4.2) > 0.35:
			_paw_rf += Vector2(facing * 14.0, -14.0 - sin(_time * 12.0) * 5.0)
		_paw_lh = Vector2(_hip_lh.x + off_lh.x * facing - facing * 4.0, off_lh.y + bg_y).lerp(Vector2(_pelvis_pos.x + facing * 18.0, -2.0 + bg_y), sit_w)
		_paw_rh = Vector2(_hip_rh.x + off_rh.x * facing - facing * 1.0, off_rh.y + bg_y).lerp(Vector2(_pelvis_pos.x + facing * 22.0, -2.0 + bg_y), sit_w)

	if _contact_shadow:
		var mid_g := (fg_y + bg_y) * 0.5
		var sf := clampf(1.0 - maxf(0.0, mid_g) / 140.0, 0.0, 1.0)
		_contact_shadow.visible = sf > 0.08
		_contact_shadow.position = Vector2(0.0, mid_g + 2.0)
		_contact_shadow.scale = Vector2(lerpf(0.24, 0.56, sf), lerpf(0.20, 0.42, sf))
		_contact_shadow.modulate.a = sf * 0.68

	# Forelimb elbow bends BACKWARD (+facing in Godot +Y down)
	_ik_lf = RigMath.solve_two_bone_ik(_sh_lf, _paw_lf, FORE_L1, FORE_L2, facing)
	_ik_rf = RigMath.solve_two_bone_ik(_sh_rf, _paw_rf, FORE_L1, FORE_L2, facing)

	# Hindlimb TRUE S-CURVE: compute hock anchor above & behind paw, then solve hip->stifle->hock (stifle bends FORWARD = -facing!)
	var hock_lh := _paw_lh + Vector2(-facing * 8.0, -HIND_META_LEN).lerp(Vector2(-facing * 15.0, -4.0), sit_w)
	var hock_rh := _paw_rh + Vector2(-facing * 8.0, -HIND_META_LEN).lerp(Vector2(-facing * 15.0, -4.0), sit_w)
	_ik_lh = RigMath.solve_two_bone_ik(_hip_lh, hock_lh, HIND_L1, HIND_L2, -facing)
	_ik_rh = RigMath.solve_two_bone_ik(_hip_rh, hock_rh, HIND_L1, HIND_L2, -facing)


func _update_sickle_tail(delta: float) -> void:
	var dt: float = minf(delta, 0.033)
	var anchor: Vector2 = _get_tail_anchor_world()
	_tail_pts[0] = anchor
	_tail_prev[0] = anchor

	var wag_freq: float = lerpf(2.2, 7.8, _wag_energy)
	var wag_swing: float = sin(_time * wag_freq) * lerpf(8.0, 48.0, _wag_energy)
	for i in range(1, TAIL_SEGS):
		var cur: Vector2 = _tail_pts[i]
		var vel: Vector2 = (cur - _tail_prev[i]) * 0.80
		_tail_prev[i] = cur
		var t: float = float(i) / float(TAIL_SEGS - 1)
		# Sickle curl bias curls upward & forward over the back when happy/alert!
		var curl_x: float = facing * (_curl_mood * 280.0 * t * t) - facing * (1.0 - maxf(_curl_mood, 0.0)) * 260.0
		var curl_y: float = -_curl_mood * 460.0 * (1.0 - t * 0.4) + wag_swing * t * 3.0
		_tail_pts[i] = cur + vel + Vector2(curl_x, curl_y) * (dt * dt)

	for _iter in range(4):
		_tail_pts[0] = anchor
		for i in range(1, TAIL_SEGS):
			var diff: Vector2 = _tail_pts[i] - _tail_pts[i - 1]
			var d: float = diff.length()
			if d > 0.001:
				var corr: Vector2 = diff * ((d - TAIL_SEG_LEN) / d)
				if i == 1:
					_tail_pts[i] -= corr
				else:
					_tail_pts[i] -= corr * 0.72
					_tail_pts[i - 1] += corr * 0.28
	_tail_line.points = _tail_pts


## Seamless organic canine limb renderer (forelimbs + true S-curve hindlimbs with hock & paw).
class _DogLimbLayer extends Node2D:
	var dog: PariahDog
	var draw_back: bool

	func _init(p_dog: PariahDog, p_back: bool) -> void:
		dog = p_dog
		draw_back = p_back

	func _draw() -> void:
		if not dog or dog._ik_lf.is_empty():
			return
		var col: Color = dog._biome_back_col if draw_back else dog._biome_body_col

		# Forelimb (shoulder -> elbow [BACK] -> wrist/paw)
		var sh: Vector2 = dog._sh_lf if draw_back else dog._sh_rf
		var f_ik: Dictionary = dog._ik_lf if draw_back else dog._ik_rf
		draw_colored_polygon(RigMath.build_capsule_points(sh, f_ik.mid, 5.4, 3.6, 8), col)
		draw_colored_polygon(RigMath.build_capsule_points(f_ik.mid, f_ik.end, 3.6, 2.5, 8), col)
		draw_circle(f_ik.mid, 3.7, col)
		draw_colored_polygon(RigMath.build_capsule_points(f_ik.end, f_ik.end + Vector2(dog.facing * 5.0, 0.0), 2.6, 2.1, 6), col)

		# Hindlimb TRUE S-CURVE (hip -> stifle [FWD] -> hock [BACK] -> metatarsus -> paw)
		var hip: Vector2 = dog._hip_lh if draw_back else dog._hip_rh
		var h_ik: Dictionary = dog._ik_lh if draw_back else dog._ik_rh
		var paw: Vector2 = dog._paw_lh if draw_back else dog._paw_rh
		draw_colored_polygon(RigMath.build_capsule_points(hip, h_ik.mid, 7.0, 4.4, 8), col)
		draw_colored_polygon(RigMath.build_capsule_points(h_ik.mid, h_ik.end, 4.4, 3.0, 8), col)
		draw_colored_polygon(RigMath.build_capsule_points(h_ik.end, paw, 3.0, 2.3, 8), col)
		draw_circle(h_ik.mid, 4.5, col)
		draw_circle(h_ik.end, 3.1, col)
		draw_colored_polygon(RigMath.build_capsule_points(paw, paw + Vector2(dog.facing * 5.2, 0.0), 2.5, 2.0, 6), col)

		if not draw_back:
			draw_line(sh + Vector2(dog.facing * 3.0, 0), f_ik.mid + Vector2(dog.facing * 2.2, 0), dog._biome_rim_col, 1.1, true)
			draw_line(hip + Vector2(dog.facing * 4.0, 0), h_ik.mid + Vector2(dog.facing * 3.0, 0), dog._biome_rim_col, 1.1, true)
