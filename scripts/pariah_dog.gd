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

var state: AIState = AIState.TITLE_SIT
var target_player: Yudhishthira = null
var facing: int = -1
var scout_target_x: float = 0.0
var follow_offset_x: float = -105.0
var is_blocked_by_lintel: bool = false

var _time: float = 0.0
var _stride_phase: float = 0.0
var _last_paw_half: int = 0
var _player_idle_timer: float = 0.0
var _sniff_timer: float = 0.0
var _whimper_cooldown: float = 0.0
var _wag_energy: float = 0.25

var _rig_root: Node2D
var _body_pivot: Node2D
var _body: Sprite2D
var _head_pivot: Node2D
var _head: Sprite2D
var _tail_pivot: Node2D
var _tail: Sprite2D
var _legs: Array[Sprite2D] = []

const TROT_SPEED := 240.0
const GALLOP_SPEED := 340.0
const GRAVITY := 1250.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 12.0

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(76, 62)
	col.shape = rect
	col.position = Vector2(0, -31)
	add_child(col)

	_build_rig()


func _build_rig() -> void:
	_rig_root = Node2D.new()
	add_child(_rig_root)

	_body_pivot = Node2D.new()
	_body_pivot.position = Vector2(0, -48)
	_rig_root.add_child(_body_pivot)

	var body_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_body.png")
	var head_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_head.png")
	var leg_tex := ArtFactory.make_lit_texture("res://assets/sprites/chars/dog_leg.png")
	var tail_tex := load("res://assets/sprites/chars/dog_tail.png") as Texture2D

	_tail_pivot = Node2D.new()
	_tail_pivot.position = Vector2(-42, -4)
	_body_pivot.add_child(_tail_pivot)
	_tail = Sprite2D.new()
	_tail.texture = tail_tex
	_tail.position = Vector2(-14, -14)
	_tail.light_mask = 1
	_tail_pivot.add_child(_tail)

	var leg_positions := [
		Vector2(-32, 8), Vector2(-22, 10),
		Vector2(20, 8), Vector2(30, 10)
	]
	for i in range(4):
		var leg := Sprite2D.new()
		leg.texture = leg_tex
		leg.position = leg_positions[i]
		leg.offset = Vector2(0, 18)
		leg.modulate = Color(0.82, 0.80, 0.84) if (i % 2 == 0) else Color.WHITE
		leg.light_mask = 1
		_body_pivot.add_child(leg)
		_legs.append(leg)

	_body = Sprite2D.new()
	_body.texture = body_tex
	_body.position = Vector2(0, -6)
	_body.light_mask = 1
	_body_pivot.add_child(_body)

	_head_pivot = Node2D.new()
	_head_pivot.position = Vector2(38, -20)
	_body_pivot.add_child(_head_pivot)
	_head = Sprite2D.new()
	_head.texture = head_tex
	_head.position = Vector2(14, -8)
	_head.light_mask = 1
	_head_pivot.add_child(_head)


func command_scout_to(target_x: float, hop_now: bool = false) -> void:
	scout_target_x = target_x
	state = AIState.LEAD_SCOUT
	if hop_now and is_on_floor():
		velocity.y = -480.0


func command_sniff_at(target_x: float) -> void:
	scout_target_x = target_x
	_sniff_timer = 2.6
	state = AIState.SNIFF_SHRINE


func release_to_follow() -> void:
	if state != AIState.TITLE_SIT:
		state = AIState.FOLLOW


func _physics_process(delta: float) -> void:
	_time += delta
	_whimper_cooldown = maxf(0.0, _whimper_cooldown - delta)

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var desired_vx := 0.0
	if target_player != null:
		var dist_to_player := target_player.global_position.x - global_position.x
		var abs_dist := absf(dist_to_player)

		# Track player stillness for emotional sit -> curl transition
		if absf(target_player.velocity.x) < 8.0 and not target_player.input_locked:
			_player_idle_timer += delta
		else:
			_player_idle_timer = 0.0
			if state == AIState.IDLE_SIT or state == AIState.IDLE_CURL:
				state = AIState.FOLLOW

		# Tail wag warmth when player pauses nearby
		var target_wag := 1.0 if (abs_dist < 130.0 and _player_idle_timer > 0.6) else 0.25
		_wag_energy = lerpf(_wag_energy, target_wag, 2.5 * delta)

		match state:
			AIState.TITLE_SIT:
				facing = -1
				desired_vx = 0.0

			AIState.FOLLOW:
				if is_blocked_by_lintel and target_player.global_position.x > global_position.x + 140.0 and target_player.global_position.x < 6880.0:
					state = AIState.BLOCKED_WHIMPER
				else:
					var goal_x := target_player.global_position.x + follow_offset_x
					var dx := goal_x - global_position.x
					if absf(dx) > 42.0:
						var spd := GALLOP_SPEED if absf(dx) > 260.0 else TROT_SPEED
						desired_vx = signf(dx) * spd
						facing = 1 if dx > 0.0 else -1
						# Auto-hop ledges when following
						if is_on_floor() and is_on_wall():
							velocity.y = -520.0
					else:
						facing = target_player.facing
						if _player_idle_timer > 3.5:
							state = AIState.IDLE_SIT

					# Elastic off-screen catch-up if player bypassed high ledge and walked far ahead
					if abs_dist > 950.0:
						global_position = Vector2(target_player.global_position.x - 260.0, target_player.global_position.y - 24.0)
						velocity = Vector2.ZERO

			AIState.LEAD_SCOUT:
				var dx := scout_target_x - global_position.x
				if absf(dx) > 24.0:
					desired_vx = signf(dx) * TROT_SPEED
					facing = 1 if dx > 0.0 else -1
					if is_on_floor() and is_on_wall():
						velocity.y = -535.0
				else:
					state = AIState.WAIT_LOOKBACK
					AudioManager.play_sfx("dog_bark_soft", -6.5, 0.96, 1.06)

			AIState.WAIT_LOOKBACK:
				desired_vx = 0.0
				facing = -1 if dist_to_player < 0.0 else 1
				if target_player.global_position.x >= global_position.x - 60.0:
					state = AIState.FOLLOW

			AIState.SNIFF_SHRINE:
				var dx := scout_target_x - global_position.x
				if absf(dx) > 22.0:
					desired_vx = signf(dx) * (TROT_SPEED * 0.85)
					facing = 1 if dx > 0.0 else -1
				else:
					desired_vx = 0.0
					_sniff_timer -= delta
					if _sniff_timer <= 0.0:
						state = AIState.FOLLOW

			AIState.IDLE_SIT:
				desired_vx = 0.0
				if _player_idle_timer > 6.2:
					state = AIState.IDLE_CURL

			AIState.IDLE_CURL:
				desired_vx = 0.0

			AIState.BLOCKED_WHIMPER:
				desired_vx = 0.0
				facing = 1
				if _whimper_cooldown <= 0.0:
					AudioManager.play_sfx("dog_whimper_far", -8.0, 0.95, 1.05)
					_whimper_cooldown = 4.5
				if not is_blocked_by_lintel or target_player.global_position.x > 6900.0:
					is_blocked_by_lintel = false
					state = AIState.FOLLOW

	velocity.x = move_toward(velocity.x, desired_vx, 900.0 * delta)
	move_and_slide()

	_rig_root.scale.x = lerpf(_rig_root.scale.x, float(facing), 1.0 - exp(-14.0 * delta))
	_animate_dog(delta)


func _animate_dog(delta: float) -> void:
	var smooth := 1.0 - exp(-10.0 * delta)
	var spd := absf(velocity.x)

	# Tail wag always gently alive
	var wag_freq := lerpf(2.0, 7.2, _wag_energy)
	var wag_amp := deg_to_rad(lerpf(6.0, 22.0, _wag_energy))
	_tail_pivot.rotation = sin(_time * wag_freq) * wag_amp

	if state == AIState.TITLE_SIT or state == AIState.IDLE_SIT:
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -34.0 + sin(_time * 1.6) * 1.2, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(-24.0), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(20.0 + sin(_time * 0.9) * 4.0), smooth)
		for i in range(4):
			_legs[i].rotation = lerpf(_legs[i].rotation, deg_to_rad(45.0 if i < 2 else 18.0), smooth)
		return

	if state == AIState.IDLE_CURL:
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -20.0 + sin(_time * 1.2) * 1.0, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(4.0), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(28.0), smooth)
		for i in range(4):
			_legs[i].rotation = lerpf(_legs[i].rotation, deg_to_rad(72.0), smooth)
		return

	if state == AIState.SNIFF_SHRINE and spd < 12.0:
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -44.0, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(10.0), smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, deg_to_rad(26.0 + sin(_time * 12.0) * 6.0), smooth)
		return

	if not is_on_floor():
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -50.0, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, deg_to_rad(-14.0 if velocity.y < 0.0 else 12.0), smooth)
		_legs[0].rotation = lerpf(_legs[0].rotation, 0.55, smooth)
		_legs[1].rotation = lerpf(_legs[1].rotation, 0.45, smooth)
		_legs[2].rotation = lerpf(_legs[2].rotation, -0.55, smooth)
		_legs[3].rotation = lerpf(_legs[3].rotation, -0.45, smooth)
		return

	if spd > 18.0:
		_stride_phase += delta * (7.5 + (spd / TROT_SPEED) * 4.0)
		var paw_half := int(floor(_stride_phase / PI))
		if paw_half != _last_paw_half:
			_last_paw_half = paw_half
			AudioManager.play_dog_paw()

		var s := sin(_stride_phase)
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -48.0 - absf(cos(_stride_phase)) * 5.0, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, s * 0.06, smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, -s * 0.05, smooth)
		_legs[0].rotation = s * 0.52
		_legs[1].rotation = -s * 0.52
		_legs[2].rotation = -s * 0.52
		_legs[3].rotation = s * 0.52
	else:
		_body_pivot.position.y = lerpf(_body_pivot.position.y, -48.0 + sin(_time * 1.8) * 1.1, smooth)
		_body_pivot.rotation = lerpf(_body_pivot.rotation, 0.0, smooth)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, sin(_time * 1.1) * 0.06, smooth)
		for i in range(4):
			_legs[i].rotation = lerpf(_legs[i].rotation, 0.0, smooth)
