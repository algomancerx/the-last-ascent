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


func _ready() -> void:
	enabled = true
	zoom = Vector2(_target_zoom, _target_zoom)
	global_position = title_anchor
	drag_vertical_enabled = true
	drag_top_margin = 0.26
	drag_bottom_margin = 0.22
	limit_left = 0
	limit_right = 11400
	limit_top = 0
	limit_bottom = 1120


func transition_to_gameplay(duration: float = 2.1) -> void:
	title_mode = false
	set_story_zoom(1.10, Vector2(0, -135), duration)


func return_to_title(duration: float = 1.6) -> void:
	title_mode = true
	set_story_zoom(0.88, Vector2.ZERO, duration)


func set_story_zoom(new_zoom: float, offset_bias: Vector2 = Vector2(0, -135), duration: float = 1.8) -> void:
	_target_zoom = new_zoom
	_beat_offset = offset_bias
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_property(self, "zoom", Vector2(new_zoom, new_zoom), duration)


func _process(delta: float) -> void:
	_time += delta
	var smooth := 1.0 - exp(-2.8 * delta)

	if title_mode or follow_target == null:
		var drift := Vector2(sin(_time * 0.25) * 6.0, cos(_time * 0.18) * 4.0)
		global_position = global_position.lerp(title_anchor + drift, smooth)
		return

	var is_still := absf(follow_target.velocity.x) < 10.0
	_idle_weight = move_toward(_idle_weight, 1.0 if is_still else 0.0, delta * 0.5)
	var look_ahead := float(follow_target.facing) * (135.0 if not is_still else 85.0)
	var idle_drift := Vector2(sin(_time * 0.27) * 5.5, cos(_time * 0.19) * 3.5) * _idle_weight
	var desired := follow_target.global_position + Vector2(look_ahead, 0.0) + _beat_offset + idle_drift

	global_position = global_position.lerp(desired, smooth)
