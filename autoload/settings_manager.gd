extends Node

const SETTINGS_PATH := "user://settings.cfg"

var master_volume: float = 0.90
var music_volume: float = 0.85
var sfx_volume: float = 0.90
var haptics_enabled: bool = true
var touch_hints_enabled: bool = true

signal settings_changed


func _ready() -> void:
	load_settings()
	apply_audio_buses()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master", 0.90)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", 0.85)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 0.90)), 0.0, 1.0)
	haptics_enabled = bool(cfg.get_value("gameplay", "haptics", true))
	touch_hints_enabled = bool(cfg.get_value("gameplay", "touch_hints", true))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("gameplay", "haptics", haptics_enabled)
	cfg.set_value("gameplay", "touch_hints", touch_hints_enabled)
	cfg.save(SETTINGS_PATH)
	apply_audio_buses()
	settings_changed.emit()


func apply_audio_buses() -> void:
	_set_bus_linear("Master", master_volume)
	_set_bus_linear("Music", music_volume)
	_set_bus_linear("Ambience", music_volume * 0.88)
	_set_bus_linear("SFX", sfx_volume)


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if linear <= 0.005:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear))


func trigger_haptic(duration_ms: int = 24) -> void:
	if haptics_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)
