extends Node

var _music_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _sea_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_cache: Dictionary = {}

var _music_target_db: float = -12.0
var _music_duck_db: float = 0.0
var _wind_target_db: float = -16.0
var _wind_filter_target_hz: float = 1100.0
var _was_muted_before_bg: bool = false

const SFX_POOL_SIZE := 10
const SFX_PATHS := {
	"step_01": "res://assets/audio/sfx/sfx_step_stone_01.wav",
	"step_02": "res://assets/audio/sfx/sfx_step_stone_02.wav",
	"step_03": "res://assets/audio/sfx/sfx_step_stone_03.wav",
	"step_04": "res://assets/audio/sfx/sfx_step_stone_04.wav",
	"dog_paw_01": "res://assets/audio/sfx/sfx_dog_paw_01.wav",
	"dog_paw_02": "res://assets/audio/sfx/sfx_dog_paw_02.wav",
	"jump_cloth": "res://assets/audio/sfx/sfx_jump_cloth.wav",
	"land_stone": "res://assets/audio/sfx/sfx_land_stone.wav",
	"crown_chime": "res://assets/audio/sfx/sfx_crown_chime.wav",
	"diya_relight": "res://assets/audio/sfx/sfx_diya_relight.wav",
	"stone_slide": "res://assets/audio/sfx/sfx_stone_slide.wav",
	"dog_bark_soft": "res://assets/audio/sfx/sfx_dog_bark_soft.wav",
	"dog_whimper_far": "res://assets/audio/sfx/sfx_dog_whimper_far.wav",
	"ui_tick": "res://assets/audio/sfx/sfx_ui_tick.wav",
	"ui_begin_swell": "res://assets/audio/sfx/sfx_ui_begin_swell.wav",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.volume_db = -14.0
	add_child(_music_player)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.bus = &"Ambience"
	_wind_player.volume_db = -18.0
	add_child(_wind_player)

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
	_play_looping_ogg(_music_player, "res://assets/audio/music/ch1_hastinapura_loop.ogg")
	_play_looping_ogg(_wind_player, "res://assets/audio/ambience/amb_twilight_wind.ogg")
	_music_target_db = -12.0 if title_mode else -4.5
	_wind_target_db = -17.0 if title_mode else -13.5


func set_gameplay_mix(active: bool) -> void:
	_music_target_db = -4.5 if active else -12.5
	_wind_target_db = -13.0 if active else -17.5


func set_wind_openness(openness: float) -> void:
	var t := clampf(openness, 0.0, 1.0)
	_wind_target_db = lerpf(-18.0, -10.0, t)
	_wind_filter_target_hz = lerpf(560.0, 2400.0, t)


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
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % SFX_POOL_SIZE
	player.stream = _sfx_cache[key]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	player.play()


func play_footstep() -> void:
	var keys := ["step_01", "step_02", "step_03", "step_04"]
	var k: String = keys[randi() % keys.size()]
	play_sfx(k, randf_range(-6.0, -3.0), 0.90, 1.10)


func play_dog_paw() -> void:
	var k := "dog_paw_01" if (randi() % 2 == 0) else "dog_paw_02"
	play_sfx(k, randf_range(-14.0, -10.5), 1.12, 1.32)


func _play_looping_ogg(player: AudioStreamPlayer, res_path: String) -> void:
	if not ResourceLoader.exists(res_path):
		return
	var stream := load(res_path)
	if stream is AudioStreamOggVorbis:
		var ogg := stream.duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		ogg.loop_offset = 0.0
		stream = ogg
	player.stream = stream
	if not player.playing:
		player.play()


func _process(delta: float) -> void:
	var smooth := 1.0 - exp(-2.4 * delta)
	_music_player.volume_db = lerpf(_music_player.volume_db, _music_target_db + _music_duck_db, smooth)
	_wind_player.volume_db = lerpf(_wind_player.volume_db, _wind_target_db, smooth)

	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx != -1 and AudioServer.get_bus_effect_count(amb_idx) > 0:
		var fx := AudioServer.get_bus_effect(amb_idx, 0)
		if fx is AudioEffectLowPassFilter:
			fx.cutoff_hz = lerpf(fx.cutoff_hz, _wind_filter_target_hz, smooth)


func _notification(what: int) -> void:
	# Clean Android lifecycle handling: never leak audio on incoming call or screen lock
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		var master_idx := AudioServer.get_bus_index("Master")
		if master_idx != -1:
			_was_muted_before_bg = AudioServer.is_bus_mute(master_idx)
			AudioServer.set_bus_mute(master_idx, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		var master_idx := AudioServer.get_bus_index("Master")
		if master_idx != -1 and not _was_muted_before_bg:
			SettingsManager.apply_audio_buses()
