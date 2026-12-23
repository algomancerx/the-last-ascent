extends Node

const SETTINGS_PATH := "user://settings.cfg"

# Base trim offsets matching default_bus_layout.tres so sliders never boost Ambience +5.5 dB too hot
const BASE_BUS_DB := {
	"Master": 0.0,
	"Music": -3.0,
	"Ambience": -8.0,
	"SFX": -1.5,
}

var master_volume: float = 0.90
var music_volume: float = 0.85
var ambience_volume: float = 0.88
var sfx_volume: float = 0.90
var haptics_enabled: bool = true
var touch_hints_enabled: bool = true
var reduce_motion: bool = false
var left_handed: bool = false
var high_contrast_subtitles: bool = true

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
	ambience_volume = clampf(float(cfg.get_value("audio", "ambience", 0.88)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 0.90)), 0.0, 1.0)
	haptics_enabled = bool(cfg.get_value("gameplay", "haptics", true))
	touch_hints_enabled = bool(cfg.get_value("gameplay", "touch_hints", true))
	reduce_motion = bool(cfg.get_value("accessibility", "reduce_motion", false))
	left_handed = bool(cfg.get_value("accessibility", "left_handed", false))
	high_contrast_subtitles = bool(cfg.get_value("accessibility", "high_contrast_subtitles", true))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "ambience", ambience_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("gameplay", "haptics", haptics_enabled)
	cfg.set_value("gameplay", "touch_hints", touch_hints_enabled)
	cfg.set_value("accessibility", "reduce_motion", reduce_motion)
	cfg.set_value("accessibility", "left_handed", left_handed)
	cfg.set_value("accessibility", "high_contrast_subtitles", high_contrast_subtitles)
	cfg.save(SETTINGS_PATH)
	apply_audio_buses()
	settings_changed.emit()


func apply_audio_buses() -> void:
	_set_bus_linear("Master", master_volume)
	_set_bus_linear("Music", music_volume)
	_set_bus_linear("Ambience", ambience_volume)
	_set_bus_linear("SFX", sfx_volume)


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if linear <= 0.005:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		var base_trim: float = float(BASE_BUS_DB.get(bus_name, 0.0))
		AudioServer.set_bus_volume_db(idx, base_trim + linear_to_db(linear))


func trigger_haptic(duration_ms: int = 24) -> void:
	if haptics_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)
