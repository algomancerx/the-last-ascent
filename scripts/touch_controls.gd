class_name TouchControls
extends CanvasLayer

signal jump_requested
signal interact_requested

var enabled: bool = false
var interact_available: bool = false:
	set(val):
		interact_available = val
		if _interact_ring:
			_interact_ring.visible = enabled and interact_available
		if not val and interact_held:
			_release_interact()
var move_axis: float = 0.0
var jump_held: bool = false
var interact_held: bool = false

var _move_touch_id: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _action_touch_id: int = -1
var _action_origin: Vector2 = Vector2.ZERO
var _interact_touch_id: int = -1

var _thumb_ring: Control
var _interact_ring: Control
const DRAG_DEADZONE: float = 10.0
const DRAG_MAX_RADIUS: float = 72.0
const LEFT_ZONE_RATIO := 0.52
const INTERACT_HIT_RADIUS := 82.0


func _ready() -> void:
	layer = 40
	_thumb_ring = _ThumbRingVisual.new()
	_thumb_ring.visible = false
	_thumb_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_thumb_ring)

	_interact_ring = _InteractRingVisual.new()
	_interact_ring.visible = false
	_interact_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_interact_ring)
	get_viewport().size_changed.connect(_position_interact_ring)
	if not SettingsManager.settings_changed.is_connected(_position_interact_ring):
		SettingsManager.settings_changed.connect(_position_interact_ring)
	_position_interact_ring()


func _position_interact_ring() -> void:
	if not _interact_ring:
		return
	var vp := get_viewport().get_visible_rect().size
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	var pad_r := 32.0
	var pad_l := 32.0
	var pad_b := 32.0
	if win.x > 0 and win.y > 0:
		var sx := vp.x / float(win.x)
		var sy := vp.y / float(win.y)
		pad_l = maxf(32.0, float(safe.position.x) * sx)
		pad_r = maxf(32.0, float(win.x - (safe.position.x + safe.size.x)) * sx)
		pad_b = maxf(32.0, float(win.y - (safe.position.y + safe.size.y)) * sy)
	if SettingsManager.left_handed:
		_interact_ring.position = Vector2(pad_l + 115.0, vp.y - pad_b - 125.0)
	else:
		_interact_ring.position = Vector2(vp.x - pad_r - 115.0, vp.y - pad_b - 125.0)


func _release_interact() -> void:
	_interact_touch_id = -1
	if interact_held:
		interact_held = false
		Input.action_release("interact")
	if _interact_ring:
		_interact_ring.set("pressed_visual", false)


func _is_move_side(pos_x: float, vp_w: float) -> bool:
	if SettingsManager.left_handed:
		return pos_x >= vp_w * (1.0 - LEFT_ZONE_RATIO)
	return pos_x < vp_w * LEFT_ZONE_RATIO


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		_reset_touches()
		return

	var vp_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			# Dedicated hit-tested interact ring: never hijacks Jump across the rest of the action half!
			if interact_available and _interact_touch_id == -1 and _interact_ring and event.position.distance_to(_interact_ring.position) <= INTERACT_HIT_RADIUS:
				_interact_touch_id = event.index
				interact_held = true
				Input.action_press("interact")
				_interact_ring.set("pressed_visual", true)
				SettingsManager.trigger_haptic(14)
				interact_requested.emit()
				return

			if _is_move_side(event.position.x, vp_size.x) and _move_touch_id == -1:
				_move_touch_id = event.index
				_move_origin = event.position
				move_axis = 0.0
				_update_ring(true, event.position, Vector2.ZERO)
			elif not _is_move_side(event.position.x, vp_size.x) and _action_touch_id == -1:
				_action_touch_id = event.index
				_action_origin = event.position
				jump_held = true
				SettingsManager.trigger_haptic(10)
				jump_requested.emit()
		else:
			if event.index == _interact_touch_id:
				_release_interact()
			elif event.index == _move_touch_id:
				_move_touch_id = -1
				move_axis = 0.0
				_update_ring(false, Vector2.ZERO, Vector2.ZERO)
			elif event.index == _action_touch_id:
				_action_touch_id = -1
				jump_held = false

	elif event is InputEventScreenDrag:
		if event.index == _move_touch_id:
			var dx: float = event.position.x - _move_origin.x
			var adx: float = absf(dx)
			if adx > DRAG_DEADZONE:
				var norm: float = clampf((adx - DRAG_DEADZONE) / (DRAG_MAX_RADIUS - DRAG_DEADZONE), 0.0, 1.0)
				move_axis = signf(dx) * norm
			else:
				move_axis = 0.0
			# Floating anchor follows if thumb drags past radius for instant turnaround
			if adx > DRAG_MAX_RADIUS:
				_move_origin.x = event.position.x - signf(dx) * DRAG_MAX_RADIUS
			_update_ring(true, _move_origin, Vector2(clampf(event.position.x - _move_origin.x, -60.0, 60.0), 0.0))
		elif event.index == _action_touch_id:
			if _action_origin.y - event.position.y > 46.0 and not jump_held:
				jump_held = true
				jump_requested.emit()


func _update_ring(show_ring: bool, origin: Vector2, knob_offset: Vector2) -> void:
	_thumb_ring.visible = show_ring and SettingsManager.touch_hints_enabled
	if _thumb_ring.visible:
		_thumb_ring.position = origin
		_thumb_ring.set("knob_offset", knob_offset)
		_thumb_ring.queue_redraw()


func _reset_touches() -> void:
	_move_touch_id = -1
	_action_touch_id = -1
	move_axis = 0.0
	jump_held = false
	_release_interact()
	if _thumb_ring:
		_thumb_ring.visible = false
	if _interact_ring:
		_interact_ring.visible = false


class _ThumbRingVisual extends Control:
	var knob_offset: Vector2 = Vector2.ZERO

	func _draw() -> void:
		draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 36, Color(0.96, 0.90, 0.83, 0.24), 2.0, true)
		draw_circle(knob_offset, 14.0, Color(0.96, 0.90, 0.83, 0.36))


class _InteractRingVisual extends Control:
	var _t: float = 0.0
	var pressed_visual: bool = false

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var pulse := 0.52 + 0.35 * sin(_t * 3.2)
		var r := (36.0 if pressed_visual else 42.0) + sin(_t * 3.2) * 4.5
		var col := Color(1.0, 0.84, 0.45, 0.95) if pressed_visual else Color(0.95, 0.72, 0.30, pulse)
		draw_circle(Vector2.ZERO, r, Color(0.06, 0.05, 0.09, 0.36))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, col, 3.0 if pressed_visual else 2.5, true)
		draw_circle(Vector2.ZERO, 12.0 if pressed_visual else 9.0, Color(col.r, col.g, col.b, col.a * 0.9))
