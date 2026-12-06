class_name MarketplaceState
extends RefCounted

# Progression lock aktif: mulai dari Elder Trader, level selanjutnya terbuka berurutan,
# dan Bold Haggle terbuka berurutan (Lv 1 -> Lv 2 -> Lv 3 -> Lv 4) setelah semua 4 level Easy tamat.
const PLAYTEST_UNLOCK_ALL: bool = false

const SCORES_SAVE_PATH := "user://scores.json"

var items_db: Dictionary = {}
var sounds_db: Dictionary = {}
var audio_tuning: Dictionary = {}
var npcs: Array = []
var _item_tex_cache: Dictionary = {}

var current_item_id: String = "wooden_stick"
var unlocked_sounds: Array[String] = ["A"]
var completed_npcs: Dictionary = {}
var completed_bold_npcs: Dictionary = {}
var best_scores: Dictionary = {}
var selected_npc_index: int = 0
var has_reached_ending: bool = false


func load_data(json_path: String = "res://data/npcs.json") -> bool:
	var f := FileAccess.open(json_path, FileAccess.READ)
	if f == null:
		push_error("Failed to open NPC JSON: " + json_path)
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON root in " + json_path)
		return false
	items_db = parsed.get("items", {})
	sounds_db = parsed.get("sounds", {})
	audio_tuning = parsed.get("audio_tuning", {})
	npcs = parsed.get("npcs", [])
	reset_progress()
	load_scores()
	return true


func load_scores() -> void:
	if not FileAccess.file_exists(SCORES_SAVE_PATH):
		return
	var f := FileAccess.open(SCORES_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		best_scores = parsed


func save_scores() -> void:
	var f := FileAccess.open(SCORES_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(best_scores, "\t"))


func _base_level_id(score_key: String) -> String:
	if score_key.ends_with("_easy"):
		return score_key.substr(0, score_key.length() - 5)
	if score_key.ends_with("_bold"):
		return score_key.substr(0, score_key.length() - 5)
	return score_key


func get_level_best_score(npc_id: String) -> int:
	var best := 0
	for k in [npc_id, "%s_easy" % npc_id, "%s_bold" % npc_id]:
		var entry = best_scores.get(k, null)
		if typeof(entry) == TYPE_DICTIONARY:
			best = maxi(best, int(entry.get("score", 0)))
	return best


func record_score(npc_id: String, is_bold: bool, summary: Dictionary) -> bool:
	var key := "%s_%s" % [npc_id, "bold" if is_bold else "easy"]
	var new_score: int = int(summary.get("score", 0))
	var prev_level_best: int = get_level_best_score(npc_id)
	var prev_mode: Dictionary = best_scores.get(key, {})
	var prev_mode_score: int = int(prev_mode.get("score", -1))
	if new_score > prev_mode_score:
		best_scores[key] = {
			"score": new_score,
			"rank": String(summary.get("rank", "C")),
			"accuracy": float(summary.get("accuracy", 0.0)),
			"max_combo": int(summary.get("max_combo", 0)),
		}
		save_scores()
	return new_score > prev_level_best


func get_best_score(npc_id: String, is_bold: bool) -> Dictionary:
	var key := "%s_%s" % [npc_id, "bold" if is_bold else "easy"]
	return best_scores.get(key, {})


func get_total_career_score() -> int:
	# Count ONLY the single highest score per level (max across Easy & Bold) across all levels!
	var per_level_best: Dictionary = {}
	for k in best_scores.keys():
		var entry = best_scores[k]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var lvl_id := _base_level_id(String(k))
		var sc: int = int(entry.get("score", 0))
		per_level_best[lvl_id] = maxi(int(per_level_best.get(lvl_id, 0)), sc)
	var total := 0
	for lvl_id in per_level_best.keys():
		total += int(per_level_best[lvl_id])
	return total


func reset_progress() -> void:
	current_item_id = "wooden_stick"
	if PLAYTEST_UNLOCK_ALL:
		unlocked_sounds.assign(["A", "S", "D", "F"])
		has_reached_ending = true
	else:
		unlocked_sounds.assign(["A"])
		has_reached_ending = false
	completed_npcs.clear()
	completed_bold_npcs.clear()
	selected_npc_index = 0


func get_npc_index(npc_id: String) -> int:
	for i in range(npcs.size()):
		if String(npcs[i].get("npc_id", "")) == npc_id:
			return i
	return -1


func get_selected_npc() -> Dictionary:
	if npcs.is_empty():
		return {}
	return npcs[clampi(selected_npc_index, 0, npcs.size() - 1)]


func select_next() -> void:
	if npcs.is_empty():
		return
	selected_npc_index = (selected_npc_index + 1) % npcs.size()


func select_prev() -> void:
	if npcs.is_empty():
		return
	selected_npc_index = (selected_npc_index - 1 + npcs.size()) % npcs.size()


func has_completed_all_easy() -> bool:
	if npcs.is_empty():
		return false
	for npc in npcs:
		var nid := String(npc.get("npc_id", ""))
		if not completed_npcs.get(nid, false):
			return false
	return true


func can_negotiate_with(npc: Dictionary) -> bool:
	if PLAYTEST_UNLOCK_ALL:
		return true
	var npc_id: String = String(npc.get("npc_id", ""))
	if completed_npcs.get(npc_id, false):
		return true
	var idx := get_npc_index(npc_id)
	if idx <= 0:
		return idx == 0
	var prev_id := String(npcs[idx - 1].get("npc_id", ""))
	return completed_npcs.get(prev_id, false)


func can_bold_haggle_with(npc: Dictionary) -> bool:
	if PLAYTEST_UNLOCK_ALL:
		return true
	if not has_completed_all_easy():
		return false
	var npc_id: String = String(npc.get("npc_id", ""))
	if completed_bold_npcs.get(npc_id, false):
		return true
	var idx := get_npc_index(npc_id)
	if idx <= 0:
		return idx == 0
	var prev_id := String(npcs[idx - 1].get("npc_id", ""))
	return completed_bold_npcs.get(prev_id, false)


func get_bold_lock_reason(npc: Dictionary) -> String:
	if not has_completed_all_easy():
		return "🔒 CLEAR ALL 4 EASY LEVELS FIRST"
	var idx := get_npc_index(String(npc.get("npc_id", "")))
	if idx > 0:
		return "🔒 CLEAR LV %d BOLD HAGGLE FIRST" % idx
	return "🔒 LOCKED"


func is_npc_completed(npc_id: String) -> bool:
	return completed_npcs.get(npc_id, false)


func is_npc_bold_completed(npc_id: String) -> bool:
	return completed_bold_npcs.get(npc_id, false)


func has_completed_all_bold() -> bool:
	if npcs.is_empty():
		return false
	for npc in npcs:
		var nid := String(npc.get("npc_id", ""))
		if not completed_bold_npcs.get(nid, false):
			return false
	return true


func complete_npc(npc: Dictionary, is_bold: bool = false) -> Dictionary:
	var npc_id: String = npc.get("npc_id", "")
	var was_completed: bool = completed_npcs.get(npc_id, false)
	var was_bold_completed: bool = completed_bold_npcs.get(npc_id, false)
	var was_all_bold: bool = has_completed_all_bold()
	completed_npcs[npc_id] = true
	if is_bold:
		completed_bold_npcs[npc_id] = true
	var reward: String = npc.get("reward_item", "")
	var new_sound: String = npc.get("unlocks_sound", "")

	# Only grant item/sound progression on first-time clear so replaying Level 1 never downgrades progress
	if not was_completed:
		if reward != "":
			current_item_id = reward
		if new_sound != "" and not unlocked_sounds.has(new_sound):
			unlocked_sounds.append(new_sound)

		# Auto-advance selection to the next uncompleted Easy NPC
		for i in range(npcs.size()):
			var next_id: String = npcs[i].get("npc_id", "")
			if not completed_npcs.get(next_id, false) and can_negotiate_with(npcs[i]):
				selected_npc_index = i
				break
	elif is_bold and not was_bold_completed:
		# Auto-advance selection to the next newly unlocked Bold Haggle NPC!
		for i in range(npcs.size()):
			var next_id: String = npcs[i].get("npc_id", "")
			if not completed_bold_npcs.get(next_id, false) and can_bold_haggle_with(npcs[i]):
				selected_npc_index = i
				break

	var reached_end := (reward == "the_first_voice")
	if reached_end or has_completed_all_easy():
		has_reached_ending = true
	var now_all_bold := has_completed_all_bold()
	var trigger_ending := (reached_end and not was_completed) or (is_bold and now_all_bold and not was_all_bold)

	return {
		"reward_item": reward,
		"unlocked_sound": "" if was_completed else new_sound,
		"is_ending": trigger_ending,
		"all_bold_done": now_all_bold,
		"was_replay": was_completed
	}


func get_item_name(item_id: String) -> String:
	if items_db.has(item_id):
		return items_db[item_id].get("name", item_id)
	return item_id


func get_item_color(item_id: String) -> Color:
	if items_db.has(item_id):
		return Color.from_string(items_db[item_id].get("color", "#FFFFFF"), Color.WHITE)
	return Color.WHITE


func get_item_texture(item_id: String) -> Texture2D:
	if _item_tex_cache.has(item_id):
		return _item_tex_cache[item_id] as Texture2D
	var tex: Texture2D = null
	if items_db.has(item_id):
		var p := String(items_db[item_id].get("icon", ""))
		if p != "" and ResourceLoader.exists(p):
			tex = load(p) as Texture2D
	_item_tex_cache[item_id] = tex
	return tex


func get_sound_color(sound_key: String) -> Color:
	if sounds_db.has(sound_key):
		return Color.from_string(sounds_db[sound_key].get("color", "#FFFFFF"), Color.WHITE)
	return Color.WHITE


func get_sound_vowel(sound_key: String) -> String:
	if sounds_db.has(sound_key):
		return sounds_db[sound_key].get("vowel", sound_key)
	return sound_key
