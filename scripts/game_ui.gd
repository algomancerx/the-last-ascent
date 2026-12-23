class_name GameUI
extends CanvasLayer

signal begin_pressed
signal continue_pressed
signal chapter_selected(chapter_num: int)
signal next_chapter_pressed
signal resume_pressed
signal restart_pressed
signal return_to_title_pressed

const CHAPTER_META := [
	{"num": 1, "roman": "I", "title": "HASTINAPURA", "sub": "The Quiet Departure"},
	{"num": 2, "roman": "II", "title": "LAUHITYA", "sub": "The Red River"},
	{"num": 3, "roman": "III", "title": "DWARAKA", "sub": "The Sunken Crown"},
	{"num": 4, "roman": "IV", "title": "HIMAVAT", "sub": "The Cedar & Snow"},
	{"num": 5, "roman": "V", "title": "MERU", "sub": "The Cold Desert & Glass Peak"},
	{"num": 6, "roman": "VI", "title": "SVARGA", "sub": "The Final Test"},
]

var _root: Control
var _title_panel: Control
var _title_sub_label: Label
var _continue_btn: Button
var _pause_btn: Button
var _pause_panel: Control
var _pause_restart_btn: Button
var _settings_panel: Control
var _chapters_panel: Control
var _chapters_list: VBoxContainer
var _complete_panel: Control
var _complete_hdr: Label
var _complete_sub: Label
var _complete_icons: Label
var _complete_next_btn: Button

var _epilogue_panel: Control
var _epi_title: Label
var _epi_whisper: Label
var _epi_stats: Label

var _whisper_label: Label
var _whisper_tween: Tween
var _banner_panel: Control
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween

var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _haptics_check: CheckButton
var _hints_check: CheckButton
var _settings_return_target: Control = null
var _chapters_return_target: Control = null
var _active_chapter: int = 1
var _frost_rect: ColorRect
var _fade_rect: ColorRect
var _editorial_theme: Theme


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS

	_setup_editorial_theme()
	_root = Control.new()
	_root.theme = _editorial_theme
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_banner_overlay()
	_build_whisper_overlay()
	_build_title_overlay()
	_build_pause_button()
	_build_pause_overlay()
	_build_settings_overlay()
	_build_chapters_overlay()
	_build_complete_overlay()
	_build_epilogue_overlay()
	_build_frost_and_fade_overlays()

	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func set_active_chapter(ch: int) -> void:
	_active_chapter = clampi(ch, 1, 6)
	var meta: Dictionary = CHAPTER_META[_active_chapter - 1]
	if _title_sub_label:
		_title_sub_label.text = "महाप्रस्थान  •  CHAPTER %s : %s" % [meta["roman"], meta["title"]]
	if _pause_restart_btn:
		_pause_restart_btn.text = "RESTART CHAPTER %s" % meta["roman"]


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
	var pad_bottom := maxf(20.0, float(win_size.y - (safe.position.y + safe.size.y)) * scale_y)
	if _pause_btn:
		_pause_btn.offset_right = -pad_right - 12.0
		_pause_btn.offset_left = _pause_btn.offset_right - 68.0
		_pause_btn.offset_top = pad_top + 12.0
		_pause_btn.offset_bottom = _pause_btn.offset_top + 68.0
	if _title_panel:
		_title_panel.offset_right = -pad_right - 48.0
		_title_panel.offset_top = pad_top + 40.0
		_title_panel.offset_left = pad_left
	if _whisper_label:
		_whisper_label.offset_bottom = -pad_bottom - 76.0
		_whisper_label.offset_top = _whisper_label.offset_bottom - 74.0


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
	btn.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.05, 0.78))
	btn.add_theme_constant_override("shadow_offset_x", 0)
	btn.add_theme_constant_override("shadow_offset_y", 2)
	btn.custom_minimum_size = Vector2(280, 52)
	btn.pressed.connect(func(): AudioManager.play_sfx("ui_tick", -6.0, 0.96, 1.04))
	return btn


func _build_banner_overlay() -> void:
	_banner_panel = Control.new()
	_banner_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.modulate.a = 0.0
	_root.add_child(_banner_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -460
	vbox.offset_right = 460
	vbox.offset_top = -180
	vbox.offset_bottom = -40
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(vbox)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_size_override("font_size", 40)
	_banner_title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.96))
	vbox.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 21)
	_banner_sub.add_theme_color_override("font_color", Color(0.92, 0.68, 0.42, 0.88))
	vbox.add_child(_banner_sub)


func show_chapter_banner(ch: int) -> void:
	var idx := clampi(ch - 1, 0, 5)
	var meta: Dictionary = CHAPTER_META[idx]
	_banner_title.text = "CHAPTER %s  •  %s" % [meta["roman"], meta["title"]]
	_banner_sub.text = meta["sub"]
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_panel.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 1.0)
	_banner_tween.tween_interval(2.8)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 0.0, 1.4)


func _build_whisper_overlay() -> void:
	_whisper_label = Label.new()
	_whisper_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_whisper_label.offset_left = 120
	_whisper_label.offset_right = -120
	_whisper_label.offset_top = -170
	_whisper_label.offset_bottom = -96
	_whisper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_whisper_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_whisper_label.add_theme_font_size_override("font_size", 24)
	_whisper_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.86, 0.96))
	_whisper_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	_whisper_label.add_theme_constant_override("shadow_offset_y", 2)
	var wb := StyleBoxFlat.new()
	wb.bg_color = Color(0.03, 0.03, 0.06, 0.52)
	wb.corner_radius_top_left = 10
	wb.corner_radius_top_right = 10
	wb.corner_radius_bottom_left = 10
	wb.corner_radius_bottom_right = 10
	wb.content_margin_left = 22
	wb.content_margin_right = 22
	wb.content_margin_top = 10
	wb.content_margin_bottom = 10
	_whisper_label.add_theme_stylebox_override("normal", wb)
	_whisper_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_label.modulate.a = 0.0
	_root.add_child(_whisper_label)


func show_whisper(text_str: String, hold_sec: float = 3.8, tint: Color = Color(0.96, 0.92, 0.86)) -> void:
	if not _whisper_label:
		return
	_whisper_label.text = text_str
	_whisper_label.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.96))
	if _whisper_tween and _whisper_tween.is_valid():
		_whisper_tween.kill()
	_whisper_tween = create_tween()
	_whisper_tween.tween_property(_whisper_label, "modulate:a", 1.0, 0.75)
	_whisper_tween.tween_interval(hold_sec)
	_whisper_tween.tween_property(_whisper_label, "modulate:a", 0.0, 1.15)


func _build_title_overlay() -> void:
	_title_panel = Control.new()
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	vbox.offset_left = -760
	vbox.offset_right = -96
	vbox.offset_top = 104
	vbox.offset_bottom = 620
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	_title_panel.add_child(vbox)

	var title := Label.new()
	title.text = "T H E   L A S T   A S C E N T"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.96))
	vbox.add_child(title)

	_title_sub_label = Label.new()
	_title_sub_label.text = "महाप्रस्थान  •  SIX CHAPTERS"
	_title_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_sub_label.add_theme_font_size_override("font_size", 20)
	_title_sub_label.add_theme_color_override("font_color", Color(0.90, 0.64, 0.36, 0.88))
	vbox.add_child(_title_sub_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 28)
	vbox.add_child(spacer)

	_continue_btn = _make_minimal_button("CONTINUE", 30)
	_continue_btn.pressed.connect(func(): continue_pressed.emit())
	vbox.add_child(_continue_btn)

	var begin_btn := _make_minimal_button("BEGIN", 30)
	begin_btn.pressed.connect(func(): begin_pressed.emit())
	vbox.add_child(begin_btn)

	var chapters_btn := _make_minimal_button("CHAPTERS", 26)
	chapters_btn.pressed.connect(func(): _open_chapters(_title_panel))
	vbox.add_child(chapters_btn)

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
	_pause_btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.52))
	_pause_btn.add_theme_color_override("font_hover_color", Color(0.96, 0.90, 0.83, 0.95))
	_pause_btn.visible = false
	_pause_btn.pressed.connect(show_pause)
	_root.add_child(_pause_btn)


func _make_modal_scrim() -> ColorRect:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.05, 0.04, 0.09, 0.82)
	scrim.visible = false
	_root.add_child(scrim)
	return scrim


func _build_pause_overlay() -> void:
	_pause_panel = _make_modal_scrim()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var hdr := Label.new()
	hdr.text = "P A U S E D"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 38)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.95))
	box.add_child(hdr)

	var b_res := _make_minimal_button("RESUME", 28)
	b_res.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_res.pressed.connect(func(): hide_pause(); resume_pressed.emit())
	box.add_child(b_res)

	var b_ch := _make_minimal_button("CHAPTERS", 26)
	b_ch.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_ch.pressed.connect(func(): _open_chapters(_pause_panel))
	box.add_child(b_ch)

	var b_set := _make_minimal_button("SETTINGS", 26)
	b_set.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_set.pressed.connect(func(): _open_settings(_pause_panel))
	box.add_child(b_set)

	_pause_restart_btn = _make_minimal_button("RESTART CHAPTER I", 26)
	_pause_restart_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_restart_btn.pressed.connect(func(): hide_pause(); restart_pressed.emit())
	box.add_child(_pause_restart_btn)

	var b_ttl := _make_minimal_button("RETURN TO TITLE", 26)
	b_ttl.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_ttl.pressed.connect(func(): hide_pause(); return_to_title_pressed.emit())
	box.add_child(b_ttl)


func _build_chapters_overlay() -> void:
	_chapters_panel = _make_modal_scrim()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapters_panel.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var hdr := Label.new()
	hdr.text = "C H A P T E R S"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 36)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.95))
	box.add_child(hdr)

	_chapters_list = VBoxContainer.new()
	_chapters_list.add_theme_constant_override("separation", 10)
	box.add_child(_chapters_list)

	var back_btn := _make_minimal_button("BACK", 26)
	back_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_btn.pressed.connect(_close_chapters)
	box.add_child(back_btn)


func _populate_chapters_list() -> void:
	for child in _chapters_list.get_children():
		child.queue_free()
	for meta in CHAPTER_META:
		var ch_num: int = meta["num"]
		var done := false
		match ch_num:
			1: done = DharmaState.ch1_completed
			2: done = DharmaState.ch2_completed
			3: done = DharmaState.ch3_completed
			4: done = DharmaState.ch4_completed
			5: done = DharmaState.ch5_completed
			6: done = DharmaState.ch6_completed
		var marker := "●  " if done else "○  "
		var b := _make_minimal_button("%s%s. %s  (%s)" % [marker, meta["roman"], meta["title"], meta["sub"]], 23)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(600, 48)
		b.pressed.connect(func():
			_chapters_panel.visible = false
			get_tree().paused = false
			chapter_selected.emit(ch_num)
		)
		_chapters_list.add_child(b)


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
		SettingsManager.apply_audio_buses()
	)
	_music_slider = _add_slider_row(box, "Music Volume", SettingsManager.music_volume, func(v: float):
		SettingsManager.music_volume = v
		SettingsManager.apply_audio_buses()
	)
	_add_slider_row(box, "Ambience Volume", SettingsManager.ambience_volume, func(v: float):
		SettingsManager.ambience_volume = v
		SettingsManager.apply_audio_buses()
	)
	_sfx_slider = _add_slider_row(box, "Sound Effects", SettingsManager.sfx_volume, func(v: float):
		SettingsManager.sfx_volume = v
		SettingsManager.apply_audio_buses()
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
	_hints_check.custom_minimum_size = Vector2(0, 48)
	_hints_check.toggled.connect(func(on: bool):
		SettingsManager.touch_hints_enabled = on
		SettingsManager.save_settings()
	)
	box.add_child(_hints_check)

	var motion_check := CheckButton.new()
	motion_check.text = "Reduce Screen Shake"
	motion_check.button_pressed = SettingsManager.reduce_motion
	motion_check.custom_minimum_size = Vector2(0, 48)
	motion_check.add_theme_font_size_override("font_size", 24)
	motion_check.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.90))
	motion_check.toggled.connect(func(on: bool):
		SettingsManager.reduce_motion = on
		SettingsManager.save_settings()
	)
	box.add_child(motion_check)

	var left_check := CheckButton.new()
	left_check.text = "Left-Handed Controls"
	left_check.button_pressed = SettingsManager.left_handed
	left_check.custom_minimum_size = Vector2(0, 48)
	left_check.add_theme_font_size_override("font_size", 24)
	left_check.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.90))
	left_check.toggled.connect(func(on: bool):
		SettingsManager.left_handed = on
		SettingsManager.save_settings()
	)
	box.add_child(left_check)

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
	sl.custom_minimum_size = Vector2(0, 44)
	sl.value_changed.connect(cb)
	sl.drag_ended.connect(func(_changed: bool): SettingsManager.save_settings())
	row.add_child(sl)
	return sl


func _build_complete_overlay() -> void:
	_complete_panel = _make_modal_scrim()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_complete_panel.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	_complete_hdr = Label.new()
	_complete_hdr.text = "CHAPTER COMPLETE"
	_complete_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_hdr.add_theme_font_size_override("font_size", 40)
	_complete_hdr.add_theme_color_override("font_color", Color(0.96, 0.90, 0.83, 0.96))
	box.add_child(_complete_hdr)

	_complete_sub = Label.new()
	_complete_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_sub.add_theme_font_size_override("font_size", 24)
	_complete_sub.add_theme_color_override("font_color", Color(0.95, 0.72, 0.30, 0.92))
	box.add_child(_complete_sub)

	_complete_icons = Label.new()
	_complete_icons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_icons.add_theme_font_size_override("font_size", 28)
	_complete_icons.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 0.94))
	box.add_child(_complete_icons)

	_complete_next_btn = _make_minimal_button("CONTINUE JOURNEY", 28)
	_complete_next_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_next_btn.pressed.connect(func():
		_complete_panel.visible = false
		next_chapter_pressed.emit()
	)
	box.add_child(_complete_next_btn)

	var ttl := _make_minimal_button("RETURN TO TITLE", 24)
	ttl.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.pressed.connect(func():
		_complete_panel.visible = false
		return_to_title_pressed.emit()
	)
	box.add_child(ttl)


func _build_epilogue_overlay() -> void:
	_epilogue_panel = _make_modal_scrim()
	_epilogue_panel.color = Color(0.06, 0.04, 0.06, 0.74)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epilogue_panel.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(720, 0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var tag := Label.new()
	tag.text = "महाप्रस्थान  •  PILGRIMAGE COMPLETE"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", Color(0.96, 0.78, 0.40, 0.90))
	box.add_child(tag)

	_epi_title = Label.new()
	_epi_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_title.add_theme_font_size_override("font_size", 42)
	_epi_title.add_theme_color_override("font_color", Color(0.99, 0.94, 0.86, 0.98))
	box.add_child(_epi_title)

	_epi_whisper = Label.new()
	_epi_whisper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_whisper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_epi_whisper.add_theme_font_size_override("font_size", 23)
	_epi_whisper.add_theme_color_override("font_color", Color(0.94, 0.86, 0.76, 0.90))
	box.add_child(_epi_whisper)

	_epi_stats = Label.new()
	_epi_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_stats.add_theme_font_size_override("font_size", 20)
	_epi_stats.add_theme_color_override("font_color", Color(0.92, 0.76, 0.50, 0.88))
	box.add_child(_epi_stats)

	var b_ch := _make_minimal_button("CHAPTER SELECT", 26)
	b_ch.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_ch.pressed.connect(func(): _open_chapters(_epilogue_panel))
	box.add_child(b_ch)

	var b_ttl := _make_minimal_button("RETURN TO TITLE", 26)
	b_ttl.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_ttl.pressed.connect(func():
		_epilogue_panel.visible = false
		return_to_title_pressed.emit()
	)
	box.add_child(b_ttl)


func show_title() -> void:
	get_tree().paused = false
	_title_panel.visible = true
	_pause_btn.visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	_chapters_panel.visible = false
	_complete_panel.visible = false
	_epilogue_panel.visible = false
	_continue_btn.visible = DharmaState.has_save


func fade_out_title_for_gameplay(duration: float = 0.65) -> void:
	if not _title_panel:
		return
	var tw := create_tween()
	tw.tween_property(_title_panel, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		hide_title_for_gameplay()
		_title_panel.modulate.a = 1.0
	)


func hide_title_for_gameplay() -> void:
	_title_panel.visible = false
	_pause_btn.visible = true
	_pause_panel.visible = false
	_settings_panel.visible = false
	_chapters_panel.visible = false
	_complete_panel.visible = false
	_epilogue_panel.visible = false


func show_pause() -> void:
	get_tree().paused = true
	_pause_panel.visible = true
	_pause_btn.visible = false


func hide_pause() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	_pause_btn.visible = true


func _open_settings(from_panel: Control) -> void:
	_settings_return_target = from_panel
	from_panel.visible = false
	_settings_panel.visible = true


func _close_settings() -> void:
	_settings_panel.visible = false
	if _settings_return_target:
		_settings_return_target.visible = true


func _open_chapters(from_panel: Control) -> void:
	_chapters_return_target = from_panel
	_populate_chapters_list()
	from_panel.visible = false
	_chapters_panel.visible = true


func _close_chapters() -> void:
	_chapters_panel.visible = false
	if _chapters_return_target:
		_chapters_return_target.visible = true


func show_chapter_complete(ch_num: int = 1) -> void:
	_pause_btn.visible = false
	var idx := clampi(ch_num - 1, 0, 5)
	var meta: Dictionary = CHAPTER_META[idx]
	_complete_hdr.text = "CHAPTER %s COMPLETE" % meta["roman"]
	if ch_num < 6:
		var next_meta: Dictionary = CHAPTER_META[idx + 1]
		_complete_sub.text = "Ahead: Chapter %s • %s" % [next_meta["roman"], next_meta["title"]]
		_complete_next_btn.visible = true
		_complete_next_btn.text = "ENTER %s" % next_meta["title"]
	else:
		_complete_sub.text = ""
		_complete_next_btn.visible = false
	_complete_icons.text = "Dharma Score  %d / 100   •   Time  %s" % [
		DharmaState.get_dharma_score(),
		DharmaState.get_formatted_playtime(),
	]
	_complete_panel.visible = true


func show_epilogue() -> void:
	_pause_btn.visible = false
	var em: Dictionary = DharmaState.get_ending_meta()
	_epi_title.text = em["title"]
	_epi_whisper.text = em["whisper"]
	var dog_lbl := "Protected" if DharmaState.ch6_dog_choice == "protected" else "Abandoned"
	var nar_lbl := "Stayed" if DharmaState.ch6_naraka_choice == "stayed" else "Departed Alone"
	_epi_stats.text = "Dharma Score: %d / 100  •  Playtime: %s\nOath to the Dog: %s  •  Naraka Resolve: %s  •  Resting Stones: %d / 5" % [
		DharmaState.get_dharma_score(),
		DharmaState.get_formatted_playtime(),
		dog_lbl,
		nar_lbl,
		DharmaState.ch5_stones_honored,
	]
	_epilogue_panel.visible = true


func _setup_editorial_theme() -> void:
	_editorial_theme = Theme.new()
	var base_path := "res://assets/fonts/CormorantGaramond-Regular.ttf"
	var dev_path := "res://assets/fonts/NotoSerifDevanagari-Regular.ttf"
	if ResourceLoader.exists(base_path):
		var f := load(base_path) as FontFile
		if f and ResourceLoader.exists(dev_path):
			var fb := load(dev_path) as FontFile
			if fb:
				f.fallbacks = [fb]
		if f:
			_editorial_theme.default_font = f


func _build_frost_and_fade_overlays() -> void:
	_frost_rect = ColorRect.new()
	_frost_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frost_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_rect.color = Color(0.55, 0.78, 0.95, 0.0)
	_root.add_child(_frost_rect)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0.03, 0.03, 0.05, 0.0)
	_root.add_child(_fade_rect)


func set_frost_intensity(amount: float) -> void:
	if _frost_rect:
		_frost_rect.color.a = clampf(amount, 0.0, 0.34)


func fade_to_black(duration: float = 0.45) -> Tween:
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, duration)
	return tw


func fade_from_black(duration: float = 0.55) -> Tween:
	_fade_rect.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, duration)
	return tw


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _settings_panel and _settings_panel.visible:
			_close_settings()
			get_viewport().set_input_as_handled()
		elif _chapters_panel and _chapters_panel.visible:
			_close_chapters()
			get_viewport().set_input_as_handled()
		elif _pause_panel and _pause_panel.visible:
			hide_pause()
			get_viewport().set_input_as_handled()
		elif _pause_btn and _pause_btn.visible:
			show_pause()
			get_viewport().set_input_as_handled()
