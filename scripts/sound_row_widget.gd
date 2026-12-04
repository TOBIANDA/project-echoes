class_name SoundRowWidget
extends Control

signal sound_clicked(sound_key: String)

var state: MarketplaceState
var keys: Array[String] = ["A", "S", "D", "F"]
var _press_glow: Dictionary = {"A": 0.0, "S": 0.0, "D": 0.0, "F": 0.0}


func setup(market_state: MarketplaceState) -> void:
	state = market_state
	queue_redraw()


func trigger_key_glow(sound_key: String) -> void:
	if _press_glow.has(sound_key):
		_press_glow[sound_key] = 0.34
		queue_redraw()


func _process(delta: float) -> void:
	var any_active := false
	for k in keys:
		var v: float = float(_press_glow[k])
		if v > 0.0:
			_press_glow[k] = maxf(v - delta, 0.0)
			any_active = true
	if any_active:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot_w := size.x / 4.0
		var idx := clampi(int(event.position.x / slot_w), 0, 3)
		sound_clicked.emit(keys[idx])


func _draw() -> void:
	if state == null:
		return
	var slot_w := size.x / 4.0
	var cy := size.y * 0.5
	for i in range(4):
		var k: String = keys[i]
		var cx := slot_w * (float(i) + 0.5)
		var unlocked := state.unlocked_sounds.has(k)
		var col := state.get_sound_color(k) if unlocked else Color("#9A8F82")
		var glow_t: float = clampf(float(_press_glow.get(k, 0.0)) / 0.34, 0.0, 1.0)
		if glow_t > 0.0 and unlocked:
			# Layered textured glow halo using the same voice-emblem sprite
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
