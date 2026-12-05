class_name MarketplaceState
extends RefCounted

# Fase uji coba: buka semua level & suara agar mudah dites.
# Ubah ke false sebelum export/build .exe untuk publish!
const PLAYTEST_UNLOCK_ALL: bool = true

var items_db: Dictionary = {}
var sounds_db: Dictionary = {}
var npcs: Array = []
var _item_tex_cache: Dictionary = {}

var current_item_id: String = "wooden_stick"
var unlocked_sounds: Array[String] = ["A"]
var completed_npcs: Dictionary = {}
var completed_bold_npcs: Dictionary = {}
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
	npcs = parsed.get("npcs", [])
	reset_progress()
	return true


func reset_progress() -> void:
	current_item_id = "wooden_stick"
	if PLAYTEST_UNLOCK_ALL:
		unlocked_sounds.assign(["A", "S", "D", "F"])
		has_reached_ending = true
	else:
		unlocked_sounds.assign(["A"])
	completed_npcs.clear()
	completed_bold_npcs.clear()
	selected_npc_index = 0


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


func can_negotiate_with(npc: Dictionary) -> bool:
	if PLAYTEST_UNLOCK_ALL:
		return true
	var npc_id: String = npc.get("npc_id", "")
	# Allow replaying any already-completed NPC at any time
	if completed_npcs.get(npc_id, false):
		return true
	return current_item_id == npc.get("required_item", "")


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

		# Auto-advance selection to the next uncompleted NPC
		for i in range(npcs.size()):
			var next_id: String = npcs[i].get("npc_id", "")
			if not completed_npcs.get(next_id, false) and current_item_id == npcs[i].get("required_item", ""):
				selected_npc_index = i
				break

	var reached_end := (reward == "the_first_voice")
	if reached_end:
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
