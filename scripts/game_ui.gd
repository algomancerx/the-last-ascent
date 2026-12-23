class_name GameUI
extends CanvasLayer

signal begin_pressed
signal continue_pressed
signal resume_pressed
signal restart_pressed
signal return_to_title_pressed

var _root: Control
var _title_panel: Control
var _continue_btn: Button
var _pause_btn: Button
var _pause_panel: Control
var _settings_panel: Control
var _complete_panel: Control
var _complete_sub: Label
var _complete_icons: Label

var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _haptics_check: CheckButton
var _hints_check: CheckButton
var _settings_return_target: Control = null


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_title_overlay()
	_build_pause_button()
	_build_pause_overlay()
	_build_settings_overlay()
	_build_complete_overlay()

	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	show_title()


func _apply_safe_area() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var win_size := DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0:
		return
	var vp := get_viewport().get_visible_rect().size
	var scale_x := vp.x / float(win_size.x)
	var scale_y := vp.y / float(win_size.y)
	var pad_left := maxf(24.0, float(safe.position.x) * scale_x)
	var pad_top := maxf(20.0, float(safe.position.y) * scale_y)
	var pad_right := maxf(24.0, float(win_size.x - (safe.position.x + safe.size.x)) * scale_x)
	if _pause_btn:
		_pause_btn.offset_right = -pad_right - 12.0
		_pause_btn.offset_top = pad_top + 12.0
	if _title_panel:
		_title_panel.offset_right = -pad_right - 48.0
		_title_panel.offset_top = pad_top + 40.0
		_title_panel.offset_left = pad_left


func _make_minimal_button(text_str: String, font_sz: int = 28) -> Button:
	var btn := Button.new()
	btn.text = text_str
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.92))
	btn.add_theme_color_override("font_hover_color", Color(0.95, 0.72, 0.30, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.85, 0.31, 0.16, 1.0))
	btn.custom_minimum_size = Vector2(260, 56)
	btn.pressed.connect(func(): AudioManager.play_sfx("ui_tick", -6.0, 0.96, 1.04))
	return btn


func _build_title_overlay() -> void:
	_title_panel = Control.new()
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	vbox.offset_left = -760
	vbox.offset_right = -96
	vbox.offset_top = 110
	vbox.offset_bottom = 580
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	_title_panel.add_child(vbox)

	var title := Label.new()
	title.text = "T H E   L A S T   A S C E N T"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.96))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "महाप्रस्थान  •  CHAPTER I : HASTINAPURA"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.90, 0.64, 0.36, 0.88))
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 34)
	vbox.add_child(spacer)

	_continue_btn = _make_minimal_button("CONTINUE", 30)
	_continue_btn.pressed.connect(func(): continue_pressed.emit())
	vbox.add_child(_continue_btn)

	var begin_btn := _make_minimal_button("BEGIN", 30)
	begin_btn.pressed.connect(func(): begin_pressed.emit())
	vbox.add_child(begin_btn)

	var settings_btn := _make_minimal_button("SETTINGS", 26)
	settings_btn.pressed.connect(func(): _open_settings(_title_panel))
	vbox.add_child(settings_btn)


func _build_pause_button() -> void:
	_pause_btn = Button.new()
	_pause_btn.text = "||"
	_pause_btn.flat = true
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_btn.offset_left = -92
	_pause_btn.offset_right = -28
	_pause_btn.offset_top = 24
	_pause_btn.offset_bottom = 88
	_pause_btn.add_theme_font_size_override("font_size", 28)
	_pause_btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.48))
	_pause_btn.add_theme_color_override("font_hover_color", Color(0.96, 0.90, 0.83, 0.95))
	_pause_btn.visible = false
	_pause_btn.pressed.connect(show_pause)
	_root.add_child(_pause_btn)


func _make_modal_scrim() -> ColorRect:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.05, 0.04, 0.09, 0.78)
	scrim.visible = false
	_root.add_child(scrim)
	return scrim


func _build_pause_overlay() -> void:
	_pause_panel = _make_modal_scrim()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var hdr := Label.new()
	hdr.text = "P A U S E D"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 38)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.95))
	box.add_child(hdr)

	for pair in [
		["RESUME", func(): hide_pause(); resume_pressed.emit()],
		["SETTINGS", func(): _open_settings(_pause_panel)],
		["RESTART CHAPTER I", func(): hide_pause(); restart_pressed.emit()],
		["RETURN TO TITLE", func(): hide_pause(); return_to_title_pressed.emit()],
	]:
		var b := _make_minimal_button(pair[0], 28)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(pair[1])
		box.add_child(b)


func _build_settings_overlay() -> void:
	_settings_panel = _make_modal_scrim()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_panel.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(540, 0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var hdr := Label.new()
	hdr.text = "S E T T I N G S"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 36)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.95))
	box.add_child(hdr)

	_master_slider = _add_slider_row(box, "Master Volume", SettingsManager.master_volume, func(v: float):
		SettingsManager.master_volume = v
		SettingsManager.save_settings()
	)
	_music_slider = _add_slider_row(box, "Music & Ambience", SettingsManager.music_volume, func(v: float):
		SettingsManager.music_volume = v
		SettingsManager.save_settings()
	)
	_sfx_slider = _add_slider_row(box, "Sound Effects", SettingsManager.sfx_volume, func(v: float):
		SettingsManager.sfx_volume = v
		SettingsManager.save_settings()
	)

	_haptics_check = CheckButton.new()
	_haptics_check.text = "Haptic Feedback"
	_haptics_check.button_pressed = SettingsManager.haptics_enabled
	_haptics_check.add_theme_font_size_override("font_size", 24)
	_haptics_check.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.90))
	_haptics_check.toggled.connect(func(on: bool):
		SettingsManager.haptics_enabled = on
		SettingsManager.save_settings()
	)
	box.add_child(_haptics_check)

	_hints_check = CheckButton.new()
	_hints_check.text = "Diegetic Touch Hints"
	_hints_check.button_pressed = SettingsManager.touch_hints_enabled
	_hints_check.add_theme_font_size_override("font_size", 24)
	_hints_check.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.90))
	_hints_check.toggled.connect(func(on: bool):
		SettingsManager.touch_hints_enabled = on
		SettingsManager.save_settings()
	)
	box.add_child(_hints_check)

	var back_btn := _make_minimal_button("BACK", 28)
	back_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_btn.pressed.connect(_close_settings)
	box.add_child(back_btn)


func _add_slider_row(parent: VBoxContainer, label_text: String, initial: float, cb: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(240, 36)
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.90))
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = initial
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	row.add_child(sl)
	return sl


func _build_complete_overlay() -> void:
	_complete_panel = _make_modal_scrim()
	_complete_panel.color = Color(0.06, 0.05, 0.09, 0.86)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_complete_panel.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var eye := Label.new()
	eye.text = "C H A P T E R   I   C O M P L E T E"
	eye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eye.add_theme_font_size_override("font_size", 22)
	eye.add_theme_color_override("font_color", Color(0.90, 0.64, 0.36, 0.92))
	box.add_child(eye)

	var title := Label.new()
	title.text = "Hastinapura: The Quiet Departure"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.96))
	box.add_child(title)

	_complete_sub = Label.new()
	_complete_sub.text = "प्रथम अध्याय"
	_complete_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_sub.add_theme_font_size_override("font_size", 22)
	_complete_sub.add_theme_color_override("font_color", Color(0.76, 0.68, 0.64, 0.85))
	box.add_child(_complete_sub)

	_complete_icons = Label.new()
	_complete_icons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_icons.add_theme_font_size_override("font_size", 20)
	_complete_icons.add_theme_color_override("font_color", Color(0.95, 0.78, 0.45, 0.90))
	box.add_child(_complete_icons)

	var next_hint := Label.new()
	next_hint.text = "Ahead lies the Eastern Sea  •  Chapter II Coming Next"
	next_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_hint.add_theme_font_size_override("font_size", 18)
	next_hint.add_theme_color_override("font_color", Color(0.70, 0.64, 0.62, 0.72))
	box.add_child(next_hint)

	var replay_btn := _make_minimal_button("REPLAY CHAPTER I", 28)
	replay_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	replay_btn.pressed.connect(func(): _complete_panel.visible = false; restart_pressed.emit())
	box.add_child(replay_btn)

	var menu_btn := _make_minimal_button("RETURN TO TITLE", 26)
	menu_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_btn.pressed.connect(func(): _complete_panel.visible = false; return_to_title_pressed.emit())
	box.add_child(menu_btn)


func show_title() -> void:
	_continue_btn.visible = DharmaState.has_save and DharmaState.checkpoint_x > 500.0
	_title_panel.visible = true
	_title_panel.modulate.a = 1.0
	_pause_btn.visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	_complete_panel.visible = false


func fade_out_title_for_gameplay() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_title_panel, "modulate:a", 0.0, 0.65)
	tw.tween_property(_title_panel, "position:y", -18.0, 0.65)
	tw.finished.connect(func():
		_title_panel.visible = false
		_title_panel.position.y = 0.0
		_pause_btn.visible = true
	)


func show_pause() -> void:
	AudioManager.play_sfx("ui_tick", -6.0)
	AudioManager.set_gameplay_mix(false)
	_pause_panel.visible = true
	_pause_btn.visible = false
	get_tree().paused = true


func hide_pause() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	_pause_btn.visible = true
	AudioManager.set_gameplay_mix(true)


func show_chapter_complete() -> void:
	_pause_btn.visible = false
	var crown_mark := "Crown Laid" if DharmaState.ch1_crown_laid else "Crown Carried"
	var diya_mark := "Diya Sheltered" if DharmaState.ch1_diya_lit else "Diya Left Dim"
	var dog_mark := "Side by Side" if DharmaState.ch1_waited_for_dog else "Walking Ahead"
	_complete_icons.text = "%s   •   %s   •   %s" % [crown_mark, diya_mark, dog_mark]
	_complete_panel.visible = true
	_complete_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_complete_panel, "modulate:a", 1.0, 1.4)


func _open_settings(return_panel: Control) -> void:
	_settings_return_target = return_panel
	return_panel.visible = false
	_master_slider.value = SettingsManager.master_volume
	_music_slider.value = SettingsManager.music_volume
	_sfx_slider.value = SettingsManager.sfx_volume
	_haptics_check.button_pressed = SettingsManager.haptics_enabled
	_hints_check.button_pressed = SettingsManager.touch_hints_enabled
	_settings_panel.visible = true


func _close_settings() -> void:
	_settings_panel.visible = false
	if _settings_return_target:
		_settings_return_target.visible = true
