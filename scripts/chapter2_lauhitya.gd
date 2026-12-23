extends ChapterBase


func _build_world() -> void:
	chapter_num = 2
	world_width = 32000.0
	spawn_x = 200.0
	spawn_y = 760.0
	fall_kill_y = 1080.0
	ground_fill_color = Color(0.043, 0.027, 0.031, 1.0)
	ground_rim_color = Color(0.369, 0.184, 0.165, 0.85)
	default_surface = "stone"

	setup_sky(
		Color("#1B1418"),
		Color("#4A2628"),
		Color("#9B4A3B"),
		Color("#F2B86B"),
		Vector2(0.72, 0.64),
		0.08,
		0.28
	)
	setup_parallax(
		"res://assets/sprites/ch2_lauhitya/far_river_ridges.png", 310.0, 0.12,
		"res://assets/sprites/ch2_lauhitya/mid_banyan_ghats.png", 355.0, 0.36,
		"res://assets/sprites/ch2_lauhitya/fg_banyan_frame.png",
		Color(0.79, 0.48, 0.40, 0.22)
	)
	add_bedrock_underlay(Color("#120809"), 1020.0)
	add_god_rays(Color(0.96, 0.56, 0.36, 0.08))
	add_weather_particles("rain", Color(0.84, 0.62, 0.56, 0.38))
	set_character_atmosphere(Color(0.54, 0.86, 0.84, 0.54), Color(0.08, 0.18, 0.22, 1.0), 0.14, false, false)
	add_drifting_lanterns(3800.0, 29800.0, 935.0, 24, Color("#F5C26B"))
	setup_wind(2.6, 0.8, 2.4, -125.0)

	# Scripted Camera Vista Zones
	add_camera_zone(8200, 9950, 0.78, -165.0)   # Ferry #1 sweeping river vista
	add_camera_zone(10800, 11350, 1.18, -110.0) # Stranded Lantern choice close-up
	add_camera_zone(21800, 23500, 0.76, -170.0) # Red Current Ferry #2 vista
	add_camera_zone(23650, 24250, 1.20, -105.0) # Dog Bond storm shelter close-up
	add_camera_zone(29100, 31950, 0.80, -160.0) # Far Bank decompression ascent

	# Continuous crimson river baseline beneath crossing spans
	add_water_band(3600.0, 30800.0, 955.0, 945.0, 965.0,
		Color(0.36, 0.13, 0.12, 0.78),
		Color(0.10, 0.04, 0.04, 0.96),
		Color(0.72, 0.35, 0.27, 0.88),
		0.0
	)

	# Z1: Eastern Forest Edge (0 - 3800)
	add_slab(-400, 1800, 760)
	add_checkpoint(200, 760, Color("#F2B86B"))
	add_slab(1510, 320, 800)
	add_slab(1960, 260, 840)
	add_slab(2340, 420, 860)
	add_slab(2880, 1420, 860, 920.0, Color("#1E100E"), Color("#5E2F2A"), "mud")
	add_checkpoint(3450, 860, Color("#F2B86B"))

	# Z2: Reed Shallows (3800 - 7600)
	add_bobbing_platform(4420, 860, 150, 12.0, 3.0, 0.0, true, Color("#241514"))
	add_bobbing_platform(4690, 860, 135, 14.0, 3.2, 0.9, false, Color("#2B1A19"))
	add_bobbing_platform(4950, 860, 135, 14.0, 3.2, 1.8, false, Color("#2B1A19"))
	add_slab(5200, 580, 880)
	add_checkpoint(5380, 880, Color("#F2B86B"))
	add_shrine(5540, 880, "res://assets/sprites/ch2_lauhitya/echo_jasmine_garland.png",
		"A pale garland still clings to the eastern bank.", "", Color("#F3EDE0"), false, 0.82)
	add_bobbing_platform(5900, 870, 140, 14.0, 3.1, 0.4, false, Color("#2B1A19"))
	add_bobbing_platform(6160, 870, 140, 14.0, 3.1, 1.2, true, Color("#241514"))
	add_slab(6420, 1950, 850)
	add_checkpoint(7400, 850, Color("#F2B86B"))

	# Z3: First Crossing & Garland Shrine (7600 - 11800) - Ferry Raft #1
	add_moving_raft(8370, 9820, 860, 240.0, 84.0, 7.0, 2.8, Color("#241612"))
	add_slab(9820, 2100, 850)
	add_checkpoint(10050, 850, Color("#F2B86B"))
	add_shrine(11050, 850, "res://assets/sprites/ch2_lauhitya/echo_jasmine_garland.png",
		"You shelter the drowning lamp from the monsoon wind.", "ch2_sheltered_lantern", Color("#F2B86B"), true, 0.9)

	# Z4: Silt Flats & Gust Causeway (11800 - 16200)
	add_slab(11920, 1300, 840, 920.0, Color("#1E100E"), Color("#5E2F2A"), "mud")
	add_windbreak(12480, 12620, 840)
	add_slab(13340, 620, 790)
	add_checkpoint(13520, 790, Color("#F2B86B"))
	add_windbreak(14180, 14320, 840)
	add_slab(14080, 1250, 840, 920.0, Color("#1E100E"), Color("#5E2F2A"), "mud")
	add_slab(15450, 1550, 820)
	add_checkpoint(15900, 820, Color("#F2B86B"))

	# Z5: Floodgate Ghats, Push-Block Step & Bhima's Broken Mace (16200 - 20400)
	add_moving_raft(17000, 17760, 830, 220.0, 90.0, 6.0, 2.6, Color("#241612"))
	add_slab(17760, 1680, 820)
	add_push_block(18160, 820, 78, 66, 17850, 19340)
	add_checkpoint(18100, 820, Color("#F2B86B"))
	add_shrine(18650, 820, "res://assets/sprites/ch2_lauhitya/echo_broken_mace.png",
		"Iron remembers the weight of a brother's strength.", "", Color("#C97A66"), false, 0.95)
	add_slab(19560, 260, 840)
	add_slab(19940, 260, 860)
	add_slab(20320, 280, 860)
	add_checkpoint(20420, 860, Color("#F2B86B"))

	# Z6: The Red Current (20400 - 24800) - Lotus chain + Ferry #2 + Dog Bond
	add_bobbing_platform(20720, 860, 140, 14.0, 3.0, 0.0, false, Color("#2B1A19"))
	add_bobbing_platform(20990, 860, 140, 14.0, 3.0, 0.9, false, Color("#2B1A19"))
	add_bobbing_platform(21260, 860, 140, 14.0, 3.0, 1.8, true, Color("#241514"))
	add_bobbing_platform(21530, 860, 140, 14.0, 3.0, 2.5, false, Color("#2B1A19"))
	add_slab(21780, 280, 850)
	add_moving_raft(22060, 23400, 860, 250.0, 82.0, 7.0, 2.8, Color("#241612"))
	add_slab(23400, 1650, 850)
	add_checkpoint(23550, 850, Color("#F2B86B"))
	add_shrine(23950, 850, "", "In the storm, the hound presses close against your knee.", "ch2_dog_bonded", Color("#F2B86B"), true, 1.0)

	# Z7: Monsoon Gale Flats & Offering Shrine (24800 - 28600)
	add_slab(25170, 950, 850, 920.0, Color("#1E100E"), Color("#5E2F2A"), "mud")
	add_windbreak(25560, 25700, 850)
	add_slab(26240, 960, 780)
	add_checkpoint(26380, 780, Color("#F2B86B"))
	add_shrine(26680, 780, "res://assets/sprites/ch2_lauhitya/echo_jasmine_garland.png",
		"Marigold and rice left for the river are spared your haste.", "ch2_spared_ferry_offering", Color("#F2B86B"), false, 0.85)
	add_bobbing_platform(27320, 820, 150, 12.0, 3.1, 0.0, true, Color("#241514"))
	add_bobbing_platform(27600, 820, 150, 12.0, 3.1, 1.0, false, Color("#2B1A19"))
	add_bobbing_platform(27880, 820, 150, 12.0, 3.1, 2.0, true, Color("#241514"))
	add_bobbing_platform(28160, 820, 150, 12.0, 3.1, 2.8, false, Color("#2B1A19"))
	add_slab(28430, 700, 830)
	add_checkpoint(28620, 830, Color("#F2B86B"))

	# Z8: Far Bank & Foothill Ascent (28600 - 32000)
	add_moving_raft(29130, 30560, 840, 240.0, 88.0, 5.0, 3.2, Color("#241612"))
	add_slab(30560, 620, 810)
	add_slab(31180, 340, 745)
	add_slab(31520, 980, 680)
	add_checkpoint(31620, 680, Color("#F2B86B"))
	add_exit_gate(31900, 680, Color("#6CEBE0"))


func _chapter_update(_delta: float, px: float, _py: float) -> void:
	var t := clampf(px / world_width, 0.0, 1.0)
	# 3-act monsoon sky & parallax evolution: muggy dusk -> crimson storm -> clearing amber bank
	var storm := sin(t * PI)
	if sky_mat:
		sky_mat.set_shader_parameter("color_top", Color("1B1418").lerp(Color("120B10"), storm).lerp(Color("221A20"), maxf(0.0, t - 0.65) * 2.5))
		sky_mat.set_shader_parameter("color_horizon", Color("9B4A3B").lerp(Color("682924"), storm).lerp(Color("C87B46"), maxf(0.0, t - 0.65) * 2.5))
	set_parallax_tint(
		Color(1.0, 0.94, 0.92).lerp(Color(0.76, 0.64, 0.68), storm),
		Color(1.0, 0.96, 0.94).lerp(Color(0.84, 0.76, 0.78), storm)
	)
