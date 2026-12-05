class_name SoundRowWidget
extends Control

signal sound_clicked(sound_key: String)

var state: MarketplaceState
var keys: Array[String] = ["A", "S", "D", "F"]
var _press_glow: Dictionary = {"A": 0.0, "S": 0.0, "D": 0.0, "F": 0.0}


func setup(market_state: MarketplaceState) -> void:
	state = market_state
	queue_redraw()


func set_active_keys(active: Array[String]) -> void:
	if active.is_empty():
		keys = ["A"]
	else:
		keys = active.duplicate()
	queue_redraw()


func trigger_key_glow(sound_key: String) -> void:
	if _press_glow.has(sound_key):
		_press_glow[sound_key] = 0.34
		queue_redraw()


func _process(delta: float) -> void:
	var any_active := false
	for k in _press_glow.keys():
		var v: float = float(_press_glow[k])
		if v > 0.0:
			_press_glow[k] = maxf(v - delta, 0.0)
			any_active = true
	if any_active:
		queue_redraw()


func _slot_center_x(idx: int) -> float:
	var count := maxi(keys.size(), 1)
	var spacing := minf(size.x / float(count), 64.0)
	var total_w := spacing * float(count)
	var start_x := (size.x - total_w) * 0.5
	return start_x + spacing * (float(idx) + 0.5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if keys.is_empty():
			return
		var best_idx := 0
		var best_dist := 9999.0
		for i in range(keys.size()):
			var d := absf(event.position.x - _slot_center_x(i))
			if d < best_dist:
				best_dist = d
				best_idx = i
		if best_dist <= 32.0:
			sound_clicked.emit(keys[best_idx])


func _draw() -> void:
	if state == null or keys.is_empty():
		return
	var cy := size.y * 0.5
	for i in range(keys.size()):
		var k: String = keys[i]
		var cx := _slot_center_x(i)
		var unlocked := state.unlocked_sounds.has(k)
		var col := state.get_sound_color(k) if unlocked else Color("#9A8F82")
		var glow_t: float = clampf(float(_press_glow.get(k, 0.0)) / 0.34, 0.0, 1.0)
		if glow_t > 0.0 and unlocked:
			var g_rad := 19.0 * (1.28 + (1.0 - glow_t) * 0.42)
			BeatBar.draw_sound_badge(
				self,
				Vector2(cx, cy),
				g_rad,
				k,
				col,
				Color.WHITE,
				true,
				Color(1.55, 1.48, 1.18, 0.48 * glow_t)
			)
			draw_arc(Vector2(cx, cy), g_rad + 2.0, 0.0, TAU, 24, Color(1.0, 0.94, 0.65, 0.55 * glow_t), 2.0)
		var scale_r := 19.0 * (1.0 + 0.14 * glow_t)
		var tint := Color(1.22, 1.18, 1.04, 1.0) if glow_t > 0.0 else Color.WHITE
		BeatBar.draw_sound_badge(self, Vector2(cx, cy), scale_r, k, col, Color("#3B281E"), unlocked, tint)
