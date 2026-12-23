extends ChapterBase


func _build_world() -> void:
	chapter_num = 4
	world_width = 34000.0
	spawn_x = 180.0
	spawn_y = 860.0
	fall_kill_y = 1140.0
	ground_fill_color = Color("#080C12")
	ground_rim_color = Color("#B8CBD8")
	default_surface = "stone"
	warmth_enabled = true

	setup_sky(
		Color("#0D1520"),
		Color("#1E2E42"),
		Color("#4B6378"),
		Color("#FFD180"),
		Vector2(0.76, 0.56),
		0.32,
		0.22
	)
	setup_parallax(
		"res://assets/sprites/ch4_himavat/far_himavat_peaks.png", 210.0, 0.11,
		"res://assets/sprites/ch4_himavat/mid_deodar_cedars.png", 290.0, 0.34,
		"res://assets/sprites/ch4_himavat/fg_himavat_pines.png",
		Color(0.76, 0.84, 0.92, 0.24)
	)
	add_bedrock_underlay(Color("#06090F"), 1040.0)
	add_god_rays(Color(0.78, 0.88, 0.98, 0.07))
	add_weather_particles("snow", Color(0.84, 0.90, 0.96, 0.62))
	set_character_atmosphere(Color(0.76, 0.90, 1.0, 0.60), Color(0.14, 0.22, 0.34, 1.0), 0.16, true, false)
	for pf_x in [1800.0, 5600.0, 9800.0, 14200.0, 19400.0, 24800.0, 28600.0]:
		add_prayer_flag_line(pf_x, pf_x + 360.0, 740.0, 26.0)
	setup_wind(5.0, 1.4, 3.2, -165.0)

	# Scripted Camera Vista Zones
	add_camera_zone(8150, 8800, 1.18, -110.0)   # Ravine hearth dog-ember close-up
	add_camera_zone(13600, 17400, 0.76, -155.0) # Mirror Tarn sweeping glacier vista
	add_camera_zone(22500, 23400, 1.16, -110.0) # Fallen pilgrim cairn close-up
	add_camera_zone(31600, 33950, 0.70, -195.0) # Himavat Saddle monumental peak reveal

	# Z1: Cedar Threshold (0 - 3200)
	add_slab(-400, 1800, 860)
	add_checkpoint(180, 860, Color("#FFD180"))
	add_slab(1510, 740, 820)
	add_slab(2380, 960, 810)

	# Z2: Wind-Swept Cairn Trail (3200 - 6600)
	add_checkpoint(3360, 810, Color("#FFD180"))
	add_slab(3460, 760, 810)
	add_windbreak(3760, 3920, 810, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_slab(4345, 720, 770)
	add_windbreak(4620, 4780, 770, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_slab(5190, 740, 740)
	add_windbreak(5510, 5670, 740, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_slab(6060, 820, 720)

	# Z3: Deodar Ravine & Cedar Shelter (6600 - 10000)
	add_checkpoint(6750, 720, Color("#FFD180"))
	add_slab(7000, 260, 720)
	add_slab(7390, 260, 720)
	add_slab(7780, 2240, 680)
	add_windbreak(8360, 8560, 680, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_shrine(8460, 680, "res://assets/sprites/ch4_himavat/prop_brazier.png",
		"You share the last hearth ember with the shivering hound.", "ch4_shared_ember_with_dog", Color("#E67E22"), true, 0.85)

	# Z4: Ice Approach (10000 - 13600)
	add_checkpoint(8450, 680)
	add_checkpoint(10180, 680, Color("#FFD180"))
	add_slab(10140, 960, 740, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_slab(11220, 920, 810, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_slab(12275, 960, 880, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_slab(13340, 620, 920)
	add_checkpoint(13520, 920, Color("#FFD180"))

	# Z5: The Mirror Tarn (13600 - 17400)
	add_slab(14080, 960, 920, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_windbreak(14460, 14620, 920, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_crumbling_slate(15160, 920, 180, 0.55, 2.2, Color("#152A36"))
	add_slab(15460, 1020, 920, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_crumbling_slate(16600, 920, 180, 0.55, 2.2, Color("#152A36"))
	add_slab(16900, 1040, 920)

	# Z6: Avalanche Chute (17400 - 21400)
	add_checkpoint(15550, 620)
	add_checkpoint(17580, 920, Color("#FFD180"))
	add_slab(17940, 3560, 840)
	add_boulder_shelter(18620, 18760, 840)
	add_boulder_shelter(19660, 19800, 840)
	add_boulder_shelter(20660, 20800, 840)
	add_rolling_boulder_lane(21280, 17960, 840, 46.0, 285.0, 6.8)
	add_checkpoint(19500, 840, Color("#FFD180"))

	# Z7: Cedar Sanctuary (21400 - 24200)
	add_slab(21620, 2720, 750)
	add_checkpoint(21780, 750, Color("#FFD180"))
	add_shrine(22950, 750, "res://assets/sprites/ch4_himavat/prop_cairn.png",
		"A fallen pilgrim's cairn is rebuilt against the northern wind.", "ch4_honored_fallen_pilgrim", Color("#FFD180"), false, 0.9)

	# Z8: High Snowfield (24200 - 28000)
	add_checkpoint(24380, 750, Color("#FFD180"))
	add_slab(24460, 1180, 680)
	add_windbreak(24920, 25080, 680, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_slab(25760, 1020, 610, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_windbreak(26160, 26320, 610, "res://assets/sprites/ch4_himavat/prop_cairn.png")
	add_checkpoint(26300, 610, Color("#FFD180"))
	add_slab(26900, 1220, 540)
	add_windbreak(27420, 27580, 540, "res://assets/sprites/ch4_himavat/prop_cairn.png")

	# Z9: Icefall Scree & Twin Boulders (28000 - 31600)
	add_checkpoint(28180, 540, Color("#FFD180"))
	add_slab(28240, 2120, 510)
	add_boulder_shelter(28980, 29120, 510)
	add_rolling_boulder_lane(30220, 28260, 510, 44.0, 315.0, 6.2)
	add_slab(30490, 1240, 470, 920.0, Color("#0A1118"), Color("#6DA6C2"), "ice")
	add_windbreak(30960, 31120, 470, "res://assets/sprites/ch4_himavat/prop_cairn.png")

	# Z10: Himavat Saddle & Torana Gate (31600 - 34000)
	add_slab(31850, 2650, 430)
	add_checkpoint(30100, 560)
	add_checkpoint(32000, 430, Color("#FFD180"))
	add_exit_gate(33850, 430, Color("#E6A993"))


func _chapter_update(_delta: float, px: float, _py: float) -> void:
	var t := clampf(px / world_width, 0.0, 1.0)
	# 3-act alpine lighting: twilight cedar blue -> whiteout blizzard -> pale starlit rose saddle
	var blizzard := sin(t * PI)
	var rose := maxf(0.0, (t - 0.72) / 0.28)
	if sky_mat:
		sky_mat.set_shader_parameter("color_top", Color("101B29").lerp(Color("1B2838"), blizzard).lerp(Color("181A2E"), rose))
		sky_mat.set_shader_parameter("color_horizon", Color("5B7C99").lerp(Color("8AA4BA"), blizzard).lerp(Color("B88B98"), rose))
	set_parallax_tint(
		Color(0.92, 0.96, 1.0).lerp(Color(0.76, 0.84, 0.92), blizzard).lerp(Color(0.98, 0.86, 0.88), rose),
		Color(0.96, 0.98, 1.0).lerp(Color(0.84, 0.90, 0.96), blizzard)
	)
