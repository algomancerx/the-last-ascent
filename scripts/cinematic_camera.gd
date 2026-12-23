class_name CinematicCamera
extends Camera2D

var follow_target: Yudhishthira = null
var title_mode: bool = true
var title_anchor: Vector2 = Vector2(960, 560)

var _target_zoom: float = 0.88
var _beat_offset: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _idle_weight: float = 0.0
var _zoom_tween: Tween
var _trauma: float = 0.0
var _shake_decay: float = 1.85
var _anchor_y: float = 560.0
var _anchor_initialized: bool = false
var _noise: FastNoiseLite

const VERT_DEADZONE := 105.0


func _ready() -> void:
	enabled = true
	ignore_rotation = false
	zoom = Vector2(_target_zoom, _target_zoom)
	global_position = title_anchor
	limit_left = 0
	limit_right = 11400
	limit_top = 0
	limit_bottom = 1120
	_noise = FastNoiseLite.new()
	_noise.seed = 407
	_noise.frequency = 0.045


func add_shake(amount: float) -> void:
	if SettingsManager.reduce_motion:
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _aspect_zoom_scale() -> float:
	var vp := get_viewport().get_visible_rect().size
	if vp.y <= 0.0:
		return 1.0
	var aspect := vp.x / vp.y
	# On 4:3 tablets (1.33), zoom out slightly so horizontal look-ahead stays readable
	if aspect < 1.65:
		return clampf(aspect / 1.777, 0.78, 1.0)
	return 1.0


func transition_to_gameplay(duration: float = 2.1) -> void:
	title_mode = false
	_anchor_initialized = false
	set_story_zoom(1.10, Vector2(0, -135), duration)


func return_to_title(duration: float = 1.6) -> void:
	title_mode = true
	set_story_zoom(0.88, Vector2.ZERO, duration)


func set_story_zoom(new_zoom: float, offset_bias: Vector2 = Vector2(0, -135), duration: float = 1.8) -> void:
	var adj_zoom := new_zoom * _aspect_zoom_scale()
	if absf(adj_zoom - _target_zoom) < 0.01 and offset_bias.distance_to(_beat_offset) < 4.0:
		return
	_target_zoom = adj_zoom
	_beat_offset = offset_bias
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_property(self, "zoom", Vector2(adj_zoom, adj_zoom), duration)


func _process(delta: float) -> void:
	_time += delta
	var smooth := 1.0 - exp(-2.8 * delta)
	var rec_smooth := 1.0 - exp(-12.0 * delta)

	if _trauma > 0.0 and not SettingsManager.reduce_motion:
		_trauma = maxf(0.0, _trauma - _shake_decay * delta)
		var mag := _trauma * _trauma
		var t_ms := _time * 420.0
		offset = Vector2(
			_noise.get_noise_2d(t_ms, 13.0) * 26.0 * mag,
			_noise.get_noise_2d(13.0, t_ms) * 18.0 * mag
		)
		rotation = _noise.get_noise_2d(t_ms * 0.7, 97.0) * 0.022 * mag
	else:
		offset = offset.lerp(Vector2.ZERO, rec_smooth)
		rotation = lerpf(rotation, 0.0, rec_smooth)

	if title_mode or follow_target == null:
		var drift := Vector2(sin(_time * 0.25) * 6.0, cos(_time * 0.18) * 4.0)
		global_position = global_position.lerp(title_anchor + drift, smooth)
		return

	var target_pos := follow_target.global_position
	if not _anchor_initialized:
		_anchor_y = target_pos.y
		_anchor_initialized = true
	elif follow_target.is_on_floor():
		# Smoothly anchor vertical camera to grounded floor level (eliminates jump-horizon yank)
		_anchor_y = lerpf(_anchor_y, target_pos.y, 1.0 - exp(-5.5 * delta))
	else:
		# Only follow vertically mid-air if player leaves the vertical deadzone band
		var dy := target_pos.y - _anchor_y
		if dy < -VERT_DEADZONE:
			_anchor_y = lerpf(_anchor_y, target_pos.y + VERT_DEADZONE, 1.0 - exp(-7.0 * delta))
		elif dy > VERT_DEADZONE * 0.75:
			_anchor_y = lerpf(_anchor_y, target_pos.y - VERT_DEADZONE * 0.75, 1.0 - exp(-8.5 * delta))

	var is_still := absf(follow_target.velocity.x) < 10.0
	_idle_weight = move_toward(_idle_weight, 1.0 if is_still else 0.0, delta * 0.5)
	var look_ahead := float(follow_target.facing) * (145.0 if not is_still else 85.0)
	var idle_drift := Vector2(sin(_time * 0.27) * 5.5, cos(_time * 0.19) * 3.5) * _idle_weight
	var desired := Vector2(target_pos.x + look_ahead, _anchor_y) + _beat_offset + idle_drift

	global_position = global_position.lerp(desired, smooth)
