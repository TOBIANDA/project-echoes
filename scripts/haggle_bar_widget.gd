class_name HaggleBarWidget
extends Control

const BASE_BAR_PATH := "res://assets/drive/ASSET/dealing-bar/base-dealing-bar-fix.png"
const PIN_PATH := "res://assets/drive/ASSET/dealing-bar/pin-dealing-bar-fix.png"
const BASE_REGION := Rect2(9.0, 4.0, 984.0, 55.0)
const PIN_REGION := Rect2(41.0, 0.0, 19.0, 58.0)

static var _textures_loaded: bool = false
static var _base_tex: Texture2D = null
static var _pin_tex: Texture2D = null

var value: float = 0.50 # 0.0 .. 1.0
var danger_pulse: float = 0.0
var _beat_bump: float = 0.0
var _player_item_tex: Texture2D = null
var _npc_tex: Texture2D = null
var _npc_accent: Color = Color("#8E8C62")


static func _ensure_textures() -> void:
	if _textures_loaded:
		return
	_textures_loaded = true
	if ResourceLoader.exists(BASE_BAR_PATH):
		_base_tex = load(BASE_BAR_PATH) as Texture2D
	if ResourceLoader.exists(PIN_PATH):
		_pin_tex = load(PIN_PATH) as Texture2D


func set_duel_icons(player_item_tex: Texture2D, npc_portrait_tex: Texture2D, npc_accent: Color) -> void:
	_player_item_tex = player_item_tex
	_npc_tex = npc_portrait_tex
	_npc_accent = npc_accent
	queue_redraw()


func pulse_beat() -> void:
	_beat_bump = 1.0
	queue_redraw()


func set_haggle(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	if _beat_bump > 0.01:
		_beat_bump = lerpf(_beat_bump, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		dirty = true
	elif _beat_bump != 0.0:
		_beat_bump = 0.0
		dirty = true

	if value <= 0.22:
		danger_pulse += delta * 9.0
		dirty = true
	elif danger_pulse != 0.0:
		danger_pulse = 0.0
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	_ensure_textures()
	var w := size.x
	var h := size.y

	if _base_tex != null and _pin_tex != null:
		# Place the artist's 984x55 bar cleanly inside the lower portion of the widget
		# so the pin top head sits neatly above the bar edge just like example-dealing-bar-fix.png.
		var bar_h := clampf(h * 0.78, 36.0, 55.0)
		var bar_y := h - bar_h
		var bar_rect := Rect2(0.0, bar_y, w, bar_h)

		var bar_mod := Color.WHITE
		if value <= 0.22:
			var pulse := 0.5 + 0.5 * sin(danger_pulse)
			bar_mod = Color(1.0, 1.0 - 0.16 * pulse, 1.0 - 0.16 * pulse, 1.0)
		draw_texture_rect_region(_base_tex, bar_rect, BASE_REGION, bar_mod)

		# Pin scales proportionally to bar height (artist ratio: 58/55 height, 19/58 width)
		var pin_h := bar_h * (58.0 / 55.0)
		var pin_w := pin_h * (19.0 / 58.0)
		var pin_y := bar_y - (bar_h * (4.0 / 55.0))
		var nx := lerpf(w * 0.035, w * 0.965, clampf(value, 0.0, 1.0))
		var pin_rect := Rect2(nx - pin_w * 0.5, pin_y, pin_w, pin_h)
		draw_texture_rect_region(_pin_tex, pin_rect, PIN_REGION, Color.WHITE)

		# FNF-Style Bumping Duel Medallions flanking the needle!
		var cy := bar_y + bar_h * 0.5
		var tok_scale := 1.0 + _beat_bump * 0.22
		var tok_r := 18.0 * tok_scale
		var shake_x := (sin(danger_pulse * 3.5) * 3.0) if value <= 0.22 else 0.0

		# Left Token (Player Item)
		var p_cx := clampf(nx - 28.0, 26.0, w - 58.0) + shake_x
		draw_circle(Vector2(p_cx, cy), tok_r + 2.0, Color("#241914"))
		draw_circle(Vector2(p_cx, cy), tok_r, Color("#F6EFE2"))
		if _player_item_tex != null:
			var ir := tok_r * 0.78
			draw_texture_rect(_player_item_tex, Rect2(p_cx - ir, cy - ir, ir * 2.0, ir * 2.0), false)
		var p_ring := Color("#D94B4B") if value <= 0.22 else Color("#5E9E6B")
		draw_arc(Vector2(p_cx, cy), tok_r, 0.0, TAU, 24, p_ring, 2.4)

		# Right Token (NPC Head / Medallion)
		var n_cx := clampf(nx + 28.0, 58.0, w - 26.0) - shake_x
		draw_circle(Vector2(n_cx, cy), tok_r + 2.0, Color("#241914"))
		draw_circle(Vector2(n_cx, cy), tok_r, _npc_accent.lightened(0.35))
		if _npc_tex != null:
			var nw := float(_npc_tex.get_width())
			var nh := float(_npc_tex.get_height())
			var sq := minf(nw, nh) * 0.56
			var src_face := Rect2((nw - sq) * 0.5, nh * 0.08, sq, sq)
			var nr := tok_r * 0.80
			draw_texture_rect_region(_npc_tex, Rect2(n_cx - nr, cy - nr, nr * 2.0, nr * 2.0), src_face, Color.WHITE)
		draw_arc(Vector2(n_cx, cy), tok_r, 0.0, TAU, 24, Color("#D8A63A"), 2.4)

		# Crisp top pointer indicator above duel tokens so exact needle position is always clear
		draw_line(Vector2(nx, bar_y - 3.0), Vector2(nx, bar_y + bar_h + 2.0), Color("#241914"), 2.5)
		draw_polygon(PackedVector2Array([
			Vector2(nx, bar_y + 4.0),
			Vector2(nx - 7.0, bar_y - 7.0),
			Vector2(nx + 7.0, bar_y - 7.0),
		]), PackedColorArray([Color("#2B4478")]))
		return

	# Fallback wireframe if PNGs are missing
	var fb_y := 18.0
	var fb_h := h - 22.0
	var fb_rect := Rect2(0.0, fb_y, w, fb_h)
	draw_rect(fb_rect, Color("#EDE4D3"), true)
	draw_rect(Rect2(0.0, fb_y, w * 0.18, fb_h), Color("#D96B52"), true)
	draw_rect(Rect2(w * 0.82, fb_y, w * 0.18, fb_h), Color("#5E9E6B"), true)
	draw_rect(fb_rect, Color("#3B281E"), false, 3.0)
	var fb_nx := clampf(value, 0.02, 0.98) * w
	draw_line(Vector2(fb_nx, fb_y - 4.0), Vector2(fb_nx, fb_y + fb_h + 4.0), Color("#241914"), 4.5)
