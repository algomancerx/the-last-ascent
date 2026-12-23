extends Node

const SAVE_PATH := "user://ascent_save.json"

var has_save: bool = false
var current_chapter: int = 1
var checkpoint_x: float = 420.0

# Silent UI-free Chapter 1 Dharma flags
var ch1_crown_laid: bool = false
var ch1_diya_lit: bool = false
var ch1_waited_for_dog: bool = false
var ch1_total_pauses_with_dog: int = 0
var ch1_completed: bool = false

signal dharma_updated


func _ready() -> void:
	load_progress()


func reset_chapter_1() -> void:
	current_chapter = 1
	checkpoint_x = 420.0
	ch1_crown_laid = false
	ch1_diya_lit = false
	ch1_waited_for_dog = false
	ch1_total_pauses_with_dog = 0
	ch1_completed = false
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_crown_laid() -> void:
	if ch1_crown_laid:
		return
	ch1_crown_laid = true
	checkpoint_x = maxf(checkpoint_x, 1280.0)
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_diya_lit() -> void:
	if ch1_diya_lit:
		return
	ch1_diya_lit = true
	checkpoint_x = maxf(checkpoint_x, 5400.0)
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_waited_for_dog() -> void:
	if ch1_waited_for_dog:
		return
	ch1_waited_for_dog = true
	checkpoint_x = maxf(checkpoint_x, 5800.0)
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_pause_with_dog() -> void:
	ch1_total_pauses_with_dog += 1
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_ch1_completed() -> void:
	ch1_completed = true
	has_save = true
	save_progress()
	dharma_updated.emit()


func get_ch1_alignment() -> String:
	if ch1_diya_lit and ch1_waited_for_dog:
		return "compassionate"
	if ch1_diya_lit or ch1_waited_for_dog or ch1_total_pauses_with_dog >= 2:
		return "partial"
	return "detached"


func get_dharma_warmth() -> float:
	var align := get_ch1_alignment()
	if align == "compassionate":
		return 1.0
	if align == "partial":
		return 0.15
	return -0.75


func save_progress() -> void:
	var payload := {
		"has_save": has_save,
		"current_chapter": current_chapter,
		"checkpoint_x": checkpoint_x,
		"ch1_crown_laid": ch1_crown_laid,
		"ch1_diya_lit": ch1_diya_lit,
		"ch1_waited_for_dog": ch1_waited_for_dog,
		"ch1_total_pauses_with_dog": ch1_total_pauses_with_dog,
		"ch1_completed": ch1_completed,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		has_save = false
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	has_save = bool(parsed.get("has_save", false))
	current_chapter = int(parsed.get("current_chapter", 1))
	checkpoint_x = float(parsed.get("checkpoint_x", 420.0))
	ch1_crown_laid = bool(parsed.get("ch1_crown_laid", false))
	ch1_diya_lit = bool(parsed.get("ch1_diya_lit", false))
	ch1_waited_for_dog = bool(parsed.get("ch1_waited_for_dog", false))
	ch1_total_pauses_with_dog = int(parsed.get("ch1_total_pauses_with_dog", 0))
	ch1_completed = bool(parsed.get("ch1_completed", false))
