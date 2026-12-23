extends ChapterBase


func _build_world() -> void:
	chapter_num = 3
	world_width = 32000.0
	spawn_x = 300.0
	spawn_y = 760.0
	fall_kill_y = 1080.0
	ground_fill_color = Color("#050A0E")
	ground_rim_color = Color("#1E3E4B")
	default_surface = "water"

	setup_sky(
		Color("#0B1A26"),
		Color("#18384A"),
		Color("#2C5E6B"),
		Color("#6CEBE0"),
		Vector2(0.70, 0.56),
		0.18,
		0.26
	)
	setup_parallax(
		"res://assets/sprites/ch3_dwaraka/far_dwaraka_towers.png", 260.0, 0.12,
		"res://assets/sprites/ch3_dwaraka/mid_nagara_arches.png", 310.0, 0.35,
		"res://assets/sprites/ch3_dwaraka/fg_dwaraka_ribs.png",
		Color(0.24, 0.62, 0.68, 0.22)
	)
	add_bedrock_underlay(Color("#03070A"), 1020.0)
	add_god_rays(Color(0.32, 0.88, 0.86, 0.09))
	add_weather_particles("starlight", Color(0.24, 0.95, 0.88, 0.36))
	set_character_atmosphere(Color(0.88, 0.72, 0.46, 0.54), Color(0.10, 0.16, 0.28, 1.0), 0.13, false, false)
	add_darting_fish(4400.0, 29000.0, 810.0, 22, Color("#4AE8DA"))

	# Scripted Camera Vista Zones
	add_camera_zone(4200, 8600, 0.78, -160.0)   # Wide drowned causeway tide vista
	add_camera_zone(15000, 18800, 0.74, -180.0) # Geyser Courts verticality vista
	add_camera_zone(21300, 22350, 1.18, -110.0) # Intimate Gandiva Reliquary close-up
	add_camera_zone(29000, 31950, 0.74, -180.0) # Sunken Crown Ascent vista

	# Dynamic receding tide across the sunken outer causeways
	add_water_band(4200.0, 29400.0, 810.0, 675.0, 835.0,
		Color(0.07, 0.29, 0.34, 0.58),
		Color(0.02, 0.10, 0.14, 0.92),
		Color(0.42, 0.92, 0.88, 0.78),
		18.0
	)

	# Z1: Western Breakwater & Conch-Bell Tutorial (0 - 4200)
	add_slab(-400, 1300, 760)
	add_checkpoint(300, 760, Color("#3DF2E0"))
	add_slab(1010, 320, 700)
	add_slab(1450, 320, 640)
	add_slab(1890, 360, 640)
	add_slab(2370, 1300, 660)
	add_checkpoint(3100, 660, Color("#3DF2E0"))
	add_conch_bell_gate(3520, 660, 3680, 660, 340.0)
	add_slab(4030, 560, 610)

	# Z2: Outer Causeway (4200 - 9200) - Tide shelter piers
	add_checkpoint(4360, 610, Color("#3DF2E0"))
	add_slab(4700, 1020, 760)
	add_slab(5840, 280, 685)
	add_slab(6220, 520, 610)
	add_checkpoint(6460, 610, Color("#3DF2E0"))
	add_slab(6860, 900, 760)
	add_slab(7830, 130, 685)
	add_slab(8020, 480, 610)
	add_shrine(8180, 610, "", "Beneath the fallen lintel, a sea-turtle breathes free.", "ch3_spared_trapped_vessel", Color("#3DF2E0"), true, 0.8)
	add_slab(8620, 960, 680)

	# Z3: Nagara Arch Colonnade (9200 - 14600) - Paired Timed Conch-Bell Puzzle!
	add_checkpoint(9420, 680, Color("#3DF2E0"))
	add_slab(9700, 1180, 670)
	add_paired_bell_gate(10280, 670, 10760, 670, 10940, 670, 380.0, 8.5)
	add_slab(11340, 1280, 590)
	add_checkpoint(12200, 590, Color("#3DF2E0"))
	add_slab(12740, 680, 660)
	add_conch_bell_gate(13280, 660, 13440, 660, 380.0)
	add_slab(13840, 1150, 590)

	# Z4: Geyser Courts (14600 - 19800)
	add_checkpoint(14850, 590, Color("#3DF2E0"))
	add_slab(15110, 620, 780)
	add_thermal_updraft(15560, 780, 120, 320, -390.0, 3.6, 1.4, 0.0, Color(0.24, 0.95, 0.88, 0.28))
	add_slab(15720, 1020, 520)
	add_slab(16860, 680, 620)
	add_checkpoint(17150, 620, Color("#3DF2E0"))
	add_crumbling_slate(17660, 620, 180, 0.65, 2.2, Color("#10242E"))
	add_thermal_updraft(17960, 660, 130, 290, -360.0, 3.6, 1.4, 0.9, Color(0.24, 0.95, 0.88, 0.28))
	add_crumbling_slate(18220, 520, 180, 0.65, 2.2, Color("#10242E"))
	add_slab(18520, 1450, 560)

	# Z5: Gandiva Reliquary (19800 - 24600)
	add_checkpoint(20100, 560, Color("#D9A74A"))
	add_slab(20090, 1260, 640)
	add_slab(21470, 940, 620)
	add_shrine(21860, 620, "res://assets/sprites/ch3_dwaraka/shrine_gandiva.png",
		"Gandiva rests unstrung beneath the salt tide. Some burdens end before the peak.", "ch3_bowed_at_gandiva", Color("#D9A74A"), true, 0.92)
	add_checkpoint(22320, 620, Color("#D9A74A"))
	add_slab(22530, 1080, 640)
	add_conch_bell_gate(23480, 640, 23640, 640, 300.0)
	add_slab(23960, 1120, 590)

	# Z6: Twins' Relief Vault (24600 - 28600)
	add_checkpoint(24800, 590, Color("#3DF2E0"))
	add_slab(25200, 1200, 610)
	add_shrine(26100, 610, "", "Twin silhouettes carved in coral keep silent watch.", "", Color("#D9A74A"), false, 0.8)
	add_slab(26520, 1120, 580)
	add_thermal_updraft(27440, 590, 120, 240, -350.0, 3.8, 1.2, 0.0, Color(0.24, 0.95, 0.88, 0.28))
	add_conch_bell_gate(27560, 580, 27700, 560, 340.0)
	add_slab(28060, 980, 560)
	add_checkpoint(26600, 720)
	add_checkpoint(28450, 560, Color("#3DF2E0"))

	# Z7: The Sunken Crown Ascent (28600 - 32000)
	add_slab(29160, 560, 680)
	add_thermal_updraft(29540, 680, 120, 260, -370.0, 4.0, 1.0, 0.0, Color(0.24, 0.95, 0.88, 0.28))
	add_slab(29540, 140, 600) # Safe intermediate pier before high vault
	add_slab(29740, 560, 520)
	add_slab(30420, 440, 460)
	add_slab(30860, 1640, 420)
	add_checkpoint(31480, 420, Color("#D9A74A"))
	add_exit_gate(31900, 420, Color("#FFD180"))


func _chapter_update(_delta: float, px: float, _py: float) -> void:
	var t := clampf(px / world_width, 0.0, 1.0)
	var deep := sin(t * PI)
	if sky_mat:
		sky_mat.set_shader_parameter("color_top", Color("071520").lerp(Color("040C14"), deep))
		sky_mat.set_shader_parameter("color_horizon", Color("1F5C66").lerp(Color("164454"), deep).lerp(Color("45888E"), maxf(0.0, t - 0.7) * 2.8))
	set_parallax_tint(
		Color(0.92, 1.0, 1.0).lerp(Color(0.68, 0.82, 0.88), deep),
		Color(0.96, 1.0, 1.0).lerp(Color(0.78, 0.88, 0.92), deep)
	)
