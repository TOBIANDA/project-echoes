class_name NpcVocalReceptors
extends Control

const KEYS: Array[String] = ["A", "S", "D", "F"]

var state: MarketplaceState
var _flash: Dictionary = {"A": 0.0, "S": 0.0, "D": 0.0, "F": 0.0}
var _active_turn: bool = false
var _ripples: Array[Dictionary] = []


func setup(market_state: MarketplaceState) -> void:
	state = market_state
	queue_redraw()


func set_npc_turn_active(active: bool) -> void:
	_active_turn = active
	queue_redraw()


func trigger_vocal(sound_key: String) -> void:
	if _flash.has(sound_key):
		_flash[sound_key] = 0.42
		var idx := KEYS.find(sound_key)
		if idx >= 0:
			_ripples.append({"idx": idx, "t": 0.42, "max_t": 0.42, "col": state.get_sound_color(sound_key) if state != null else Color.WHITE})
		queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	for k in KEYS:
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


func _draw() -> void:
	if state == null:
		return
	var slot_w := size.x / 4.0
	var cy := size.y * 0.5
	var base_r := minf(slot_w * 0.34, size.y * 0.36)

	# Translucent dark pill backing so the 4 colored FNF circles pop crisply during NPC Solo Zoom
	var bg_alpha := 0.62 if _active_turn else 0.20
	draw_rect(Rect2(0.0, 2.0, size.x, size.y - 4.0), Color(0.09, 0.07, 0.06, bg_alpha), true)
	draw_rect(Rect2(0.0, 2.0, size.x, size.y - 4.0), Color(0.92, 0.78, 0.48, 0.65 if _active_turn else 0.16), false, 2.0)

	# Expanding FNF vocal wave rings
	for rp in _ripples:
		var r_idx: int = int(rp["idx"])
		var rcx := slot_w * (float(r_idx) + 0.5)
		var prog := 1.0 - clampf(float(rp["t"]) / maxf(float(rp["max_t"]), 0.01), 0.0, 1.0)
		var rc: Color = rp["col"]
		draw_arc(Vector2(rcx, cy), base_r * (1.1 + prog * 1.4), 0.0, TAU, 28, Color(rc.r, rc.g, rc.b, (1.0 - prog) * 0.72), 2.5)

	for i in range(4):
		var k: String = KEYS[i]
		var cx := slot_w * (float(i) + 0.5)
		var col := state.get_sound_color(k)
		var t: float = clampf(float(_flash.get(k, 0.0)) / 0.42, 0.0, 1.0)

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
		var idle_a := 0.68 if _active_turn else 0.25
		var tint := Color(1.36, 1.28, 1.08, 1.0) if t > 0.0 else Color(0.88, 0.85, 0.80, idle_a)
		BeatBar.draw_sound_badge(self, Vector2(cx, cy), r, k, col, Color.WHITE, true, tint)
