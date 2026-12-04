class_name InputEvaluator
extends RefCounted

const PERFECT_WINDOW: float = 0.085 # ±85ms
const GOOD_WINDOW: float = 0.210    # ±210ms (widened slightly)
const EARLY_MISS_WINDOW: float = 0.255

enum Judgement { PERFECT, GOOD, MISS }


static func evaluate_press(sound_key: String, current_time: float, notes: Array) -> Dictionary:
	var best_idx := -1
	var best_abs := 999.0

	for i in range(notes.size()):
		var n: Dictionary = notes[i]
		if n.get("judged", false):
			continue
		var diff: float = absf(current_time - float(n["target_time"]))
		if diff < best_abs:
			best_abs = diff
			best_idx = i

	if best_idx == -1 or best_abs > EARLY_MISS_WINDOW:
		return {
			"judgement": Judgement.MISS,
			"reason": "EXTRA",
			"note_index": -1,
			"offset_ms": 0.0
		}

	var target_note: Dictionary = notes[best_idx]
	var offset_ms := (current_time - float(target_note["target_time"])) * 1000.0
	target_note["judged"] = true

	if best_abs > GOOD_WINDOW:
		target_note["result"] = "MISS"
		return {
			"judgement": Judgement.MISS,
			"reason": "EARLY" if offset_ms < 0.0 else "LATE",
			"note_index": best_idx,
			"offset_ms": offset_ms
		}

	if sound_key != String(target_note["sound"]):
		target_note["result"] = "MISS"
		return {
			"judgement": Judgement.MISS,
			"reason": "WRONG_KEY",
			"note_index": best_idx,
			"offset_ms": offset_ms
		}

	if best_abs <= PERFECT_WINDOW:
		target_note["result"] = "PERFECT"
		return {
			"judgement": Judgement.PERFECT,
			"reason": "OK",
			"note_index": best_idx,
			"offset_ms": offset_ms
		}

	target_note["result"] = "GOOD"
	return {
		"judgement": Judgement.GOOD,
		"reason": "OK",
		"note_index": best_idx,
		"offset_ms": offset_ms
	}


static func collect_expired_misses(current_time: float, notes: Array) -> Array[int]:
	var missed_indices: Array[int] = []
	for i in range(notes.size()):
		var n: Dictionary = notes[i]
		if n.get("judged", false):
			continue
		if current_time > float(n["target_time"]) + GOOD_WINDOW:
			n["judged"] = true
			n["result"] = "MISS"
			missed_indices.append(i)
	return missed_indices
