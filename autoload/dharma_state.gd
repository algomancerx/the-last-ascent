extends Node

const SAVE_PATH := "user://ascent_save.json"
const SAVE_TMP_PATH := "user://ascent_save.json.tmp"

var has_save: bool = false
var current_chapter: int = 1
var unlocked_chapter: int = 1
var checkpoint_x: float = 420.0
var total_playtime_sec: float = 0.0
var game_completed: bool = false

# Chapter 1 silent flags (Hastinapura)
var ch1_crown_laid: bool = false
var ch1_diya_lit: bool = false
var ch1_waited_for_dog: bool = false
var ch1_total_pauses_with_dog: int = 0
var ch1_completed: bool = false

# Chapter 2 silent flags (Lauhitya: The Red River)
var ch2_sheltered_lantern: bool = false
var ch2_spared_ferry_offering: bool = false
var ch2_dog_bonded: bool = false
var ch2_completed: bool = false

# Chapter 3 silent flags (Submerged Dwaraka)
var ch3_spared_trapped_vessel: bool = false
var ch3_bowed_at_gandiva: bool = false
var ch3_completed: bool = false

# Chapter 4 silent flags (Himavat: Cedar & Snow)
var ch4_shared_ember_with_dog: bool = false
var ch4_honored_fallen_pilgrim: bool = false
var ch4_completed: bool = false

# Chapter 5 silent flags (Valukarnava & Meru)
var ch5_paused_for_fallen_relic: bool = false
var ch5_shared_warmth_at_shelter: bool = false
var ch5_stones_honored: int = 0
var ch5_stones_honored_ids: Array[String] = []
var ch5_completed: bool = false

# Chapter 6 choices (Svarga & Naraka)
var ch6_dog_choice: String = "" # "protected" or "abandoned"
var ch6_naraka_choice: String = "" # "stayed" or "left_alone"
var ch6_echoes_heard: int = 0
var ch6_completed: bool = false

# Per-chapter checkpoint memory
var chapter_checkpoints: Dictionary = {
	"1": 420.0,
	"2": 200.0,
	"3": 300.0,
	"4": 180.0,
	"5": 120.0,
	"6": 180.0,
}

signal dharma_updated


func _ready() -> void:
	load_progress()


func _process(delta: float) -> void:
	if has_save and not game_completed and not get_tree().paused:
		total_playtime_sec += delta


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if has_save:
			save_progress()


func start_new_game() -> void:
	has_save = true
	current_chapter = 1
	unlocked_chapter = maxi(unlocked_chapter, 1)
	checkpoint_x = 420.0
	total_playtime_sec = 0.0
	game_completed = false
	ch1_crown_laid = false
	ch1_diya_lit = false
	ch1_waited_for_dog = false
	ch1_total_pauses_with_dog = 0
	ch1_completed = false
	ch2_sheltered_lantern = false
	ch2_spared_ferry_offering = false
	ch2_dog_bonded = false
	ch2_completed = false
	ch3_spared_trapped_vessel = false
	ch3_bowed_at_gandiva = false
	ch3_completed = false
	ch4_shared_ember_with_dog = false
	ch4_honored_fallen_pilgrim = false
	ch4_completed = false
	ch5_paused_for_fallen_relic = false
	ch5_shared_warmth_at_shelter = false
	ch5_stones_honored = 0
	ch5_stones_honored_ids.clear()
	ch5_completed = false
	ch6_dog_choice = ""
	ch6_naraka_choice = ""
	ch6_echoes_heard = 0
	ch6_completed = false
	chapter_checkpoints = {
		"1": 420.0,
		"2": 200.0,
		"3": 300.0,
		"4": 180.0,
		"5": 120.0,
		"6": 180.0,
	}
	save_progress()
	dharma_updated.emit()


func reset_chapter_1() -> void:
	current_chapter = 1
	checkpoint_x = 420.0
	chapter_checkpoints["1"] = 420.0
	ch1_crown_laid = false
	ch1_diya_lit = false
	ch1_waited_for_dog = false
	ch1_total_pauses_with_dog = 0
	ch1_completed = false
	has_save = true
	save_progress()
	dharma_updated.emit()


func set_chapter(ch: int, reset_cp: bool = false) -> void:
	var c := clampi(ch, 1, 6)
	current_chapter = c
	unlocked_chapter = maxi(unlocked_chapter, c)
	var default_cp := 420.0
	if c == 2:
		default_cp = 200.0
	elif c == 3:
		default_cp = 300.0
	elif c == 4:
		default_cp = 180.0
	elif c == 5:
		default_cp = 120.0
	elif c == 6:
		default_cp = 180.0
	if reset_cp:
		chapter_checkpoints[str(c)] = default_cp
	checkpoint_x = float(chapter_checkpoints.get(str(c), default_cp))
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_checkpoint(ch: int, x_pos: float) -> void:
	var key := str(clampi(ch, 1, 6))
	var prev := float(chapter_checkpoints.get(key, 0.0))
	if x_pos > prev:
		chapter_checkpoints[key] = x_pos
		if current_chapter == ch:
			checkpoint_x = x_pos
		has_save = true
		save_progress()


func get_checkpoint(ch: int) -> float:
	var key := str(clampi(ch, 1, 6))
	return float(chapter_checkpoints.get(key, 180.0))


func set_flag(flag_name: String, value: Variant) -> void:
	if flag_name in self:
		set(flag_name, value)
		has_save = true
		save_progress()
		dharma_updated.emit()


func honor_meru_stone(stone_id: String) -> void:
	if stone_id == "" or stone_id in ch5_stones_honored_ids:
		return
	ch5_stones_honored_ids.append(stone_id)
	ch5_stones_honored = mini(5, ch5_stones_honored_ids.size())
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_crown_laid() -> void:
	if ch1_crown_laid:
		return
	ch1_crown_laid = true
	checkpoint_x = maxf(checkpoint_x, 1280.0)
	chapter_checkpoints["1"] = checkpoint_x
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_diya_lit() -> void:
	if ch1_diya_lit:
		return
	ch1_diya_lit = true
	checkpoint_x = maxf(checkpoint_x, 5400.0)
	chapter_checkpoints["1"] = checkpoint_x
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_waited_for_dog() -> void:
	if ch1_waited_for_dog:
		return
	ch1_waited_for_dog = true
	checkpoint_x = maxf(checkpoint_x, 5800.0)
	chapter_checkpoints["1"] = checkpoint_x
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
	unlocked_chapter = maxi(unlocked_chapter, 2)
	has_save = true
	save_progress()
	dharma_updated.emit()


func record_chapter_completed(ch: int) -> void:
	var c := clampi(ch, 1, 6)
	match c:
		1:
			ch1_completed = true
		2:
			ch2_completed = true
		3:
			ch3_completed = true
		4:
			ch4_completed = true
		5:
			ch5_completed = true
		6:
			ch6_completed = true
			game_completed = true
	if c < 6:
		unlocked_chapter = maxi(unlocked_chapter, c + 1)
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
	var score := get_dharma_score()
	if score >= 70:
		return 1.0
	if score >= 40:
		return 0.25
	return -0.65


func get_dharma_score() -> int:
	# Normalized 0..100 score across silent acts in Chapters 1-5 (including Meru resting stones)
	var pts := 0
	if ch1_diya_lit:
		pts += 8
	if ch1_waited_for_dog:
		pts += 8
	if ch2_sheltered_lantern:
		pts += 8
	if ch2_spared_ferry_offering:
		pts += 8
	if ch2_dog_bonded:
		pts += 5
	if ch3_spared_trapped_vessel:
		pts += 8
	if ch3_bowed_at_gandiva:
		pts += 8
	if ch4_shared_ember_with_dog:
		pts += 8
	if ch4_honored_fallen_pilgrim:
		pts += 8
	if ch5_paused_for_fallen_relic:
		pts += 8
	if ch5_shared_warmth_at_shelter:
		pts += 8
	pts += mini(5, ch5_stones_honored) * 3 # Up to +15 for honoring all 5 Pandava resting stones
	return mini(100, pts)


func get_ending_id() -> String:
	var score := get_dharma_score()
	if ch6_dog_choice == "protected" and ch6_naraka_choice == "stayed" and (score >= 55 or ch5_stones_honored >= 4):
		return "radiant_dharma"
	if ch6_dog_choice == "protected" or ch6_naraka_choice == "stayed":
		return "merciful_ascent"
	return "solitary_crown"


func get_ending_meta() -> Dictionary:
	var eid := get_ending_id()
	if eid == "radiant_dharma":
		return {
			"id": eid,
			"title": "DAWN BEYOND THE MOUNTAIN",
			"whisper": "You carried no crown into the light, only the vow that none walk alone.",
		}
	elif eid == "merciful_ascent":
		return {
			"id": eid,
			"title": "A QUIET EMBER IN THE SKY",
			"whisper": "The gate opened, yet half your shadow lingered in the ash.",
		}
	return {
		"id": eid,
		"title": "THE EMPTY GOLDEN HALL",
		"whisper": "You reached the throne untouched by grief, and found no voice to answer yours.",
	}


func get_formatted_playtime() -> String:
	var total := int(round(total_playtime_sec))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func save_progress() -> void:
	var payload := {
		"has_save": has_save,
		"current_chapter": current_chapter,
		"unlocked_chapter": unlocked_chapter,
		"checkpoint_x": checkpoint_x,
		"total_playtime_sec": total_playtime_sec,
		"game_completed": game_completed,
		"chapter_checkpoints": chapter_checkpoints,
		"ch1_crown_laid": ch1_crown_laid,
		"ch1_diya_lit": ch1_diya_lit,
		"ch1_waited_for_dog": ch1_waited_for_dog,
		"ch1_total_pauses_with_dog": ch1_total_pauses_with_dog,
		"ch1_completed": ch1_completed,
		"ch2_sheltered_lantern": ch2_sheltered_lantern,
		"ch2_spared_ferry_offering": ch2_spared_ferry_offering,
		"ch2_dog_bonded": ch2_dog_bonded,
		"ch2_completed": ch2_completed,
		"ch3_spared_trapped_vessel": ch3_spared_trapped_vessel,
		"ch3_bowed_at_gandiva": ch3_bowed_at_gandiva,
		"ch3_completed": ch3_completed,
		"ch4_shared_ember_with_dog": ch4_shared_ember_with_dog,
		"ch4_honored_fallen_pilgrim": ch4_honored_fallen_pilgrim,
		"ch4_completed": ch4_completed,
		"ch5_paused_for_fallen_relic": ch5_paused_for_fallen_relic,
		"ch5_shared_warmth_at_shelter": ch5_shared_warmth_at_shelter,
		"ch5_stones_honored": ch5_stones_honored,
		"ch5_stones_honored_ids": ch5_stones_honored_ids,
		"ch5_completed": ch5_completed,
		"ch6_dog_choice": ch6_dog_choice,
		"ch6_naraka_choice": ch6_naraka_choice,
		"ch6_echoes_heard": ch6_echoes_heard,
		"ch6_completed": ch6_completed,
	}
	# Atomic write: flush to temp file first, then rename so mobile OS kills never corrupt save
	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.flush()
		f.close()
		var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP_PATH)
		var abs_dst := ProjectSettings.globalize_path(SAVE_PATH)
		var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err != OK:
			var fallback := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			if fallback:
				fallback.store_string(JSON.stringify(payload, "\t"))
				fallback.close()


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
	current_chapter = clampi(int(parsed.get("current_chapter", 1)), 1, 6)
	unlocked_chapter = clampi(int(parsed.get("unlocked_chapter", 1)), 1, 6)
	checkpoint_x = float(parsed.get("checkpoint_x", 420.0))
	total_playtime_sec = float(parsed.get("total_playtime_sec", 0.0))
	game_completed = bool(parsed.get("game_completed", false))
	if typeof(parsed.get("chapter_checkpoints")) == TYPE_DICTIONARY:
		chapter_checkpoints = parsed.get("chapter_checkpoints")
	ch1_crown_laid = bool(parsed.get("ch1_crown_laid", false))
	ch1_diya_lit = bool(parsed.get("ch1_diya_lit", false))
	ch1_waited_for_dog = bool(parsed.get("ch1_waited_for_dog", false))
	ch1_total_pauses_with_dog = int(parsed.get("ch1_total_pauses_with_dog", 0))
	ch1_completed = bool(parsed.get("ch1_completed", false))
	ch2_sheltered_lantern = bool(parsed.get("ch2_sheltered_lantern", false))
	ch2_spared_ferry_offering = bool(parsed.get("ch2_spared_ferry_offering", false))
	ch2_dog_bonded = bool(parsed.get("ch2_dog_bonded", false))
	ch2_completed = bool(parsed.get("ch2_completed", false))
	ch3_spared_trapped_vessel = bool(parsed.get("ch3_spared_trapped_vessel", false))
	ch3_bowed_at_gandiva = bool(parsed.get("ch3_bowed_at_gandiva", false))
	ch3_completed = bool(parsed.get("ch3_completed", false))
	ch4_shared_ember_with_dog = bool(parsed.get("ch4_shared_ember_with_dog", false))
	ch4_honored_fallen_pilgrim = bool(parsed.get("ch4_honored_fallen_pilgrim", false))
	ch4_completed = bool(parsed.get("ch4_completed", false))
	ch5_paused_for_fallen_relic = bool(parsed.get("ch5_paused_for_fallen_relic", false))
	ch5_shared_warmth_at_shelter = bool(parsed.get("ch5_shared_warmth_at_shelter", false))
	ch5_stones_honored = int(parsed.get("ch5_stones_honored", 0))
	ch5_stones_honored_ids.clear()
	var saved_ids = parsed.get("ch5_stones_honored_ids", [])
	if typeof(saved_ids) == TYPE_ARRAY:
		for sid in saved_ids:
			ch5_stones_honored_ids.append(str(sid))
	ch5_completed = bool(parsed.get("ch5_completed", false))
	ch6_dog_choice = str(parsed.get("ch6_dog_choice", ""))
	ch6_naraka_choice = str(parsed.get("ch6_naraka_choice", ""))
	ch6_echoes_heard = int(parsed.get("ch6_echoes_heard", 0))
	ch6_completed = bool(parsed.get("ch6_completed", false))
