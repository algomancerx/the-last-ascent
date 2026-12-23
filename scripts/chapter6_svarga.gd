extends ChapterBase

var _dog_test_resolved: bool = false
var _naraka_resolved: bool = false
var _chariot_sprite: Sprite2D
var _chariot_glow: Sprite2D
var _chariot_light: PointLight2D
var _dharma_light: Sprite2D
var _epilogue_triggered: bool = false
var _hold_timer: float = 0.0
var _naraka_blend: float = 0.0
var _dawn_blend: float = 0.0


func _build_world() -> void:
	chapter_num = 6
	world_width = 22000.0
	spawn_x = 180.0
	spawn_y = 800.0
	fall_kill_y = 1160.0
	ground_fill_color = Color("#12101F")
	ground_rim_color = Color("#FFF3D6")
	default_surface = "cloud"

	setup_sky(
		Color("#1E2749"),
		Color("#6B5B95"),
		Color("#E8B87D"),
		Color("#FFFDF2"),
		Vector2(0.74, 0.54),
		0.45,
		0.42
	)
	setup_parallax(
		"res://assets/sprites/ch6_svarga/far_svarga_clouds.png", 260.0, 0.14,
		"res://assets/sprites/ch5_meru/far_meru_spires.png", 360.0, 0.28,
		"res://assets/sprites/ch6_svarga/fg_svarga_columns.png",
		Color(0.95, 0.84, 0.65, 0.20)
	)
	add_bedrock_underlay(Color("#0D0B14"), 1040.0)
	add_god_rays(Color(0.98, 0.86, 0.52, 0.11))
	add_weather_particles("gold_motes", Color(1.0, 0.92, 0.68, 0.52))
	set_character_atmosphere(Color(1.0, 0.88, 0.56, 0.68), Color(0.32, 0.24, 0.18, 1.0), 0.18, false, true)

	# Scripted Camera Vista Zones
	add_camera_zone(2200, 4800, 0.78, -170.0)   # Cloud-Step Ascent vista
	add_camera_zone(5200, 8400, 0.84, -160.0)   # Indra's Chariot & Dog Test framing
	add_camera_zone(12600, 18000, 1.16, -110.0) # Claustrophobic Naraka Illusion Corridor
	add_camera_zone(19800, 22000, 0.66, -205.0) # Monumental Sunrise Finale Terrace

	# Z1: Frost-to-Cloud Threshold (0 - 2200)
	add_slab(-400, 1200, 800)
	add_checkpoint(180, 800, Color("#FFF3D6"))
	add_slab(920, 460, 760)
	add_slab(1500, 820, 720)

	# Z2: Luminous Cloud-Steps (2200 - 4800)
	add_checkpoint(2260, 720, Color("#FFF3D6"))
	add_cloud_step(2440, 660, 260, 320.0)
	add_cloud_step(2820, 600, 260, 320.0)
	add_cloud_step(3200, 540, 260, 320.0)
	add_cloud_step(3580, 480, 260, 320.0)
	add_cloud_step(3960, 460, 280, 320.0)
	add_cloud_step(4360, 440, 320, 320.0)

	# Z3 & Z4: Chariot Terrace & The Dog Test (4800 - 8600)
	add_slab(4760, 3840, 440)
	add_checkpoint(4880, 440, Color("#F4C44E"))
	_chariot_sprite = Sprite2D.new()
	_chariot_sprite.texture = load("res://assets/sprites/ch6_svarga/prop_indra_chariot.png")
	_chariot_sprite.position = Vector2(7600, 290)
	_chariot_sprite.z_index = 2
	add_child(_chariot_sprite)
	_chariot_glow = _make_glow(Vector2(7600, 290), Color("#FFE599"), 3.4, 0.40)
	add_child(_chariot_glow)
	_chariot_light = _make_point_light(Vector2(7600, 290), Color("#FFE599"), 1.85, 4.2)
	add_child(_chariot_light)
	_dharma_light = _make_glow(Vector2(7100, 380), Color("#FFF8E7"), 0.4, 0.0)
	add_child(_dharma_light)

	# Z5: Svarga Gate & Duryodhana Mirage (8600 - 10400)
	add_slab(8710, 720, 480)
	add_mirage_platform(5450, 560, 190, true)
	add_mirage_platform(5450, 470, 190, false)
	add_mirage_platform(5780, 540, 190, true)
	add_checkpoint(6900, 600)
	add_checkpoint(8850, 480, Color("#F4C44E"))
	add_slab(9540, 960, 520)

	# Z6: Descent into Ash (10400 - 12600)
	add_slab(10620, 520, 580)
	add_slab(11260, 520, 660)
	add_slab(11900, 760, 760)
	add_checkpoint(12100, 760, Color("#D94E28"))

	# Z7: Naraka Illusion Corridor (12600 - 16400) - 5 Family Echo Pillars
	add_slab(12780, 3720, 760)
	add_shrine(13100, 760, "", "Sahadeva's voice drifts from the ash.", "", Color("#D94E28"), false, 0.7)
	add_shrine(13800, 760, "", "Nakula whispers through the smoke.", "", Color("#D94E28"), false, 0.7)
	add_shrine(14600, 760, "", "Arjuna calls out in the dark.", "", Color("#D94E28"), false, 0.7)
	add_shrine(15300, 760, "", "Bhima's breath echoes beneath the stone.", "", Color("#D94E28"), false, 0.7)
	add_shrine(16000, 760, "", "Draupadi: \"Do not leave us in silence alone.\"", "", Color("#D94E28"), false, 0.7)
	add_checkpoint(14500, 760, Color("#D94E28"))

	# Z8: The Final Choice (16400 - 18200)
	add_slab(16600, 1680, 760)
	add_checkpoint(16720, 760, Color("#F6D28B"))

	# Z9 & Z10: Dissolution & Svarga Dawn (18200 - 22000)
	add_slab(18380, 820, 700)
	add_slab(19310, 820, 640)
	add_slab(20240, 2260, 640)
	add_checkpoint(18600, 620)
	add_checkpoint(20400, 640, Color("#FFE184"))


func _chapter_update(delta: float, px: float, _py: float) -> void:
	# Gentle celestial float on Indra's chariot
	if _chariot_sprite:
		_chariot_sprite.position.y = 290.0 + sin(_elapsed_t * 1.6) * 8.0

	# Z4: Dog Test choice (with mobile interact hint)
	if not _dog_test_resolved and px >= 6960.0 and px <= 7650.0:
		if touch:
			touch.interact_available = true
		if px <= 7240.0 and Input.is_action_pressed("interact"):
			_hold_timer += delta
			if _hold_timer >= 0.4:
				_resolve_dog_test("protected")
		elif px >= 7520.0:
			_resolve_dog_test("abandoned")
	elif not _dog_test_resolved and px >= 7520.0:
		_resolve_dog_test("abandoned")

	if not _dog_test_resolved and absf(px - 7120.0) < 130.0:
		if absf(player.velocity.x) < 15.0:
			_hold_timer += delta
			if _hold_timer >= 1.6:
				_resolve_dog_test("protected")

	# Z5-Z8: Blend sky toward Naraka Ash + subtle ember pull wave inside Z7
	if px > 9600.0 and px < 18200.0:
		_naraka_blend = clampf((px - 9600.0) / 2200.0, 0.0, 1.0)
		if px > 12800.0 and px < 16300.0:
			var pull_phase := fmod(_elapsed_t, 5.4)
			if pull_phase > 3.8:
				player.velocity.x -= 48.0 * delta * 2.0
	elif px >= 18200.0:
		_naraka_blend = maxf(0.0, _naraka_blend - delta * 0.45)
		_dawn_blend = minf(1.0, _dawn_blend + delta * 0.25)

	# Z8: Final Naraka Resolve
	if not _naraka_resolved and px >= 17050.0 and px <= 17420.0:
		if touch:
			touch.interact_available = true
		if absf(player.velocity.x) < 16.0 or Input.is_action_pressed("interact"):
			_hold_timer += delta
			if _hold_timer >= 1.6:
				_resolve_naraka("stayed")
	elif not _naraka_resolved and px >= 17960.0:
		_resolve_naraka("left_alone")

	# Blend sky palette across Svarga -> Naraka -> Dawn Finale
	var top_c := Color("#1E2749").lerp(Color("#0D0B0E"), _naraka_blend).lerp(Color("#3B4D7A"), _dawn_blend)
	var mid_c := Color("#6B5B95").lerp(Color("#241D22"), _naraka_blend).lerp(Color("#F29F67"), _dawn_blend)
	var hor_c := Color("#E8B87D").lerp(Color("#6E1F1F"), _naraka_blend).lerp(Color("#FFE184"), _dawn_blend)
	sky_mat.set_shader_parameter("color_top", top_c)
	sky_mat.set_shader_parameter("color_mid", mid_c)
	sky_mat.set_shader_parameter("color_horizon", hor_c)
	sky_mat.set_shader_parameter("sun_strength", lerpf(0.42, 0.94, _dawn_blend))

	if not _epilogue_triggered and px >= 21350.0:
		_epilogue_triggered = true
		in_gameplay = false
		player.input_locked = true
		touch.enabled = false
		DharmaState.record_chapter_completed(6)
		AudioManager.play_sfx("dawn_chord", -2.0, 1.0, 1.0)
		AudioManager.set_gameplay_mix(false)
		ui.show_epilogue()


func _resolve_dog_test(choice: String) -> void:
	_dog_test_resolved = true
	_hold_timer = 0.0
	DharmaState.set_flag("ch6_dog_choice", choice)
	if choice == "protected":
		AudioManager.play_sfx("chariot_gong", -2.0, 1.0, 1.0)
		camera.add_shake(0.32)
		ui.show_whisper("The stray dog stands in quiet radiance. Dharma himself smiles upon you.", 4.6, Color("#FFE599"))
		dog.follow_offset_x = 54.0
		var tw := create_tween()
		tw.tween_property(_dharma_light, "modulate:a", 0.85, 0.6)
		tw.tween_property(_dharma_light, "scale", Vector2(4.2, 4.2), 1.2)
		tw.tween_property(_dharma_light, "modulate:a", 0.0, 1.6)
	else:
		AudioManager.play_sfx("naraka_drone", -6.0, 0.9, 1.0)
		ui.show_whisper("You step toward the golden wheel alone. Silence trails behind you.", 4.2, Color("#D8CFC2"))
		dog.follow_offset_x = -260.0


func _resolve_naraka(choice: String) -> void:
	_naraka_resolved = true
	_hold_timer = 0.0
	DharmaState.set_flag("ch6_naraka_choice", choice)
	if choice == "stayed":
		AudioManager.play_sfx("dawn_chord", -4.0, 1.0, 1.0)
		camera.add_shake(0.28)
		ui.show_whisper("The ash dissolves upward into light. You chose love over an empty heaven.", 4.8, Color("#FFE184"))
	else:
		AudioManager.play_sfx("naraka_drone", -4.0, 0.95, 1.0)
		ui.show_whisper("The corridor clears into pale stillness behind you.", 4.0, Color("#C9B896"))
