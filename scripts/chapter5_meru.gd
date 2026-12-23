extends ChapterBase


func _build_world() -> void:
	chapter_num = 5
	world_width = 32000.0
	spawn_x = 120.0
	spawn_y = 720.0
	fall_kill_y = 1080.0
	ground_fill_color = Color("#07080F")
	ground_rim_color = Color("#6F6D8E")
	default_surface = "stone"

	setup_sky(
		Color("#0D1126"),
		Color("#28294A"),
		Color("#B9847E"),
		Color("#E6A993"),
		Vector2(0.76, 0.52),
		0.58,
		0.24
	)
	setup_parallax(
		"res://assets/sprites/ch5_meru/far_meru_spires.png", 180.0, 0.11,
		"res://assets/sprites/ch5_meru/mid_salt_crags.png", 260.0, 0.34,
		"res://assets/sprites/ch5_meru/fg_meru_shards.png",
		Color(0.78, 0.84, 0.96, 0.18)
	)
	add_bedrock_underlay(Color("#05060C"), 1020.0)
	add_god_rays(Color(0.74, 0.78, 0.98, 0.07))
	add_weather_particles("starlight", Color(0.82, 0.88, 1.0, 0.42))
	set_character_atmosphere(Color(0.82, 0.86, 0.98, 0.56), Color(0.14, 0.14, 0.24, 1.0), 0.15, true, false)
	add_pandava_ribbon(5100.0, 600.0, Color("#C93A42"))
	add_pandava_ribbon(11400.0, 620.0, Color("#5A78A8"))
	add_pandava_ribbon(18100.0, 420.0, Color("#C8D4E6"))
	add_pandava_ribbon(21600.0, 220.0, Color("#4FA67A"))
	add_pandava_ribbon(28200.0, 160.0, Color("#D87D32"))

	# Scripted Camera Vista Zones
	add_camera_zone(4800, 5400, 1.18, -110.0)   # Draupadi's Resting Stone close-up
	add_camera_zone(12800, 15600, 0.72, -190.0) # Vent Chimney vertical switchbacks
	add_camera_zone(19500, 21200, 0.70, -185.0) # Razor Obsidian Ascent vista
	add_camera_zone(27900, 28600, 1.18, -110.0) # Bhima's Resting Stone close-up
	add_camera_zone(29400, 31950, 0.68, -200.0) # Glass Peak Summit starlight panorama

	# Z1: Valukarnava Entry (0 - 2800)
	add_slab(-400, 1400, 720)
	add_checkpoint(120, 720, Color("#E6A993"))
	add_slab(1120, 620, 680)
	add_slab(1860, 1080, 660)

	# Z2: Salt-Crust Basin & Draupadi's Resting Stone (2800 - 6000) - First Paired Mirage (upper=illusion, lower=solid)
	add_checkpoint(2980, 660, Color("#E6A993"))
	add_slab(3060, 820, 660)
	add_mirage_platform(4000, 660, 200, true)
	add_mirage_platform(4000, 560, 200, false) # False upper mirage!
	add_mirage_platform(4320, 660, 200, true)
	add_slab(4640, 1520, 600)
	add_shrine(5100, 600, "res://assets/sprites/ch5_meru/stone_draupadi.png",
		"Draupadi: \"Even in frost, a heart leans toward one sun.\"", "", Color("#E6A993"), true, 0.92, true)
	add_checkpoint(5260, 600, Color("#E6A993"))

	# Z3: Shattered Slate Steps (6000 - 9200)
	add_crumbling_slate(6280, 600, 180, 0.62, 2.2)
	add_crumbling_slate(6590, 560, 180, 0.62, 2.2)
	add_crumbling_slate(6900, 520, 180, 0.62, 2.2)
	add_slab(7200, 780, 520)
	add_shrine(7650, 520, "", "You set the fallen traveler's vessel upright against the wind.", "ch5_paused_for_fallen_relic", Color("#E6A993"), false, 0.85)
	add_crumbling_slate(8110, 520, 180, 0.62, 2.2)
	add_crumbling_slate(8420, 480, 180, 0.62, 2.2)
	add_slab(8720, 680, 480)
	add_checkpoint(7100, 680)
	add_checkpoint(8900, 480, Color("#E6A993"))

	# Z4: Mirage Causeway & Sahadeva's Resting Stone (9200 - 12600) - Real Dual-Track Mirage Deduction!
	add_mirage_platform(9520, 520, 200, true)
	add_mirage_platform(9520, 420, 200, false) # Fake upper
	add_mirage_platform(9850, 540, 200, false) # Fake lower!
	add_mirage_platform(9850, 450, 200, true)  # Solid upper!
	add_mirage_platform(10180, 560, 200, true)
	add_mirage_platform(10180, 470, 200, false)
	add_mirage_platform(10510, 580, 200, true)
	add_slab(10840, 1860, 620)
	add_shrine(11400, 620, "res://assets/sprites/ch5_meru/stone_sahadeva.png",
		"Sahadeva: \"To know every answer is to miss the silence.\"", "", Color("#D8E4FF"), false, 0.92, true)
	add_checkpoint(11580, 620, Color("#E6A993"))

	# Z5: Vent Chimney / Thermal Switchbacks (12600 - 16000)
	add_checkpoint(12800, 620, Color("#E6A993"))
	add_slab(12820, 760, 620)
	add_thermal_updraft(13440, 620, 130, 320, -400.0, 4.2, 1.4, 0.0, Color(0.90, 0.66, 0.58, 0.24))
	add_slab(13440, 130, 530) # Safe stepping stone before ridge climb
	add_slab(13600, 820, 440)
	add_thermal_updraft(14260, 440, 130, 260, -390.0, 4.2, 1.4, 1.0, Color(0.90, 0.66, 0.58, 0.24))
	add_slab(14420, 1680, 340)
	add_checkpoint(15700, 340, Color("#E6A993"))

	# Z6: Glass Dunes of Pride & Nakula's Resting Stone (16000 - 19400)
	add_slab(16220, 960, 380, 920.0, Color("#0A0D1D"), Color("#B8C7E8"), "ice")
	add_mirage_platform(17300, 400, 220, true)
	add_mirage_platform(17300, 310, 220, false)
	add_slab(17640, 1860, 420)
	add_shrine(18100, 420, "res://assets/sprites/ch5_meru/stone_nakula.png",
		"Nakula: \"Glass keeps no face once the twilight fades.\"", "", Color("#C8A8B8"), false, 0.92, true)
	add_checkpoint(18280, 420, Color("#E6A993"))

	# Z7: Razor Obsidian Ascent & Arjuna's Resting Stone (19400 - 22800)
	add_thermal_updraft(19580, 420, 130, 290, -395.0, 4.4, 1.2, 0.0, Color(0.90, 0.66, 0.58, 0.24))
	add_crumbling_slate(19760, 280, 190, 0.65, 2.2)
	add_slab(20070, 620, 260)
	add_slab(20810, 1890, 220)
	add_shrine(21600, 220, "res://assets/sprites/ch5_meru/stone_arjuna.png",
		"Arjuna: \"The bow promised a day that never belonged to it.\"", "", Color("#D8E4FF"), false, 0.92, true)
	add_checkpoint(20000, 620)
	add_checkpoint(21780, 220, Color("#E6A993"))

	# Z8: Mirage-Crumble Gauntlet (22800 - 26000)
	add_crumbling_slate(22840, 240, 190, 0.65, 2.2)
	add_mirage_platform(23160, 260, 200, true)
	add_mirage_platform(23160, 175, 200, false)
	add_slab(23480, 1280, 280)
	add_checkpoint(24350, 280, Color("#E6A993"))
	add_shrine(24550, 280, "", "You pause in the lee of obsidian to warm the trembling dog.", "ch5_shared_warmth_at_shelter", Color("#E6A993"), true, 0.9)
	add_crumbling_slate(24890, 280, 190, 0.65, 2.2)
	add_mirage_platform(25210, 300, 200, false) # Fake lower!
	add_mirage_platform(25210, 220, 200, true)  # Solid upper!
	add_slab(25540, 680, 300)

	# Z9: Glacial Breath Spire & Bhima's Resting Stone (26000 - 29200)
	add_checkpoint(26200, 300, Color("#E6A993"))
	add_thermal_updraft(26440, 300, 130, 280, -395.0, 4.2, 1.4, 0.0, Color(0.90, 0.66, 0.58, 0.24))
	add_crumbling_slate(26660, 220, 200, 0.68, 2.2)
	add_thermal_updraft(26960, 260, 130, 280, -395.0, 4.2, 1.4, 1.8, Color(0.90, 0.66, 0.58, 0.24))
	add_slab(27180, 2100, 160)
	add_shrine(28200, 160, "res://assets/sprites/ch5_meru/stone_bhima.png",
		"Bhima: \"Even a mountain-breaker tires beneath thin sky.\"", "", Color("#E6A993"), false, 0.95, true)
	add_checkpoint(28420, 160, Color("#E6A993"))

	# Z10: Glass Peak Summit Threshold (29200 - 32000)
	add_slab(29280, 3220, 140)
	add_checkpoint(29500, 140, Color("#E6A993"))
	add_exit_gate(31850, 140, Color("#FFF3D6"))


func _chapter_update(_delta: float, px: float, _py: float) -> void:
	var t := clampf(px / world_width, 0.0, 1.0)
	var top_c := Color("#0D1126").lerp(Color("#05060F"), t)
	var mid_c := Color("#28294A").lerp(Color("#141936"), t)
	var hor_c := Color("#B9847E").lerp(Color("#4E5A82"), t)
	sky_mat.set_shader_parameter("color_top", top_c)
	sky_mat.set_shader_parameter("color_mid", mid_c)
	sky_mat.set_shader_parameter("color_horizon", hor_c)
	sky_mat.set_shader_parameter("star_strength", lerpf(0.38, 0.92, t))
