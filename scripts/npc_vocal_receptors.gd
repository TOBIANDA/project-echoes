class_name NpcVocalReceptors
extends Control

var state: MarketplaceState
var active_keys: Array[String] = ["A", "S", "D", "F"]
var _flash: Dictionary = {"A": 0.0, "S": 0.0, "D": 0.0, "F": 0.0}
var _active_turn: bool = false
var _ripples: Array[Dictionary] = []


func setup(market_state: MarketplaceState) -> void:
	state = market_state
	queue_redraw()


func set_active_keys(keys: Array[String]) -> void:
	if keys.is_empty():
		active_keys = ["A"]
	else:
		active_keys = keys.duplicate()
	_ripples.clear()
	queue_redraw()


func set_npc_turn_active(active: bool) -> void:
	_active_turn = active
	queue_redraw()


func trigger_vocal(sound_key: String) -> void:
	if _flash.has(sound_key):
		# Immediately dim any previously lit button so rapid 8th-note runs show the exact single clicked key crisply
		for k in _flash.keys():
			if k != sound_key and float(_flash[k]) > 0.05:
				_flash[k] = 0.05
		_flash[sound_key] = 0.28
		var idx := active_keys.find(sound_key)
		if idx >= 0:
			_ripples.append({"idx": idx, "t": 0.28, "max_t": 0.28, "col": state.get_sound_color(sound_key) if state != null else Color.WHITE})
		queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	for k in _flash.keys():
		var v: float = float(_flash[k])
		if v > 0.0:
			_flash[k] = maxf(v - delta, 0.0)
			dirty = true
	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i]["t"] = float(_ripples[i]["t"]) - delta
		if float(_ripples[i]["t"]) <= 0.0:
			_ripples.remove_at(i)
		dirty = true
	if dirty:
		queue_redraw()


func _slot_center_x(idx: int) -> float:
	var count := maxi(active_keys.size(), 1)
	var spacing := minf(size.x / float(count), 56.0)
	var total_w := spacing * float(count)
	var start_x := (size.x - total_w) * 0.5
	return start_x + spacing * (float(idx) + 0.5)


func _draw() -> void:
	if state == null or active_keys.is_empty():
		return
	var cy := size.y * 0.5
	var base_r := minf(19.0, size.y * 0.36)

	# Expanding FNF vocal wave rings (clean floating circles only — no box backing)
	for rp in _ripples:
		var r_idx: int = int(rp["idx"])
		if r_idx < 0 or r_idx >= active_keys.size():
			continue
		var rcx := _slot_center_x(r_idx)
		var prog := 1.0 - clampf(float(rp["t"]) / maxf(float(rp["max_t"]), 0.01), 0.0, 1.0)
		var rc: Color = rp["col"]
		draw_arc(Vector2(rcx, cy), base_r * (1.1 + prog * 1.4), 0.0, TAU, 28, Color(rc.r, rc.g, rc.b, (1.0 - prog) * 0.72), 2.5)

	for i in range(active_keys.size()):
		var k: String = active_keys[i]
		var cx := _slot_center_x(i)
		var col := state.get_sound_color(k)
		var t: float = clampf(float(_flash.get(k, 0.0)) / 0.28, 0.0, 1.0)

		if t > 0.0:
			var glow_r := base_r * (1.28 + (1.0 - t) * 0.48)
			BeatBar.draw_sound_badge(
				self,
				Vector2(cx, cy),
				glow_r,
				k,
				col,
				Color.WHITE,
				true,
				Color(1.60, 1.50, 1.18, 0.62 * t)
			)
			draw_arc(Vector2(cx, cy), glow_r + 2.5, 0.0, TAU, 28, Color(1.0, 0.94, 0.65, 0.85 * t), 2.4)

		var r := base_r * (1.0 + 0.30 * t)
		var idle_a := 0.74 if _active_turn else 0.30
		var tint := Color(1.36, 1.28, 1.08, 1.0) if t > 0.0 else Color(0.88, 0.85, 0.80, idle_a)
		BeatBar.draw_sound_badge(self, Vector2(cx, cy), r, k, col, Color.WHITE, true, tint)
