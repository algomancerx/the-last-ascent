extends Node

# Dual A/B decks for seamless equal-power crossfades between chapters/overrides
var _music_decks: Array[AudioStreamPlayer] = []
var _music_active_idx: int = 0
var _music_xfade: float = 1.0 # 1.0 = fully on active deck

var _wind_decks: Array[AudioStreamPlayer] = []
var _wind_active_idx: int = 0
var _wind_xfade: float = 1.0

var _sea_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_cache: Dictionary = {}
var _sfx_last_ms: Dictionary = {}

var _music_target_db: float = -12.0
var _music_duck_db: float = 0.0
var _wind_target_db: float = -16.0
var _wind_filter_target_hz: float = 1100.0
var _resume_fade: float = 1.0
var _soundscape_active: bool = false
var _in_background: bool = false
var _watchdog_timer: float = 0.0
var current_surface: String = "stone"

var _active_music_path: String = MUSIC_CH1_PATH
var _active_amb_path: String = WIND_CH1_PATH

const MUSIC_CH1_PATH := "res://assets/audio/music/ch1_hastinapura_loop.ogg"
const WIND_CH1_PATH := "res://assets/audio/ambience/amb_twilight_wind.ogg"
const XFADE_DURATION := 1.8
const SFX_MIN_COOLDOWN_MS := 45

const CHAPTER_MUSIC := {
	1: "res://assets/audio/music/ch1_hastinapura_loop.ogg",
	2: "res://assets/audio/music/ch2_lauhitya_loop.ogg",
	3: "res://assets/audio/music/ch3_dwaraka_loop.ogg",
	4: "res://assets/audio/music/ch4_himavat_loop.ogg",
	5: "res://assets/audio/music/ch5_meru_loop.ogg",
	6: "res://assets/audio/music/ch6_svarga_loop.ogg",
}

const CHAPTER_AMBIENCE := {
	1: "res://assets/audio/ambience/amb_twilight_wind.ogg",
	2: "res://assets/audio/ambience/amb_monsoon_river.ogg",
	3: "res://assets/audio/ambience/amb_sea_vault.ogg",
	4: "res://assets/audio/ambience/amb_blizzard_wind.ogg",
	5: "res://assets/audio/ambience/amb_meru_altitude.ogg",
	6: "res://assets/audio/ambience/amb_svarga_stillness.ogg",
}

const CHAPTER_REVERB := {
	1: {"room": 0.42, "wet": 0.14},
	2: {"room": 0.36, "wet": 0.12},
	3: {"room": 0.78, "wet": 0.28},
	4: {"room": 0.30, "wet": 0.10},
	5: {"room": 0.56, "wet": 0.20},
	6: {"room": 0.68, "wet": 0.26},
}

const SFX_POOL_SIZE := 12
const SFX_PATHS := {
	"step_01": "res://assets/audio/sfx/sfx_step_stone_01.wav",
	"step_02": "res://assets/audio/sfx/sfx_step_stone_02.wav",
	"step_03": "res://assets/audio/sfx/sfx_step_stone_03.wav",
	"step_04": "res://assets/audio/sfx/sfx_step_stone_04.wav",
	"dog_paw_01": "res://assets/audio/sfx/sfx_dog_paw_01.wav",
	"dog_paw_02": "res://assets/audio/sfx/sfx_dog_paw_02.wav",
	"jump_cloth": "res://assets/audio/sfx/sfx_jump_cloth.wav",
	"land_stone": "res://assets/audio/sfx/sfx_land_stone.wav",
	"land_mud": "res://assets/audio/sfx/sfx_land_mud.wav",
	"land_ice": "res://assets/audio/sfx/sfx_land_ice.wav",
	"land_water": "res://assets/audio/sfx/sfx_land_water.wav",
	"land_cloud": "res://assets/audio/sfx/sfx_land_cloud.wav",
	"crown_chime": "res://assets/audio/sfx/sfx_crown_chime.wav",
	"diya_relight": "res://assets/audio/sfx/sfx_diya_relight.wav",
	"stone_slide": "res://assets/audio/sfx/sfx_stone_slide.wav",
	"dog_bark_soft": "res://assets/audio/sfx/sfx_dog_bark_soft.wav",
	"dog_whimper_far": "res://assets/audio/sfx/sfx_dog_whimper_far.wav",
	"ui_tick": "res://assets/audio/sfx/sfx_ui_tick.wav",
	"ui_begin_swell": "res://assets/audio/sfx/sfx_ui_begin_swell.wav",
	# Biome SFX for Chapters 2-6
	"conch_bell": "res://assets/audio/sfx/sfx_conch_bell.wav",
	"geyser_whoosh": "res://assets/audio/sfx/sfx_geyser_whoosh.wav",
	"water_splash": "res://assets/audio/sfx/sfx_water_splash.wav",
	"slate_crack": "res://assets/audio/sfx/sfx_slate_crack.wav",
	"mirage_ping": "res://assets/audio/sfx/sfx_mirage_ping.wav",
	"boulder_rumble": "res://assets/audio/sfx/sfx_boulder_rumble.wav",
	"brazier_ignite": "res://assets/audio/sfx/sfx_brazier_ignite.wav",
	"chariot_gong": "res://assets/audio/sfx/sfx_chariot_gong.wav",
	"cloud_chime": "res://assets/audio/sfx/sfx_cloud_chime.wav",
	"naraka_drone": "res://assets/audio/sfx/sfx_naraka_drone.wav",
	"dawn_chord": "res://assets/audio/sfx/sfx_dawn_chord.wav",
	"shrine_whisper": "res://assets/audio/sfx/sfx_shrine_whisper.wav",
	"step_mud": "res://assets/audio/sfx/sfx_step_mud.wav",
	"step_mud_02": "res://assets/audio/sfx/sfx_step_mud_02.wav",
	"step_mud_03": "res://assets/audio/sfx/sfx_step_mud_03.wav",
	"step_ice": "res://assets/audio/sfx/sfx_step_ice.wav",
	"step_ice_02": "res://assets/audio/sfx/sfx_step_ice_02.wav",
	"step_ice_03": "res://assets/audio/sfx/sfx_step_ice_03.wav",
	"step_water": "res://assets/audio/sfx/sfx_step_water.wav",
	"step_water_02": "res://assets/audio/sfx/sfx_step_water_02.wav",
	"step_water_03": "res://assets/audio/sfx/sfx_step_water_03.wav",
	"step_cloud": "res://assets/audio/sfx/sfx_step_cloud.wav",
	"step_cloud_02": "res://assets/audio/sfx/sfx_step_cloud_02.wav",
	"step_cloud_03": "res://assets/audio/sfx/sfx_step_cloud_03.wav",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	for i in range(2):
		var mp := AudioStreamPlayer.new()
		mp.bus = &"Music"
		mp.volume_db = -60.0 if i == 1 else -14.0
		mp.finished.connect(_on_music_finished.bind(i))
		add_child(mp)
		_music_decks.append(mp)

		var wp := AudioStreamPlayer.new()
		wp.bus = &"Ambience"
		wp.volume_db = -60.0 if i == 1 else -18.0
		wp.finished.connect(_on_wind_finished.bind(i))
		add_child(wp)
		_wind_decks.append(wp)

	_sea_player = AudioStreamPlayer.new()
	_sea_player.bus = &"Ambience"
	_sea_player.volume_db = -40.0
	add_child(_sea_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_sfx_cache[key] = load(path)


func start_chapter_1_soundscape(title_mode: bool = true) -> void:
	play_chapter_soundscape(1, title_mode)


func play_chapter_soundscape(chapter_num: int, title_mode: bool = false) -> void:
	var c := clampi(chapter_num, 1, 6)
	var m_path: String = CHAPTER_MUSIC.get(c, MUSIC_CH1_PATH)
	var a_path: String = CHAPTER_AMBIENCE.get(c, WIND_CH1_PATH)
	if not ResourceLoader.exists(m_path):
		m_path = MUSIC_CH1_PATH
	if not ResourceLoader.exists(a_path):
		a_path = WIND_CH1_PATH
	_soundscape_active = true
	_in_background = false
	SettingsManager.apply_audio_buses()
	var rev: Dictionary = CHAPTER_REVERB.get(c, {"room": 0.42, "wet": 0.14})
	set_biome_reverb(float(rev["room"]), float(rev["wet"]))
	_crossfade_music(m_path)
	_crossfade_wind(a_path)
	_music_target_db = -12.0 if title_mode else -4.5
	_wind_target_db = -17.0 if title_mode else -13.0


func set_biome_reverb(room_size: float, wet: float) -> void:
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx != -1 and AudioServer.get_bus_effect_count(sfx_idx) > 0:
		var fx := AudioServer.get_bus_effect(sfx_idx, 0)
		if fx is AudioEffectReverb:
			fx.room_size = clampf(room_size, 0.05, 0.95)
			fx.wet = clampf(wet, 0.02, 0.55)


func set_music_override(res_path: String, target_db: float = -4.5) -> void:
	if not ResourceLoader.exists(res_path):
		return
	_music_target_db = target_db
	_crossfade_music(res_path)


func set_gameplay_mix(active: bool) -> void:
	_music_target_db = -4.5 if active else -12.5
	_wind_target_db = -13.0 if active else -17.5


func set_wind_openness(openness: float) -> void:
	var t := clampf(openness, 0.0, 1.0)
	_wind_target_db = lerpf(-18.0, -9.0, t)
	_wind_filter_target_hz = lerpf(560.0, 2600.0, t)


func play_eastern_sea_teaser() -> void:
	var path := "res://assets/audio/ambience/amb_eastern_sea_teaser.ogg"
	if not ResourceLoader.exists(path):
		return
	var stream := load(path)
	_sea_player.stream = stream
	_sea_player.volume_db = -26.0
	_sea_player.play()
	var tw := create_tween()
	tw.tween_property(_sea_player, "volume_db", -9.0, 2.8)


func duck_music_for_beat(duck_db: float = -4.5, hold_sec: float = 1.4, recover_sec: float = 2.6) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_music_duck_db", duck_db, 0.45)
	tw.tween_interval(hold_sec)
	tw.tween_property(self, "_music_duck_db", 0.0, recover_sec)


func play_sfx(key: String, volume_db: float = 0.0, pitch_min: float = 1.0, pitch_max: float = 1.0) -> void:
	if not _sfx_cache.has(key):
		return
	var now_ms := Time.get_ticks_msec()
	var prev_ms: int = int(_sfx_last_ms.get(key, 0))
	if now_ms - prev_ms < SFX_MIN_COOLDOWN_MS:
		return
	_sfx_last_ms[key] = now_ms
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % SFX_POOL_SIZE
	player.stream = _sfx_cache[key]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	player.play()


func _pick_cached(keys: Array[String], fallback: String) -> String:
	var avail: Array[String] = []
	for k in keys:
		if _sfx_cache.has(k):
			avail.append(k)
	if avail.is_empty():
		return fallback
	return avail[randi() % avail.size()]


func play_footstep() -> void:
	if current_surface == "mud":
		play_sfx(_pick_cached(["step_mud", "step_mud_02", "step_mud_03"], "step_01"), randf_range(-5.5, -2.5), 0.88, 1.12)
		return
	if current_surface == "ice":
		play_sfx(_pick_cached(["step_ice", "step_ice_02", "step_ice_03"], "step_01"), randf_range(-7.0, -4.0), 0.92, 1.14)
		return
	if current_surface == "water":
		play_sfx(_pick_cached(["step_water", "step_water_02", "step_water_03"], "step_01"), randf_range(-5.5, -3.0), 0.90, 1.12)
		return
	if current_surface == "cloud":
		play_sfx(_pick_cached(["step_cloud", "step_cloud_02", "step_cloud_03"], "step_01"), randf_range(-9.5, -6.5), 0.94, 1.08)
		return
	var keys: Array[String] = ["step_01", "step_02", "step_03", "step_04"]
	play_sfx(keys[randi() % keys.size()], randf_range(-6.0, -3.0), 0.90, 1.10)


func play_land_sfx(impact: float = 0.6) -> void:
	var imp := clampf(impact, 0.15, 1.0)
	var vol := lerpf(-17.0, -4.0, imp)
	var key := "land_stone"
	if current_surface == "mud" and _sfx_cache.has("land_mud"):
		key = "land_mud"
	elif current_surface == "ice" and _sfx_cache.has("land_ice"):
		key = "land_ice"
	elif current_surface == "water" and _sfx_cache.has("land_water"):
		key = "land_water"
	elif current_surface == "cloud" and _sfx_cache.has("land_cloud"):
		key = "land_cloud"
	play_sfx(key, vol, lerpf(1.06, 0.88, imp), lerpf(1.12, 0.96, imp))


func play_dog_paw(distance_atten: float = 1.0) -> void:
	var k := "dog_paw_01" if (randi() % 2 == 0) else "dog_paw_02"
	var atten_db := lerpf(-12.0, 0.0, clampf(distance_atten, 0.0, 1.0))
	play_sfx(k, randf_range(-14.5, -11.0) + atten_db, 1.12, 1.32)


func _crossfade_music(res_path: String) -> void:
	if not ResourceLoader.exists(res_path):
		return
	var cur := _music_decks[_music_active_idx]
	if cur.stream != null and cur.stream.resource_path == res_path:
		_active_music_path = res_path
		if not cur.playing:
			cur.play()
		return
	_active_music_path = res_path
	if not cur.playing:
		_load_looping_ogg(cur, res_path)
		_music_xfade = 1.0
		return
	_music_active_idx = 1 - _music_active_idx
	var nxt := _music_decks[_music_active_idx]
	_load_looping_ogg(nxt, res_path)
	nxt.volume_db = -60.0
	_music_xfade = 0.0


func _crossfade_wind(res_path: String) -> void:
	if not ResourceLoader.exists(res_path):
		return
	var cur := _wind_decks[_wind_active_idx]
	if cur.stream != null and cur.stream.resource_path == res_path:
		_active_amb_path = res_path
		if not cur.playing:
			cur.play()
		return
	_active_amb_path = res_path
	if not cur.playing:
		_load_looping_ogg(cur, res_path)
		_wind_xfade = 1.0
		return
	_wind_active_idx = 1 - _wind_active_idx
	var nxt := _wind_decks[_wind_active_idx]
	_load_looping_ogg(nxt, res_path)
	nxt.volume_db = -60.0
	_wind_xfade = 0.0


func _load_looping_ogg(player: AudioStreamPlayer, res_path: String) -> void:
	var stream := load(res_path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
		(stream as AudioStreamOggVorbis).loop_offset = 0.0
	player.stream = stream
	player.play()


func _on_music_finished(deck_idx: int) -> void:
	if _soundscape_active and not _in_background and deck_idx == _music_active_idx:
		_load_looping_ogg(_music_decks[deck_idx], _active_music_path)


func _on_wind_finished(deck_idx: int) -> void:
	if _soundscape_active and not _in_background and deck_idx == _wind_active_idx:
		_load_looping_ogg(_wind_decks[deck_idx], _active_amb_path)


func _process(delta: float) -> void:
	var smooth := 1.0 - exp(-2.4 * delta)
	_resume_fade = minf(1.0, _resume_fade + delta * 4.0)
	var resume_db := linear_to_db(maxf(0.01, _resume_fade))

	# Equal-power A/B crossfade for Music
	_music_xfade = minf(1.0, _music_xfade + delta / XFADE_DURATION)
	var m_in := _music_decks[_music_active_idx]
	var m_out := _music_decks[1 - _music_active_idx]
	var m_base := _music_target_db + _music_duck_db + resume_db
	if _music_xfade >= 0.999:
		m_in.volume_db = lerpf(m_in.volume_db, m_base, smooth)
		if m_out.playing:
			m_out.stop()
	else:
		var g_in := sin(_music_xfade * PI * 0.5)
		var g_out := cos(_music_xfade * PI * 0.5)
		m_in.volume_db = m_base + linear_to_db(maxf(0.001, g_in))
		m_out.volume_db = m_base + linear_to_db(maxf(0.001, g_out))

	# Equal-power A/B crossfade for Ambience
	_wind_xfade = minf(1.0, _wind_xfade + delta / XFADE_DURATION)
	var w_in := _wind_decks[_wind_active_idx]
	var w_out := _wind_decks[1 - _wind_active_idx]
	var w_base := _wind_target_db + resume_db
	if _wind_xfade >= 0.999:
		w_in.volume_db = lerpf(w_in.volume_db, w_base, smooth)
		if w_out.playing:
			w_out.stop()
	else:
		var wg_in := sin(_wind_xfade * PI * 0.5)
		var wg_out := cos(_wind_xfade * PI * 0.5)
		w_in.volume_db = w_base + linear_to_db(maxf(0.001, wg_in))
		w_out.volume_db = w_base + linear_to_db(maxf(0.001, wg_out))

	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx != -1 and AudioServer.get_bus_effect_count(amb_idx) > 0:
		var fx := AudioServer.get_bus_effect(amb_idx, 0)
		if fx is AudioEffectLowPassFilter:
			fx.cutoff_hz = lerpf(fx.cutoff_hz, _wind_filter_target_hz, smooth)

	if _soundscape_active and not _in_background:
		_watchdog_timer += delta
		if _watchdog_timer >= 0.75:
			_watchdog_timer = 0.0
			if not m_in.playing:
				_load_looping_ogg(m_in, _active_music_path)
			if not w_in.playing:
				_load_looping_ogg(w_in, _active_amb_path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if not _in_background:
			_in_background = true
			var master_idx := AudioServer.get_bus_index("Master")
			if master_idx != -1:
				AudioServer.set_bus_mute(master_idx, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_in_background = false
		_resume_fade = 0.02
		SettingsManager.apply_audio_buses()
		if _soundscape_active:
			var m_in := _music_decks[_music_active_idx]
			var w_in := _wind_decks[_wind_active_idx]
			if not m_in.playing:
				_load_looping_ogg(m_in, _active_music_path)
			if not w_in.playing:
				_load_looping_ogg(w_in, _active_amb_path)
