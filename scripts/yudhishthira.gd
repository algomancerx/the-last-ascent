class_name Yudhishthira
extends CharacterBody2D

signal jump_started
signal kneel_changed(is_kneeling: bool)
signal footstep_planted(world_pos: Vector2, surface: String)
signal landed_impact(impact: float)

# Tuned movement & jump parameters (derived from pixels & seconds)
const WALK_SPEED: float = 225.0
const GROUND_ACCEL: float = 880.0
const GROUND_DECEL: float = 760.0
const TURN_ACCEL: float = 1520.0
const AIR_ACCEL: float = 480.0
const JUMP_HEIGHT: float = 142.0
const TIME_TO_APEX: float = 0.43
const BASE_GRAVITY: float = (2.0 * JUMP_HEIGHT) / (TIME_TO_APEX * TIME_TO_APEX)
const JUMP_VELOCITY: float = -(2.0 * JUMP_HEIGHT) / TIME_TO_APEX
const RELEASE_GRAVITY_MULT: float = 2.0
const APEX_GRAVITY_MULT: float = 0.50
const APEX_SPEED_THRESHOLD: float = 115.0
const FALL_GRAVITY_MULT: float = 1.28
const COYOTE_TIME: float = 0.13
const JUMP_BUFFER: float = 0.13

# Limb lengths (proportional, dignified royal silhouette ~150px tall)
const THIGH_LEN: float = 33.0
const SHIN_LEN: float = 34.0
const UPPER_ARM_LEN: float = 26.0
const FOREARM_LEN: float = 25.0
const STAND_HIP_HEIGHT: float = 61.0
const KNEEL_HIP_HEIGHT: float = 34.0

const BODY_COLOR := Color(0.078, 0.055, 0.094, 1.0)
const BODY_BACK_COLOR := Color(0.058, 0.042, 0.072, 1.0)
const RIM_COLOR := Color(0.89, 0.61, 0.38, 0.52)

var input_enabled: bool = false
var input_locked: bool:
	get: return not input_enabled
	set(v): input_enabled = not v
var touch_move_x: float:
	get: return touch_move_axis
	set(v): touch_move_axis = v
var anim_override: String = "":
	set(v):
		anim_override = v
		if v == "bow" or v == "kneel":
			set_kneeling(true, global_position + Vector2(facing * 48.0, -30.0))
		elif v == "push":
			is_pushing = true
			set_kneeling(false)
		else:
			is_pushing = false
			set_kneeling(false)

var facing: float = 1.0
var is_pushing: bool = false
var push_contact_world: Vector2 = Vector2.ZERO
var push_active_blend: float = 0.0
var is_kneeling: bool = false
var bow_target_world: Vector2 = Vector2.ZERO
var crown_visible: bool = true:
	set(v):
		crown_visible = v
		if _crown_sprite:
			_crown_sprite.visible = v

var touch_move_axis: float = 0.0
var touch_jump_held: bool = false
var _jump_elapsed: float = 0.0

var _coyote_left: float = -1.0
var _jump_buffer_left: float = -1.0
var _is_jumping: bool = false
var _was_on_floor: bool = true
var _prev_vx: float = 0.0
var _last_impact_vy: float = 0.0

var _stride_phase: float = 0.0
var _last_step_half: int = 0
var _time: float = 0.0
var _wind_strength: float = 0.45

# Second-order springs for organic weight & follow-through
var _hip_y_spring: RigMath.SecondOrder1D
var _lean_spring: RigMath.SecondOrder1D
var _head_pitch_spring: RigMath.SecondOrder1D
var _squash_spring: RigMath.SecondOrder1D
var _kneel_spring: RigMath.SecondOrder1D
var _push_spring: RigMath.SecondOrder1D
var _face_lerp: float = 1.0

# Ground raycast anti-jitter state
var _ground_l_smooth: float = 0.0
var _ground_r_smooth: float = 0.0
var _ground_slope_l: float = 0.0
var _ground_slope_r: float = 0.0

# Visual nodes (pure Node2D + anti-aliased Bezier sprites + seamless capsule IK)
var _rig_root: Node2D
var _limbs_drawer: Node2D
var _torso_pivot: Node2D
var _torso_sprite: Sprite2D
var _dhoti_sprite: Sprite2D
var _shawl_wrap_sprite: Sprite2D
var _head_pivot: Node2D
var _head_sprite: Sprite2D
var _crown_sprite: Sprite2D
var _dust_particles: CPUParticles2D
var _contact_shadow: Sprite2D
var _dhoti_hem_poly: Polygon2D
var _breath_particles: CPUParticles2D
var _char_atmo_mat: ShaderMaterial
var _biome_body_col: Color = BODY_COLOR
var _biome_back_col: Color = BODY_BACK_COLOR
var _biome_rim_col: Color = RIM_COLOR

# Solved IK joints in rig-local space (used by _limbs_drawer)
var _ik_leg_f: Dictionary = {}
var _ik_leg_b: Dictionary = {}
var _ik_arm_f: Dictionary = {}
var _ik_arm_b: Dictionary = {}
var _hip_pos: Vector2 = Vector2(0, -STAND_HIP_HEIGHT)
var _sh_pos_f: Vector2 = Vector2(0, -104)
var _sh_pos_b: Vector2 = Vector2(0, -104)
var _foot_angle_f: float = 0.0
var _foot_angle_b: float = 0.0

# Flowing 12-segment Verlet saffron shawl
const SHAWL_SEGS: int = 12
const SHAWL_SEG_LEN: float = 11.5
var _shawl_pts: PackedVector2Array = PackedVector2Array()
var _shawl_prev: PackedVector2Array = PackedVector2Array()
var _shawl_line: Line2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 14.0
	floor_max_angle = deg_to_rad(46.0)

	var col := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 20.0
	cap.height = 142.0
	col.shape = cap
	col.position = Vector2(0, -71)
	add_child(col)

	_hip_y_spring = RigMath.SecondOrder1D.new(-STAND_HIP_HEIGHT, 3.6, 0.68, 0.0)
	_lean_spring = RigMath.SecondOrder1D.new(0.0, 2.8, 0.72, 0.25)
	_head_pitch_spring = RigMath.SecondOrder1D.new(0.0, 2.2, 0.85, 0.0)
	_squash_spring = RigMath.SecondOrder1D.new(0.0, 4.2, 0.52, 0.0)
	_kneel_spring = RigMath.SecondOrder1D.new(0.0, 2.4, 0.90, 0.0)
	_push_spring = RigMath.SecondOrder1D.new(0.0, 3.5, 0.85, 0.0)

	_build_visual_rig()
	_build_verlet_shawl()
	_build_dust_particles()


func _build_visual_rig() -> void:
	_rig_root = Node2D.new()
	_rig_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_rig_root)

	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	if ResourceLoader.exists("res://shaders/char_atmosphere.gdshader"):
		_char_atmo_mat = ShaderMaterial.new()
		_char_atmo_mat.shader = load("res://shaders/char_atmosphere.gdshader")

	# Limb drawer renders back legs/arms, then body sprites draw over, or we split back/front!
	var back_limbs := _LimbLayer.new(self, true)
	back_limbs.z_index = 0
	_rig_root.add_child(back_limbs)

	# Dhoti (lower pleated cloth anchored to hip)
	_dhoti_sprite = Sprite2D.new()
	_dhoti_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_dhoti.png")
	_dhoti_sprite.scale = Vector2(0.76, 0.78)
	_dhoti_sprite.offset = Vector2(0, 32)
	_dhoti_sprite.z_index = 1
	_dhoti_sprite.light_mask = 1
	if _char_atmo_mat:
		_dhoti_sprite.material = _char_atmo_mat
	_rig_root.add_child(_dhoti_sprite)

	# Dynamic flowing cloth dhoti hem responding to stride, jump, and wind
	_dhoti_hem_poly = Polygon2D.new()
	_dhoti_hem_poly.z_index = 1
	_dhoti_hem_poly.color = _biome_body_col
	_rig_root.add_child(_dhoti_hem_poly)

	# Torso pivot at hip joint
	_torso_pivot = Node2D.new()
	_torso_pivot.z_index = 2
	_rig_root.add_child(_torso_pivot)

	_torso_sprite = Sprite2D.new()
	_torso_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_torso.png")
	_torso_sprite.scale = Vector2(0.76, 0.78)
	_torso_sprite.offset = Vector2(0, -40)
	_torso_sprite.light_mask = 1
	if _char_atmo_mat:
		_torso_sprite.material = _char_atmo_mat
	_torso_pivot.add_child(_torso_sprite)

	# Saffron shoulder drape (Uttariya) — unshaded warm focal accent
	_shawl_wrap_sprite = Sprite2D.new()
	_shawl_wrap_sprite.texture = load("res://assets/sprites/chars/yudhi_shawl_wrap.png") as Texture2D
	_shawl_wrap_sprite.scale = Vector2(0.78, 0.78)
	_shawl_wrap_sprite.position = Vector2(-2, -52)
	_shawl_wrap_sprite.material = unshaded
	_shawl_wrap_sprite.z_index = 3
	_torso_pivot.add_child(_shawl_wrap_sprite)

	# Head pivot at neck base
	_head_pivot = Node2D.new()
	_head_pivot.position = Vector2(2, -62)
	_head_pivot.z_index = 4
	_torso_pivot.add_child(_head_pivot)

	_head_sprite = Sprite2D.new()
	_head_sprite.texture = ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_head.png")
	_head_sprite.scale = Vector2(0.66, 0.66)
	_head_sprite.offset = Vector2(-4, -30)
	_head_sprite.light_mask = 1
	if _char_atmo_mat:
		_head_sprite.material = _char_atmo_mat
	_head_pivot.add_child(_head_sprite)

	_breath_particles = CPUParticles2D.new()
	_breath_particles.emitting = false
	_breath_particles.amount = 6
	_breath_particles.lifetime = 1.15
	_breath_particles.position = Vector2(14.0, -24.0)
	_breath_particles.direction = Vector2(1.0, -0.35)
	_breath_particles.spread = 22.0
	_breath_particles.gravity = Vector2(0.0, -14.0)
	_breath_particles.initial_velocity_min = 12.0
	_breath_particles.initial_velocity_max = 26.0
	_breath_particles.scale_amount_min = 0.08
	_breath_particles.scale_amount_max = 0.22
	_breath_particles.color = Color(0.88, 0.94, 1.0, 0.28)
	if ResourceLoader.exists("res://assets/sprites/fx/fx_snow_puff.png"):
		_breath_particles.texture = load("res://assets/sprites/fx/fx_snow_puff.png")
	_head_pivot.add_child(_breath_particles)

	_crown_sprite = Sprite2D.new()
	_crown_sprite.texture = load("res://assets/sprites/props/prop_crown_gold.png") as Texture2D
	_crown_sprite.scale = Vector2(0.56, 0.56)
	_crown_sprite.position = Vector2(2, -39)
	_crown_sprite.material = unshaded
	_crown_sprite.z_index = 5
	_head_pivot.add_child(_crown_sprite)

	# Front limbs (near leg + near arm) drawn seamlessly on top
	_limbs_drawer = _LimbLayer.new(self, false)
	_limbs_drawer.z_index = 6
	_rig_root.add_child(_limbs_drawer)


func _build_verlet_shawl() -> void:
	_shawl_line = Line2D.new()
	_shawl_line.top_level = true
	_shawl_line.z_index = 7
	_shawl_line.width = 16.0
	_shawl_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_shawl_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_shawl_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_shawl_line.default_color = Color(0.84, 0.34, 0.16, 0.96)
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_shawl_line.material = unshaded
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.55, 0.78))
	curve.add_point(Vector2(1.0, 0.32))
	_shawl_line.width_curve = curve
	add_child(_shawl_line)
	reset_shawl()


func _build_dust_particles() -> void:
	_contact_shadow = Sprite2D.new()
	_contact_shadow.z_index = -6
	if ResourceLoader.exists("res://assets/sprites/fx/fx_shadow_ellipse.png"):
		_contact_shadow.texture = load("res://assets/sprites/fx/fx_shadow_ellipse.png")
	_contact_shadow.position = Vector2(0.0, 2.0)
	_contact_shadow.scale = Vector2(0.72, 0.58)
	add_child(_contact_shadow)

	_dust_particles = CPUParticles2D.new()
	_dust_particles.emitting = false
	_dust_particles.one_shot = true
	_dust_particles.amount = 7
	_dust_particles.lifetime = 0.55
	_dust_particles.explosiveness = 0.85
	_dust_particles.direction = Vector2(0, -1)
	_dust_particles.spread = 65.0
	_dust_particles.gravity = Vector2(0, 75)
	_dust_particles.initial_velocity_min = 18.0
	_dust_particles.initial_velocity_max = 58.0
	_dust_particles.scale_amount_min = 0.16
	_dust_particles.scale_amount_max = 0.34
	_dust_particles.texture = load("res://assets/sprites/fx/fx_glow_radial_soft.png") as Texture2D
	_dust_particles.color = Color(0.88, 0.70, 0.50, 0.34)
	_dust_particles.position = Vector2(0, -3)
	_dust_particles.z_index = 8
	add_child(_dust_particles)


func reset_shawl() -> void:
	_shawl_pts.resize(SHAWL_SEGS)
	_shawl_prev.resize(SHAWL_SEGS)
	var anchor: Vector2 = _get_shawl_anchor_world()
	for i in range(SHAWL_SEGS):
		var p: Vector2 = anchor + Vector2(-facing * i * SHAWL_SEG_LEN, i * 2.2)
		_shawl_pts[i] = p
		_shawl_prev[i] = p
	if _shawl_line:
		_shawl_line.points = _shawl_pts


func set_wearing_crown(wearing: bool) -> void:
	crown_visible = wearing

func set_wind_strength(strength: float) -> void:
	_wind_strength = clampf(strength, 0.15, 1.4)


func queue_touch_jump() -> void:
	request_jump()

func request_jump() -> void:
	if input_enabled and not is_kneeling:
		_jump_buffer_left = JUMP_BUFFER


func set_kneeling(active: bool, target_world: Vector2 = Vector2.ZERO) -> void:
	if is_kneeling != active:
		is_kneeling = active
		kneel_changed.emit(active)
	bow_target_world = target_world


func play_gentle_bow() -> void:
	set_kneeling(true, global_position + Vector2(facing * 52.0, -28.0))
	var tw := create_tween()
	tw.tween_interval(1.05)
	tw.tween_callback(func() -> void: set_kneeling(false))


func _get_shawl_anchor_world() -> Vector2:
	if _torso_pivot:
		return _torso_pivot.to_global(Vector2(-facing * 9.0, -52.0))
	return global_position + Vector2(-facing * 9.0, -108.0)


func _physics_process(delta: float) -> void:
	_time += delta

	if is_on_floor():
		_coyote_left = COYOTE_TIME
		if _is_jumping and velocity.y >= 0.0:
			_is_jumping = false
	else:
		_coyote_left -= delta
	_jump_buffer_left -= delta

	var move_input: float = 0.0
	if input_enabled and not is_kneeling:
		var kb: float = Input.get_axis("move_left", "move_right")
		if absf(kb) > 0.05:
			move_input = kb
		elif absf(touch_move_axis) > 0.02:
			move_input = touch_move_axis
		if Input.is_action_just_pressed("jump"):
			_jump_buffer_left = JUMP_BUFFER

	if absf(move_input) > 0.08 and not is_pushing:
		facing = 1.0 if move_input > 0.0 else -1.0

	var target_vx: float = move_input * (WALK_SPEED * 0.50 if is_pushing else WALK_SPEED)
	var turning: bool = (absf(move_input) > 0.1 and signf(move_input) != signf(velocity.x) and absf(velocity.x) > 35.0)
	if is_on_floor():
		var accel: float = TURN_ACCEL if turning else (GROUND_ACCEL if absf(target_vx) > 4.0 else GROUND_DECEL)
		velocity.x = move_toward(velocity.x, target_vx, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, target_vx, AIR_ACCEL * delta)

	# State-based variable jump height & apex hang-time
	if not is_on_floor():
		var g: float = BASE_GRAVITY
		_jump_elapsed += delta
		if velocity.y < 0.0:
			var jump_held: bool = Input.is_action_pressed("jump") or touch_jump_held
			if absf(velocity.y) < APEX_SPEED_THRESHOLD:
				g *= APEX_GRAVITY_MULT
			elif _is_jumping and not jump_held and _jump_elapsed > 0.07:
				g *= RELEASE_GRAVITY_MULT
		else:
			if absf(velocity.y) < APEX_SPEED_THRESHOLD:
				g *= APEX_GRAVITY_MULT
			else:
				g *= FALL_GRAVITY_MULT
		velocity.y = minf(velocity.y + g * delta, 980.0)
	else:
		_last_impact_vy = maxf(_last_impact_vy, 0.0)

	# Execute buffered / coyote jump (must reset _coyote_left to -1.0!)
	if _jump_buffer_left >= 0.0 and _coyote_left >= 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote_left = -1.0
		_jump_buffer_left = -1.0
		_is_jumping = true
		_jump_elapsed = 0.0
		_squash_spring.yd -= 3.2  # vertical takeoff stretch
		_dust_particles.restart()
		AudioManager.play_sfx("jump_cloth", -11.0, 1.0)
		jump_started.emit()

	# Surface-tinted dust + turnaround skid puff
	_tint_dust_for_surface()
	if is_on_floor() and turning and absf(velocity.x) > 130.0:
		_dust_particles.restart()

	var pre_vx: float = velocity.x
	var pre_vy: float = velocity.y
	move_and_slide()

	# Gentle upward corner correction when barely clipping an overhang edge
	if is_on_ceiling() and pre_vy < -80.0:
		for nudge in [-10.0, 10.0]:
			if not test_move(global_transform.translated(Vector2(nudge, 0.0)), Vector2(0.0, -8.0)):
				global_position.x += nudge
				velocity.y = pre_vy * 0.88
				break

	var accel_x: float = (velocity.x - _prev_vx) / maxf(delta, 0.001)
	_prev_vx = velocity.x

	# Landing impact squash / knee absorb + surface-aware SFX + haptic
	if not _was_on_floor and is_on_floor():
		var impact: float = clampf(pre_vy / 720.0, 0.25, 1.0)
		_squash_spring.yd += 4.6 * impact
		_hip_y_spring.yd += 220.0 * impact
		_dust_particles.restart()
		AudioManager.play_land_sfx(impact)
		SettingsManager.trigger_haptic(int(lerpf(10.0, 26.0, impact)))
		landed_impact.emit(impact)
	_was_on_floor = is_on_floor()

	# Update grounded contact shadow ellipse based on height above terrain
	if _contact_shadow:
		var g_info := _sample_ground_y(0.0)
		if g_info.hit:
			var h_above := maxf(0.0, float(g_info.y))
			var s_fade := clampf(1.0 - h_above / 210.0, 0.0, 1.0)
			_contact_shadow.visible = s_fade > 0.05
			_contact_shadow.position = Vector2(0.0, float(g_info.y) + 2.0)
			_contact_shadow.scale = Vector2(lerpf(0.32, 0.78, s_fade), lerpf(0.28, 0.56, s_fade))
			_contact_shadow.modulate.a = s_fade * 0.72
		else:
			_contact_shadow.visible = false

	_update_procedural_ik(delta, accel_x, pre_vx)
	_update_verlet_shawl(delta)
	_queue_limb_redraw()


func _tint_dust_for_surface() -> void:
	if not _dust_particles:
		return
	match AudioManager.current_surface:
		"ice":
			_dust_particles.color = Color(0.84, 0.92, 0.98, 0.42)
		"mud":
			_dust_particles.color = Color(0.46, 0.24, 0.20, 0.44)
		"water":
			_dust_particles.color = Color(0.68, 0.88, 0.92, 0.48)
		"cloud":
			_dust_particles.color = Color(0.98, 0.92, 0.78, 0.44)
		_:
			_dust_particles.color = Color(0.88, 0.70, 0.50, 0.34)


func _sample_ground_y(local_x: float) -> Dictionary:
	var space := get_world_2d().direct_space_state
	var origin: Vector2 = global_position + Vector2(local_x, -STAND_HIP_HEIGHT)
	var dest: Vector2 = origin + Vector2(0.0, STAND_HIP_HEIGHT + 24.0)
	var q := PhysicsRayQueryParameters2D.create(origin, dest, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return {"hit": false, "y": 0.0, "slope": 0.0}
	var local_y: float = hit.position.y - global_position.y
	var normal: Vector2 = hit.normal
	var slope: float = atan2(normal.y, normal.x) + PI * 0.5
	return {"hit": true, "y": local_y, "slope": clampf(slope, -0.45, 0.45)}


func _update_procedural_ik(delta: float, accel_x: float, _pre_vx: float) -> void:
	var speed: float = absf(velocity.x)
	var speed_ratio: float = clampf(speed / WALK_SPEED, 0.0, 1.0)
	_face_lerp = lerpf(_face_lerp, facing, 1.0 - exp(-14.0 * delta))

	var kneel_w: float = _kneel_spring.step(1.0 if is_kneeling else 0.0, delta)
	var push_w: float = _push_spring.step(1.0 if is_pushing else 0.0, delta)
	push_active_blend = push_w

	# Advance stride phase proportional to actual travel speed
	var cadence: float = 0.58 if is_pushing else 1.0
	if is_on_floor() and speed > 10.0 and kneel_w < 0.3:
		_stride_phase += delta * (speed_ratio * 6.4 + 0.8) * cadence
		var step_half: int = int(floor((_stride_phase - PI * 0.5) / PI))
		if step_half != _last_step_half:
			_last_step_half = step_half
			AudioManager.play_footstep()
			footstep_planted.emit(global_position, AudioManager.current_surface)
	elif is_on_floor():
		# Gracefully settle stride phase toward neutral stance
		_stride_phase = lerp_angle(_stride_phase, 0.0, 1.0 - exp(-5.0 * delta))

	# Pelvis bob (2x per stride, damped smoothly on stop) + breathing
	var breath: float = sin(_time * 1.45) * 1.6
	var bob: float = (sin(_stride_phase * 2.0) * 4.6) * speed_ratio if is_on_floor() else 0.0
	var target_hip_y: float = lerpf(-STAND_HIP_HEIGHT, -KNEEL_HIP_HEIGHT, kneel_w)
	target_hip_y += bob * (1.0 - kneel_w) + push_w * 8.0 + breath * 0.4
	var hip_y: float = _hip_y_spring.step(target_hip_y, delta)
	var squash: float = _squash_spring.step(0.0, delta)

	# Keep rig scale ALWAYS positive (1,1) to avoid negative-scale transform bugs!
	_rig_root.scale = Vector2(1.0 + squash * 0.06, 1.0 - squash * 0.07)
	_hip_pos = Vector2(0.0, hip_y)

	# Torso lean from velocity + acceleration + turnaround skid + push brace + kneel bow
	var lean_target: float = facing * (speed_ratio * 0.14) + clampf(accel_x * 0.00018, -0.22, 0.22)
	lean_target = lerpf(lean_target, facing * 0.44, push_w)
	lean_target = lerpf(lean_target, facing * 0.32, kneel_w)
	if not is_on_floor():
		lean_target = facing * clampf(velocity.y * 0.00035 + speed_ratio * 0.14, -0.18, 0.28)
	var torso_rot: float = _lean_spring.step(lean_target, delta)

	_torso_pivot.position = _hip_pos
	_torso_pivot.rotation = torso_rot
	_dhoti_sprite.position = _hip_pos + Vector2(0.0, 2.0)
	_dhoti_sprite.rotation = torso_rot * 0.35

	# Mirror visual sprite facing cleanly via flip_h (NOT scale.x = -1!)
	var flip: bool = facing < 0.0
	_torso_sprite.flip_h = flip
	_dhoti_sprite.flip_h = flip
	_shawl_wrap_sprite.flip_h = flip
	_shawl_wrap_sprite.position = Vector2(-facing * 2.0, -52.0 + breath * 0.4)
	_head_sprite.flip_h = flip
	_head_sprite.offset = Vector2(-facing * 4.0, -30.0)
	_crown_sprite.flip_h = flip
	_crown_sprite.position = Vector2(facing * 2.0, -39.0)

	# Head subtle counter-pitch & bow toward shrines
	var head_target: float = sin(_time * 1.45) * 0.025 + kneel_w * facing * 0.28
	if not is_on_floor():
		head_target += facing * clampf(velocity.y * 0.0003, -0.14, 0.14)
	_head_pivot.position = Vector2(facing * 2.0, -62.0 + breath * 0.5)
	_head_pivot.rotation = _head_pitch_spring.step(head_target, delta)

	# --- 2-BONE FOOT TARGETS + GROUND RAYCASTS ---
	var stride_len: float = (26.0 if not is_pushing else 18.0) * speed_ratio
	var step_h: float = 17.0 * speed_ratio

	var f_phase: float = _stride_phase
	var b_phase: float = _stride_phase + PI

	var foot_f_x: float = sin(f_phase) * stride_len * facing + (facing * 7.0 * (1.0 - speed_ratio))
	var foot_b_x: float = sin(b_phase) * stride_len * facing - (facing * 7.0 * (1.0 - speed_ratio))
	var lift_f: float = maxf(0.0, cos(f_phase)) * step_h
	var lift_b: float = maxf(0.0, cos(b_phase)) * step_h

	# Anti-jitter ground raycasts when grounded
	var target_fy: float = -lift_f
	var target_by: float = -lift_b
	if is_on_floor():
		var gf := _sample_ground_y(foot_f_x)
		var gb := _sample_ground_y(foot_b_x)
		if gf.hit and absf(gf.y - _ground_l_smooth) > 0.75:
			_ground_l_smooth = lerpf(_ground_l_smooth, gf.y, 1.0 - exp(-18.0 * delta))
			_ground_slope_l = lerpf(_ground_slope_l, gf.slope, 1.0 - exp(-14.0 * delta))
		if gb.hit and absf(gb.y - _ground_r_smooth) > 0.75:
			_ground_r_smooth = lerpf(_ground_r_smooth, gb.y, 1.0 - exp(-18.0 * delta))
			_ground_slope_r = lerpf(_ground_slope_r, gb.slope, 1.0 - exp(-14.0 * delta))
		target_fy = _ground_l_smooth - lift_f
		target_by = _ground_r_smooth - lift_b
	else:
		# Tuck legs naturally during jump/fall
		var airborne_tuck: float = clampf(1.0 - absf(velocity.y) / 650.0, 0.35, 1.0)
		foot_f_x = facing * 14.0 * airborne_tuck
		foot_b_x = -facing * 18.0 * airborne_tuck
		target_fy = -16.0 - 10.0 * airborne_tuck
		target_by = -6.0

	# Blend to kneeling pose: front foot planted forward, rear knee resting on ground
	var kneel_ff := Vector2(facing * 24.0, -3.0)
	var kneel_bf := Vector2(-facing * 26.0, -4.0)
	var foot_f := Vector2(foot_f_x, target_fy).lerp(kneel_ff, kneel_w)
	var foot_b := Vector2(foot_b_x, target_by).lerp(kneel_bf, kneel_w)

	# Human knees bend FORWARD (-facing in Godot +Y down coords)
	var hip_f: Vector2 = _hip_pos + Vector2(facing * 4.0, 2.0)
	var hip_b: Vector2 = _hip_pos + Vector2(-facing * 4.0, 2.0)
	_ik_leg_f = RigMath.solve_two_bone_ik(hip_f, foot_f, THIGH_LEN, SHIN_LEN, -facing)
	_ik_leg_b = RigMath.solve_two_bone_ik(hip_b, foot_b, THIGH_LEN, SHIN_LEN, -facing)
	_foot_angle_f = _ground_slope_l if is_on_floor() else facing * 0.25
	_foot_angle_b = _ground_slope_r if is_on_floor() else facing * 0.35

	# --- 2-BONE ARM TARGETS (COUNTER-SWING, PUSH LINTEL, OR BOW) ---
	_sh_pos_f = _torso_pivot.position + Vector2(facing * 6.0, -49.0).rotated(torso_rot)
	_sh_pos_b = _torso_pivot.position + Vector2(-facing * 6.0, -49.0).rotated(torso_rot)

	var swing_f: float = -sin(f_phase) * 20.0 * speed_ratio * facing
	var swing_b: float = -sin(b_phase) * 20.0 * speed_ratio * facing
	var hand_f := _sh_pos_f + Vector2(swing_f + facing * 6.0, 42.0 - absf(swing_f) * 0.35)
	var hand_b := _sh_pos_b + Vector2(swing_b + facing * 2.0, 43.0 - absf(swing_b) * 0.30)

	if not is_on_floor():
		hand_f = _sh_pos_f + Vector2(facing * 20.0, 26.0 + clampf(velocity.y * 0.04, -18.0, 12.0))
		hand_b = _sh_pos_b + Vector2(-facing * 18.0, 28.0 + clampf(velocity.y * 0.04, -16.0, 12.0))

	# Blend hands onto Fallen Lintel surface when pushing!
	if push_w > 0.01:
		var push_local: Vector2 = to_local(push_contact_world)
		var pf := Vector2(push_local.x, _sh_pos_f.y - 2.0)
		var pb := Vector2(push_local.x, _sh_pos_b.y + 6.0)
		hand_f = hand_f.lerp(pf, push_w)
		hand_b = hand_b.lerp(pb, push_w)

	# Blend hands softly forward when kneeling at Crown Plinth / Diya Shrine
	if kneel_w > 0.01:
		var bow_local: Vector2 = to_local(bow_target_world) if bow_target_world != Vector2.ZERO else Vector2(facing * 42.0, -34.0)
		var kf := Vector2(bow_local.x, minf(bow_local.y, -26.0))
		var kb := _sh_pos_b + Vector2(facing * 22.0, 32.0)
		hand_f = hand_f.lerp(kf, kneel_w)
		hand_b = hand_b.lerp(kb, kneel_w)

	# Human elbows bend BACKWARD (+facing in Godot +Y down coords)
	_ik_arm_f = RigMath.solve_two_bone_ik(_sh_pos_f, hand_f, UPPER_ARM_LEN, FOREARM_LEN, facing)
	_ik_arm_b = RigMath.solve_two_bone_ik(_sh_pos_b, hand_b, UPPER_ARM_LEN, FOREARM_LEN, facing)
	_update_dhoti_hem(speed_ratio, kneel_w)


func set_biome_atmosphere(rim_col: Color, haze_col: Color, haze_amt: float = 0.12) -> void:
	_biome_rim_col = rim_col
	_biome_body_col = BODY_COLOR.lerp(haze_col, clampf(haze_amt, 0.0, 0.35))
	_biome_back_col = BODY_BACK_COLOR.lerp(haze_col, clampf(haze_amt * 1.1, 0.0, 0.38))
	if _dhoti_hem_poly:
		_dhoti_hem_poly.color = _biome_body_col
	if _char_atmo_mat:
		_char_atmo_mat.set_shader_parameter("rim_color", rim_col)
		_char_atmo_mat.set_shader_parameter("haze_color", haze_col)
		_char_atmo_mat.set_shader_parameter("haze_amount", clampf(haze_amt, 0.0, 0.38))


func set_cold_breath(enabled: bool) -> void:
	if _breath_particles:
		_breath_particles.emitting = enabled


func _update_dhoti_hem(speed_ratio: float, kneel_w: float) -> void:
	if not _dhoti_hem_poly:
		return
	var wind_billow := (-12.0 * _wind_strength - velocity.x * 0.055)
	var stride_sway := sin(_stride_phase) * 9.5 * speed_ratio * facing
	var flutter := sin(_time * 4.8) * (2.6 + 3.4 * _wind_strength)
	var air_flare := 8.0 if not is_on_floor() else 0.0
	var hem_drop := lerpf(38.0, 22.0, kneel_w)
	var h := _hip_pos
	_dhoti_hem_poly.polygon = PackedVector2Array([
		h + Vector2(-12.0, 6.0),
		h + Vector2(12.0, 6.0),
		h + Vector2(15.0 + stride_sway * 0.45 + air_flare * facing, hem_drop * 0.58),
		h + Vector2(14.0 + stride_sway + wind_billow * 0.35 + flutter * 0.4, hem_drop + air_flare * 0.35),
		h + Vector2(2.0 + wind_billow * 0.55 + flutter * 0.6, hem_drop + 3.0),
		h + Vector2(-14.0 - stride_sway * 0.4 + wind_billow * 0.95 + flutter, hem_drop - 1.0 + air_flare * 0.25),
		h + Vector2(-16.0 + wind_billow * 0.45, hem_drop * 0.55),
	])
	if _breath_particles:
		_breath_particles.position = Vector2(facing * 14.0, -24.0)
		_breath_particles.direction = Vector2(facing * 0.85 - _wind_strength * 0.45, -0.38)


func _queue_limb_redraw() -> void:
	for c in _rig_root.get_children():
		if c is _LimbLayer:
			c.queue_redraw()


func _update_verlet_shawl(delta: float) -> void:
	var dt: float = minf(delta, 0.033)
	var anchor: Vector2 = _get_shawl_anchor_world()
	_shawl_pts[0] = anchor
	_shawl_prev[0] = anchor

	var wind_x: float = (-54.0 * _wind_strength) - velocity.x * 0.30
	for i in range(1, SHAWL_SEGS):
		var cur: Vector2 = _shawl_pts[i]
		var vel: Vector2 = (cur - _shawl_prev[i]) * 0.87
		_shawl_prev[i] = cur
		var wave_y: float = sin(_time * 2.9 + float(i) * 0.60) * (18.0 + 22.0 * _wind_strength)
		var wave_x: float = cos(_time * 2.0 + float(i) * 0.44) * 20.0
		var force := Vector2(wind_x + wave_x, 120.0 + wave_y)
		_shawl_pts[i] = cur + vel + force * (dt * dt)

	for _iter in range(5):
		_shawl_pts[0] = anchor
		for i in range(1, SHAWL_SEGS):
			var diff: Vector2 = _shawl_pts[i] - _shawl_pts[i - 1]
			var d: float = diff.length()
			if d > 0.001:
				var corr: Vector2 = diff * ((d - SHAWL_SEG_LEN) / d)
				if i == 1:
					_shawl_pts[i] -= corr
				else:
					_shawl_pts[i] -= corr * 0.68
					_shawl_pts[i - 1] += corr * 0.32
	_shawl_line.points = _shawl_pts


## Anti-aliased seamless capsule limb renderer with circular joint caps & warm rim highlight.
class _LimbLayer extends Node2D:
	var owner_rig: Yudhishthira
	var draw_back: bool

	func _init(p_owner: Yudhishthira, p_back: bool) -> void:
		owner_rig = p_owner
		draw_back = p_back

	func _draw() -> void:
		if not owner_rig or owner_rig._ik_leg_f.is_empty():
			return
		var col: Color = owner_rig._biome_back_col if draw_back else owner_rig._biome_body_col
		var leg_ik: Dictionary = owner_rig._ik_leg_b if draw_back else owner_rig._ik_leg_f
		var arm_ik: Dictionary = owner_rig._ik_arm_b if draw_back else owner_rig._ik_arm_f
		var hip_off: float = -owner_rig.facing * 4.0 if draw_back else owner_rig.facing * 4.0
		var hip: Vector2 = owner_rig._hip_pos + Vector2(hip_off, 2.0)
		var sh: Vector2 = owner_rig._sh_pos_b if draw_back else owner_rig._sh_pos_f
		var f_ang: float = owner_rig._foot_angle_b if draw_back else owner_rig._foot_angle_f

		# Smooth leg (thigh -> knee cap -> shin -> rounded foot)
		var thigh_pts := RigMath.build_capsule_points(hip, leg_ik.mid, 8.2, 6.2, 10)
		var shin_pts := RigMath.build_capsule_points(leg_ik.mid, leg_ik.end, 6.2, 4.4, 10)
		draw_colored_polygon(thigh_pts, col)
		draw_colored_polygon(shin_pts, col)
		draw_circle(leg_ik.mid, 6.4, col)

		var foot_dir := Vector2(owner_rig.facing, 0.0).rotated(f_ang)
		var foot_pts := RigMath.build_capsule_points(leg_ik.end - foot_dir * 2.0, leg_ik.end + foot_dir * 11.0, 4.4, 3.3, 8)
		draw_colored_polygon(foot_pts, col)

		# Smooth arm (upper arm -> elbow cap -> forearm -> rounded hand)
		var ua_pts := RigMath.build_capsule_points(sh, arm_ik.mid, 6.2, 5.0, 10)
		var fa_pts := RigMath.build_capsule_points(arm_ik.mid, arm_ik.end, 5.0, 3.8, 10)
		draw_colored_polygon(ua_pts, col)
		draw_colored_polygon(fa_pts, col)
		draw_circle(arm_ik.mid, 5.2, col)
		draw_circle(arm_ik.end, 4.1, col)

		# Subtle warm twilight rim accent on front limbs only
		if not draw_back:
			draw_line(sh + Vector2(owner_rig.facing * 4.5, 0), arm_ik.mid + Vector2(owner_rig.facing * 3.8, 0), owner_rig._biome_rim_col, 1.5, true)
			draw_line(hip + Vector2(owner_rig.facing * 6.0, 0), leg_ik.mid + Vector2(owner_rig.facing * 4.5, 0), owner_rig._biome_rim_col, 1.5, true)
