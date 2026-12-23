class_name Yudhishthira
extends CharacterBody2D

const WALK_SPEED := 215.0
const GROUND_ACCEL := 760.0
const GROUND_DECEL := 580.0
const AIR_ACCEL := 420.0
const JUMP_VELOCITY := -555.0
const GRAVITY_UP := 1120.0
const GRAVITY_FALL := 1480.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12

var input_locked: bool = true
var facing: int = 1
var wearing_crown: bool = true
var anim_override: String = ""  # "", "kneel", "push"

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _last_vy: float = 0.0
var _stride_phase: float = 0.0
var _last_step_half: int = 0
var _time: float = 0.0
var _wind_strength: float = 1.0

# External mobile touch inputs injected by TouchControls
var touch_move_x: float = 0.0
var _touch_jump_queued: bool = false

# Visual rig nodes
var _rig_root: Node2D
var _body_pivot: Node2D
var _torso: Sprite2D
var _shawl_wrap: Sprite2D
var _dhoti: Sprite2D
var _head_pivot: Node2D
var _head: Sprite2D
var _crown_sprite: Sprite2D
var _arm_back: Sprite2D
var _arm_front: Sprite2D
var _leg_back: Sprite2D
var _leg_front: Sprite2D
var _dust_particles: CPUParticles2D

# 10-segment Verlet physics Line2D vermilion-saffron shawl
var _shawl_line: Line2D
var _shawl_pts: PackedVector2Array = PackedVector2Array()
var _shawl_prev: PackedVector2Array = PackedVector2Array()
const SHAWL_SEGS := 10
const SHAWL_SEG_LEN := 13.0

signal stepped(world_pos: Vector2)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 12.0

	var col := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 22.0
	cap.height = 176.0
	col.shape = cap
	col.position = Vector2(0, -88)
	add_child(col)

	_build_visual_rig()
	_build_shawl_physics()
	_build_dust_particles()


func _build_visual_rig() -> void:
	_rig_root = Node2D.new()
	add_child(_rig_root)

	_body_pivot = Node2D.new()
	_body_pivot.position = Vector2(0, -88)
	_rig_root.add_child(_body_pivot)

	var unshaded_mat := CanvasItemMaterial.new()
	unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	var leg_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_leg.png")
	var dhoti_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_dhoti.png")
	var torso_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_torso.png")
	var wrap_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_shawl_wrap.png")
	var arm_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_arm.png")
	var head_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/yudhi_head.png")
	var crown_tex := ArtFactory.make_lit_texture("res://assets/sprites/props/prop_crown_gold.png")

	_leg_back = _make_part(leg_tex, Vector2(-6, 16), Vector2(0, 32), Color(0.82, 0.80, 0.85))
	_body_pivot.add_child(_leg_back)

	_leg_front = _make_part(leg_tex, Vector2(6, 16), Vector2(0, 32), Color.WHITE)
	_body_pivot.add_child(_leg_front)

	_arm_back = _make_part(arm_tex, Vector2(-8, -48), Vector2(0, 26), Color(0.82, 0.80, 0.85))
	_body_pivot.add_child(_arm_back)

	_dhoti = _make_part(dhoti_tex, Vector2(0, -4), Vector2(0, 24), Color.WHITE)
	_body_pivot.add_child(_dhoti)

	_torso = _make_part(torso_tex, Vector2(0, -34), Vector2(0, -6), Color.WHITE)
	_body_pivot.add_child(_torso)

	# Keep vermilion-saffron shoulder wrap luminous as visual focal anchor against twilight
	_shawl_wrap = _make_part(wrap_tex, Vector2(-2, -46), Vector2(0, 6), Color(0.95, 0.90, 0.88))
	_shawl_wrap.material = unshaded_mat
	_body_pivot.add_child(_shawl_wrap)

	_head_pivot = Node2D.new()
	_head_pivot.position = Vector2(2, -74)
	_body_pivot.add_child(_head_pivot)

	_head = _make_part(head_tex, Vector2(0, -18), Vector2(0, 0), Color.WHITE)
	_head_pivot.add_child(_head)

	_crown_sprite = _make_part(crown_tex, Vector2(4, -44), Vector2(0, 0), Color.WHITE)
	_crown_sprite.scale = Vector2(0.68, 0.68)
	_crown_sprite.material = unshaded_mat
	_crown_sprite.visible = wearing_crown
	_head_pivot.add_child(_crown_sprite)

	_arm_front = _make_part(arm_tex, Vector2(4, -48), Vector2(0, 26), Color.WHITE)
	_body_pivot.add_child(_arm_front)


func _make_part(tex: Texture2D, pos: Vector2, offset: Vector2, mod: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.offset = offset
	s.modulate = mod
	s.light_mask = 1
	return s


func _build_shawl_physics() -> void:
	_shawl_line = Line2D.new()
	_shawl_line.top_level = true
	_shawl_line.z_index = 2
	_shawl_line.width = 14.0
	var unshaded_mat := CanvasItemMaterial.new()
	unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_shawl_line.material = unshaded_mat

	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.45, 0.78))
	curve.add_point(Vector2(1.0, 0.24))
	_shawl_line.width_curve = curve
	_shawl_line.default_color = Color(0.851, 0.306, 0.157, 0.96)  # #D94E28 vermilion-saffron
	_shawl_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_shawl_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_shawl_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_shawl_line.antialiased = true
	add_child(_shawl_line)

	_shawl_pts.resize(SHAWL_SEGS)
	_shawl_prev.resize(SHAWL_SEGS)
	reset_shawl()


func reset_shawl() -> void:
	var anchor := _get_shawl_anchor_world()
	for i in range(SHAWL_SEGS):
		var p := anchor + Vector2(-facing * i * SHAWL_SEG_LEN, i * 2.5)
		_shawl_pts[i] = p
		_shawl_prev[i] = p
	_shawl_line.points = _shawl_pts


func _get_shawl_anchor_world() -> Vector2:
	return global_position + Vector2(-facing * 10.0, -138.0 + (_body_pivot.position.y + 88.0))


func _build_dust_particles() -> void:
	_dust_particles = CPUParticles2D.new()
	_dust_particles.position = Vector2(0, -4)
	_dust_particles.emitting = false
	_dust_particles.one_shot = true
	_dust_particles.amount = 7
	_dust_particles.lifetime = 0.55
	_dust_particles.explosiveness = 0.85
	_dust_particles.texture = load("res://assets/sprites/fx/fx_ember_soft.png")
	_dust_particles.direction = Vector2(-1, -0.5)
	_dust_particles.spread = 55.0
	_dust_particles.initial_velocity_min = 24.0
	_dust_particles.initial_velocity_max = 62.0
	_dust_particles.gravity = Vector2(0, -18)
	_dust_particles.scale_amount_min = 0.14
	_dust_particles.scale_amount_max = 0.30
	_dust_particles.color = Color(0.84, 0.65, 0.50, 0.38)
	add_child(_dust_particles)


func queue_touch_jump() -> void:
	_touch_jump_queued = true


func set_wearing_crown(val: bool) -> void:
	wearing_crown = val
	if _crown_sprite:
		_crown_sprite.visible = val


func set_wind_strength(val: float) -> void:
	_wind_strength = val


func _physics_process(delta: float) -> void:
	_time += delta

	var move_input := 0.0
	if not input_locked:
		var kb := Input.get_axis("move_left", "move_right")
		move_input = kb if absf(kb) > 0.05 else touch_move_x
		if Input.is_action_just_pressed("jump") or _touch_jump_queued:
			_jump_buffer_timer = JUMP_BUFFER
			_touch_jump_queued = false
	else:
		_touch_jump_queued = false

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var target_vx := move_input * WALK_SPEED
	if is_on_floor():
		var accel := GROUND_ACCEL if absf(target_vx) > 4.0 else GROUND_DECEL
		velocity.x = move_toward(velocity.x, target_vx, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, target_vx, AIR_ACCEL * delta)

	if absf(move_input) > 0.12:
		facing = 1 if move_input > 0.0 else -1

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not input_locked:
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		AudioManager.play_sfx("jump_cloth", -6.0, 0.94, 1.06)
		_emit_dust(0.75)

	if not is_on_floor():
		var g := GRAVITY_UP if velocity.y < 0.0 else GRAVITY_FALL
		velocity.y += g * delta

	_last_vy = velocity.y
	move_and_slide()

	if not _was_on_floor and is_on_floor() and _last_vy > 180.0:
		AudioManager.play_sfx("land_stone", clampf(lerpf(-10.0, -3.0, _last_vy / 700.0), -12.0, -2.0), 0.92, 1.08)
		SettingsManager.trigger_haptic(18)
		_emit_dust(1.15)
		var tw := create_tween()
		_rig_root.scale = Vector2(1.12 * facing, 0.88)
		tw.tween_property(_rig_root, "scale", Vector2(float(facing), 1.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_rig_root.scale.x = lerpf(_rig_root.scale.x, float(facing), 1.0 - exp(-18.0 * delta))
		_rig_root.scale.y = lerpf(_rig_root.scale.y, 1.0, 1.0 - exp(-14.0 * delta))

	_was_on_floor = is_on_floor()
	_animate_rig(delta)
	_update_shawl(delta)


func _animate_rig(delta: float) -> void:
	var speed_ratio := clampf(absf(velocity.x) / WALK_SPEED, 0.0, 1.0)
	var smooth := 1.0 - exp(-10.0 * delta)

	if anim_override == "kneel":
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -58.0, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(14.0), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(18.0), smooth)
		_arm_front.rotation = lerpf(_arm_front.rotation, deg_to_rad(-42.0), smooth)
		_arm_back.rotation = lerpf(_arm_back.rotation, deg_to_rad(-28.0), smooth)
		_leg_front.rotation = lerpf(_leg_front.rotation, deg_to_rad(-34.0), smooth)
		_leg_back.rotation = lerpf(_leg_back.rotation, deg_to_rad(46.0), smooth)
		return

	if anim_override == "push":
		var push_bob := sin(_time * 6.5) * 3.0
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -84.0 + push_bob, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(16.0), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(6.0), smooth)
		_arm_front.rotation = lerpf(_arm_front.rotation, deg_to_rad(-72.0), smooth)
		_arm_back.rotation = lerpf(_arm_back.rotation, deg_to_rad(-58.0), smooth)
		_leg_front.rotation = lerpf(_leg_front.rotation, deg_to_rad(-18.0 + sin(_time * 6.5) * 14.0), smooth)
		_leg_back.rotation = lerpf(_leg_back.rotation, deg_to_rad(26.0 - sin(_time * 6.5) * 14.0), smooth)
		return

	if not is_on_floor():
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -92.0, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(6.0 if velocity.y < 0.0 else -4.0), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(-4.0 if velocity.y < 0.0 else 8.0), smooth)
		_leg_front.rotation = lerpf(_leg_front.rotation, deg_to_rad(-24.0), smooth)
		_leg_back.rotation = lerpf(_leg_back.rotation, deg_to_rad(22.0), smooth)
		_arm_front.rotation = lerpf(_arm_front.rotation, deg_to_rad(-26.0), smooth)
		_arm_back.rotation = lerpf(_arm_back.rotation, deg_to_rad(18.0), smooth)
		return

	if speed_ratio > 0.08:
		_stride_phase += delta * (4.6 + speed_ratio * 2.4)
		var step_half := int(floor(_stride_phase / PI))
		if step_half != _last_step_half:
			_last_step_half = step_half
			AudioManager.play_footstep()
			_emit_dust(0.45)
			stepped.emit(global_position)

		var swing := sin(_stride_phase) * speed_ratio
		var bob := absf(cos(_stride_phase)) * 4.5 * speed_ratio
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -88.0 - bob, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(5.5 * speed_ratio), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(-2.5 * speed_ratio + sin(_stride_phase * 2.0) * 1.6), smooth)
		_leg_front.rotation = lerpf(_leg_front.rotation, swing * 0.46, 0.35)
		_leg_back.rotation = lerpf(_leg_back.rotation, -swing * 0.46, 0.35)
		_arm_front.rotation = lerpf(_arm_front.rotation, -swing * 0.34, 0.35)
		_arm_back.rotation = lerpf(_arm_back.rotation, swing * 0.30, 0.35)
	else:
		var breath := sin(_time * 1.45) * 1.6
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -88.0 + breath, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, 0.0, smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, sin(_time * 0.7) * 0.03, smooth)
		_leg_front.rotation = lerpf(_leg_front.rotation, 0.04, smooth)
		_leg_back.rotation = lerpf(_leg_back.rotation, -0.04, smooth)
		_arm_front.rotation = lerpf(_arm_front.rotation, 0.05 + breath * 0.015, smooth)
		_arm_back.rotation = lerpf(_arm_back.rotation, -0.05 - breath * 0.015, smooth)


func _update_shawl(delta: float) -> void:
	var anchor := _get_shawl_anchor_world()
	_shawl_pts[0] = anchor
	_shawl_prev[0] = anchor

	var wind_x := (-48.0 * _wind_strength) - velocity.x * 0.28
	for i in range(1, SHAWL_SEGS):
		var cur := _shawl_pts[i]
		var vel := (cur - _shawl_prev[i]) * 0.87
		_shawl_prev[i] = cur
		var wave_y := sin(_time * 2.8 + float(i) * 0.62) * (16.0 + 18.0 * _wind_strength)
		var wave_x := cos(_time * 1.9 + float(i) * 0.45) * 18.0
		var force := Vector2(wind_x + wave_x, 115.0 + wave_y)
		_shawl_pts[i] = cur + vel + force * delta * delta * 18.0

	for _pass in range(3):
		_shawl_pts[0] = anchor
		for i in range(1, SHAWL_SEGS):
			var diff := _shawl_pts[i] - _shawl_pts[i - 1]
			var d := diff.length()
			if d > 0.001:
				var corr := diff * ((d - SHAWL_SEG_LEN) / d)
				if i == 1:
					_shawl_pts[i] -= corr
				else:
					_shawl_pts[i - 1] += corr * 0.35
					_shawl_pts[i] -= corr * 0.65

	_shawl_line.points = _shawl_pts


func _emit_dust(strength: float) -> void:
	_dust_particles.direction = Vector2(-facing * 0.9, -0.45)
	_dust_particles.initial_velocity_max = 58.0 * strength
	_dust_particles.restart()
	_dust_particles.emitting = true
