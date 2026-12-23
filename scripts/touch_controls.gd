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
var move_axis: float = 0.0

var _move_touch_id: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _action_touch_id: int = -1
var _action_origin: Vector2 = Vector2.ZERO

var _thumb_ring: Control
var _interact_ring: Control
const DRAG_DEADZONE: float = 10.0
const DRAG_MAX_RADIUS: float = 72.0
const LEFT_ZONE_RATIO := 0.52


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
	_position_interact_ring()


func _position_interact_ring() -> void:
	if not _interact_ring:
		return
	var vp := get_viewport().get_visible_rect().size
	_interact_ring.position = Vector2(vp.x - 145.0, vp.y - 145.0)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		_reset_touches()
		return

	var vp_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < vp_size.x * LEFT_ZONE_RATIO and _move_touch_id == -1:
				_move_touch_id = event.index
				_move_origin = event.position
				move_axis = 0.0
				_update_ring(true, event.position, Vector2.ZERO)
			elif event.position.x >= vp_size.x * LEFT_ZONE_RATIO and _action_touch_id == -1:
				_action_touch_id = event.index
				_action_origin = event.position
				if interact_available:
					interact_requested.emit()
				else:
					jump_requested.emit()
		else:
			if event.index == _move_touch_id:
				_move_touch_id = -1
				move_axis = 0.0
				_update_ring(false, Vector2.ZERO, Vector2.ZERO)
			elif event.index == _action_touch_id:
				_action_touch_id = -1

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
			if _action_origin.y - event.position.y > 42.0:
				_action_touch_id = -1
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

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var pulse := 0.50 + 0.35 * sin(_t * 3.2)
		var r := 40.0 + sin(_t * 3.2) * 5.0
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(0.95, 0.72, 0.30, pulse), 2.5, true)
		draw_circle(Vector2.ZERO, 10.0, Color(0.95, 0.72, 0.30, pulse * 0.85))
