class_name NpcVocalReceptors
extends Control

const KEYS: Array[String] = ["A", "S", "D", "F"]

var state: MarketplaceState
var _flash: Dictionary = {"A": 0.0, "S": 0.0, "D": 0.0, "F": 0.0}
var _active_turn: bool = false


func setup(market_state: MarketplaceState) -> void:
	state = market_state
	queue_redraw()


func set_npc_turn_active(active: bool) -> void:
	_active_turn = active
	queue_redraw()


func trigger_vocal(sound_key: String) -> void:
	if _flash.has(sound_key):
		_flash[sound_key] = 0.38
		queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	for k in KEYS:
		var v: float = float(_flash[k])
		if v > 0.0:
			_flash[k] = maxf(v - delta, 0.0)
			dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if state == null:
		return
	var slot_w := size.x / 4.0
	var cy := size.y * 0.5
	var base_r := minf(slot_w * 0.34, size.y * 0.34)

	# Subtle translucent dark pill backing so the 4 colored circles pop cleanly over any background
	var bg_alpha := 0.52 if _active_turn else 0.24
	draw_rect(Rect2(0.0, 4.0, size.x, size.y - 8.0), Color(0.10, 0.08, 0.07, bg_alpha), true)
	draw_rect(Rect2(0.0, 4.0, size.x, size.y - 8.0), Color(0.85, 0.72, 0.48, 0.45 if _active_turn else 0.18), false, 1.8)

	for i in range(4):
		var k: String = KEYS[i]
		var cx := slot_w * (float(i) + 0.5)
		var col := state.get_sound_color(k)
		var t: float = clampf(float(_flash.get(k, 0.0)) / 0.38, 0.0, 1.0)

		if t > 0.0:
			# Textured outer bloom + expanding ring when NPC sings this note!
			var glow_r := base_r * (1.28 + (1.0 - t) * 0.48)
			BeatBar.draw_sound_badge(
				self,
				Vector2(cx, cy),
				glow_r,
				k,
				col,
				Color.WHITE,
				true,
				Color(1.55, 1.48, 1.18, 0.55 * t)
			)
			draw_arc(Vector2(cx, cy), glow_r + 2.5, 0.0, TAU, 28, Color(1.0, 0.94, 0.65, 0.75 * t), 2.2)

		var r := base_r * (1.0 + 0.26 * t)
		var idle_a := 0.58 if _active_turn else 0.28
		var tint := Color(1.32, 1.26, 1.08, 1.0) if t > 0.0 else Color(0.85, 0.82, 0.78, idle_a)
		BeatBar.draw_sound_badge(self, Vector2(cx, cy), r, k, col, Color.WHITE, true, tint)
