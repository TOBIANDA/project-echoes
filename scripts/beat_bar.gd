class_name BeatBar
extends Control

const TRACK_BASE_PATH := "res://assets/drive/ASSET/voice-track/voice-track-base.png"
const TRACK_OUTLINE_PATH := "res://assets/drive/ASSET/voice-track/voice-track-outline-clean.png"
const TRACK_REGION := Rect2(33.0, 70.0, 2920.0, 384.0)
# Black hit line in voice-track-outline.png is at x=401.5 in the 3000px canvas -> (401.5 - 33.0) / 2920.0
const TRACK_HIT_RATIO := 0.1262

const EMBLEM_LEFT_REGION := Rect2(1570.0, 56.0, 187.0, 375.0)
const EMBLEM_RIGHT_REGION := Rect2(1757.0, 56.0, 187.0, 375.0)
const EMBLEM_MID_REGION := Rect2(1474.0, 57.0, 282.0, 374.0)

const KEY_TO_EMBLEM_IDX := {
	"A": 1,
	"S": 2,
	"D": 3,
	"F": 4,
}

static var _textures_loaded: bool = false
static var _track_base_tex: Texture2D = null
static var _track_outline_tex: Texture2D = null
static var _emblem_left: Dictionary = {}
static var _emblem_mid: Dictionary = {}
static var _emblem_right: Dictionary = {}

var manager: NegotiationManager
var clock: RhythmClock
var state: MarketplaceState

var show_elder_hint: bool = false
var _key_glow_timer: float = 0.0
var _key_glow_duration: float = 0.34
var _key_glow_key: String = "A"
var _key_glow_quality: String = "HIT"


func trigger_key_glow(sound_key: String, quality: String = "HIT") -> void:
	_key_glow_key = sound_key
	_key_glow_quality = quality
	_key_glow_timer = _key_glow_duration
	queue_redraw()


static func _ensure_textures() -> void:
	if _textures_loaded:
		return
	_textures_loaded = true
	if ResourceLoader.exists(TRACK_BASE_PATH):
		_track_base_tex = load(TRACK_BASE_PATH) as Texture2D
	if ResourceLoader.exists(TRACK_OUTLINE_PATH):
		_track_outline_tex = load(TRACK_OUTLINE_PATH) as Texture2D
	for i in range(1, 5):
		var base := "res://assets/drive/ASSET/voice-track/voice-emblem/voice-emblem-%d-" % i
		if ResourceLoader.exists(base + "left.png"):
			_emblem_left[i] = load(base + "left.png") as Texture2D
		if ResourceLoader.exists(base + "mid.png"):
			_emblem_mid[i] = load(base + "mid.png") as Texture2D
		if ResourceLoader.exists(base + "right.png"):
			_emblem_right[i] = load(base + "right.png") as Texture2D


func setup(neg_manager: NegotiationManager, rhythm_clock: RhythmClock, market_state: MarketplaceState) -> void:
	_ensure_textures()
	manager = neg_manager
	clock = rhythm_clock
	state = market_state


func _process(delta: float) -> void:
	if _key_glow_timer > 0.0:
		_key_glow_timer = maxf(_key_glow_timer - delta, 0.0)
	if visible:
		queue_redraw()


static func draw_sound_badge(canvas: CanvasItem, center: Vector2, radius: float, sound_key: String, fill_col: Color, outline_col: Color, unlocked: bool = true, tint: Color = Color.WHITE, pill_extra_w: float = 0.0) -> void:
	_ensure_textures()
	var font: Font = ThemeDB.fallback_font
	if canvas is Control:
		var ctrl_font := (canvas as Control).get_theme_default_font()
		if ctrl_font != null:
			font = ctrl_font

	var emblem_idx: int = int(KEY_TO_EMBLEM_IDX.get(sound_key, 1))
	var tex_l: Texture2D = _emblem_left.get(emblem_idx, null) as Texture2D
	var tex_m: Texture2D = _emblem_mid.get(emblem_idx, null) as Texture2D
	var tex_r: Texture2D = _emblem_right.get(emblem_idx, null) as Texture2D

	if tex_l != null and tex_r != null:
		var diameter := radius * 2.0
		var half_w := radius
		var extra := maxf(pill_extra_w, 0.0)
		var mod := tint if unlocked else Color(0.55, 0.50, 0.46, 0.52)

		var left_rect := Rect2(center.x - half_w - extra * 0.5, center.y - radius, half_w + 0.5, diameter)
		var right_rect := Rect2(center.x + extra * 0.5 - 0.5, center.y - radius, half_w + 0.5, diameter)
		if extra > 0.5 and tex_m != null:
			var mid_rect := Rect2(center.x - extra * 0.5 - 0.5, center.y - radius, extra + 1.0, diameter)
			canvas.draw_texture_rect_region(tex_m, mid_rect, EMBLEM_MID_REGION, mod)
		canvas.draw_texture_rect_region(tex_l, left_rect, EMBLEM_LEFT_REGION, mod)
		canvas.draw_texture_rect_region(tex_r, right_rect, EMBLEM_RIGHT_REGION, mod)
	else:
		# Fallback wireframe badge if PNG missing
		var alpha := 1.0 if unlocked else 0.35
		var fcol := Color(fill_col.r, fill_col.g, fill_col.b, alpha)
		var ocol := Color(outline_col.r, outline_col.g, outline_col.b, 0.95 if unlocked else 0.45)
		canvas.draw_circle(center, radius, fcol)
		canvas.draw_arc(center, radius, 0.0, TAU, 28, ocol, 2.5)

	var badge_char := sound_key if unlocked else "?"
	var font_size := int(clampf(radius * 0.92, 16.0, 28.0))
	var text_col := Color.WHITE if unlocked else Color(0.95, 0.91, 0.86, 0.78)
	var shadow_col := Color(0.12, 0.08, 0.05, 0.65 if unlocked else 0.35)
	var text_box_w := radius * 2.2
	var baseline_y := center.y + float(font_size) * 0.34
	canvas.draw_string(font, Vector2(center.x - text_box_w * 0.5 + 1.5, baseline_y + 1.5), badge_char, HORIZONTAL_ALIGNMENT_CENTER, text_box_w, font_size, shadow_col)
	canvas.draw_string(font, Vector2(center.x - text_box_w * 0.5, baseline_y), badge_char, HORIZONTAL_ALIGNMENT_CENTER, text_box_w, font_size, text_col)


func _draw() -> void:
	_ensure_textures()
	var w := size.x
	var h := size.y
	var top_pad := 28.0
	var box_rect := Rect2(0.0, top_pad, w, h - top_pad)

	# Inner usable track area (inside the golden outline frame)
	var inset_x := box_rect.size.x * 0.012
	var inset_y := box_rect.size.y * 0.10
	var lane_rect := Rect2(
		box_rect.position.x + inset_x,
		box_rect.position.y + inset_y,
		box_rect.size.x - inset_x * 2.0,
		box_rect.size.y - inset_y * 2.0
	)

	# Hit line aligned pixel-perfectly to the artist's black line in voice-track-outline.png
	var hit_x := box_rect.position.x + box_rect.size.x * TRACK_HIT_RATIO
	var visible_beats := 3.6
	var pixels_per_beat := (lane_rect.end.x - hit_x - 24.0) / visible_beats

	# 1. Artist Voice-Track Paper Base + Golden Outline + Hit Zone
	if _track_base_tex != null and _track_outline_tex != null:
		draw_texture_rect_region(_track_base_tex, box_rect, TRACK_REGION, Color.WHITE)
		draw_texture_rect_region(_track_outline_tex, box_rect, TRACK_REGION, Color.WHITE)
	else:
		draw_rect(box_rect, Color("#F6EFE2"), true)
		draw_rect(box_rect, Color("#D89E1C"), false, 3.0)
		draw_line(Vector2(hit_x, lane_rect.position.y), Vector2(hit_x, lane_rect.end.y), Color("#241914"), 4.0)

	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	draw_string(font, Vector2(4.0, 20.0), "TMPT BEAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#F6EFE2"))

	if manager == null or clock == null or state == null:
		return

	var current_beat := clock.get_current_beat()
	var is_player_turn := (manager.phase == NegotiationManager.Phase.PLAYER_TURN)
	var track_cy := box_rect.position.y + box_rect.size.y * 0.5

	# 2. Subtle scrolling beat gridlines inside the paper track
	var first_b := int(floor(current_beat))
	for b in range(first_b, first_b + 5):
		var bx := hit_x + (float(b) - current_beat) * pixels_per_beat
		if bx >= lane_rect.position.x + 8.0 and bx <= lane_rect.end.x - 8.0:
			var is_bar := (b >= 0 and (b % 4) == 0)
			var line_col := Color(0.42, 0.34, 0.25, 0.36) if is_bar else Color(0.42, 0.34, 0.25, 0.18)
			draw_line(Vector2(bx, lane_rect.position.y), Vector2(bx, lane_rect.end.y), line_col, 2.0 if is_bar else 1.2)

	# Determine next upcoming PLAYER key for floating [KEY] hint badge above Hit Zone
	var next_key := "A"
	for n in manager.player_notes:
		if not n.get("judged", false):
			next_key = String(n["sound"])
			break

	# Floating [KEY] badge right above the Hit Zone
	var hint_rect := Rect2(hit_x - 24.0, 0.0, 48.0, 24.0)
	var hint_bg := state.get_sound_color(next_key) if is_player_turn else Color("#694B33")
	draw_rect(hint_rect, hint_bg, true)
	draw_rect(hint_rect, Color.WHITE, false, 1.5)
	draw_string(font, Vector2(hit_x - 24.0, 17.0), "[%s]" % next_key, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 14, Color.WHITE)

	# 3. Draw ONLY Player notes on the rail using artist voice-emblem sprites
	var base_radius := clampf(lane_rect.size.y * 0.33, 24.0, 32.0)

	# 2b. Textured glow effect at the Hit Zone whenever A/S/D/F is pressed!
	if _key_glow_timer > 0.0:
		var gt := clampf(_key_glow_timer / maxf(_key_glow_duration, 0.01), 0.0, 1.0)
		var ease_t := gt * gt
		var glow_idx: int = int(KEY_TO_EMBLEM_IDX.get(_key_glow_key, 1))
		var g_tex_l: Texture2D = _emblem_left.get(glow_idx, null) as Texture2D
		var g_tex_m: Texture2D = _emblem_mid.get(glow_idx, null) as Texture2D
		var g_tex_r: Texture2D = _emblem_right.get(glow_idx, null) as Texture2D
		var glow_tint := Color(1.45, 1.38, 1.10, 0.56 * gt)
		var halo_col := Color(1.0, 0.94, 0.68, 0.42 * gt)
		if _key_glow_quality == "MISS":
			glow_tint = Color(1.35, 0.52, 0.48, 0.46 * gt)
			halo_col = Color(0.95, 0.36, 0.32, 0.34 * gt)
		elif _key_glow_quality == "PERFECT":
			glow_tint = Color(1.65, 1.52, 1.05, 0.68 * gt)
			halo_col = Color(1.0, 0.92, 0.52, 0.52 * gt)

		# Vertical luminous hit-line flash inside the track
		draw_rect(
			Rect2(hit_x - 22.0 * (1.2 - 0.3 * gt), lane_rect.position.y, 44.0 * (1.2 - 0.3 * gt), lane_rect.size.y),
			Color(halo_col.r, halo_col.g, halo_col.b, halo_col.a * 0.45),
			true
		)

		# Layered textured emblem glow (outer soft bloom + inner crisp burst)
		if g_tex_l != null and g_tex_r != null:
			for layer in range(2):
				var expand := (1.42 + (1.0 - gt) * 0.55) if layer == 0 else (1.16 + (1.0 - gt) * 0.25)
				var g_rad := base_radius * expand
				var g_diam := g_rad * 2.0
				var g_extra := 12.0 * expand
				var l_alpha := glow_tint.a * (0.42 if layer == 0 else 0.85)
				var l_mod := Color(glow_tint.r, glow_tint.g, glow_tint.b, l_alpha)
				var l_rect := Rect2(hit_x - g_rad - g_extra * 0.5, track_cy - g_rad, g_rad + 0.5, g_diam)
				var r_rect := Rect2(hit_x + g_extra * 0.5 - 0.5, track_cy - g_rad, g_rad + 0.5, g_diam)
				if g_tex_m != null:
					var m_rect := Rect2(hit_x - g_extra * 0.5 - 0.5, track_cy - g_rad, g_extra + 1.0, g_diam)
					draw_texture_rect_region(g_tex_m, m_rect, EMBLEM_MID_REGION, l_mod)
				draw_texture_rect_region(g_tex_l, l_rect, EMBLEM_LEFT_REGION, l_mod)
				draw_texture_rect_region(g_tex_r, r_rect, EMBLEM_RIGHT_REGION, l_mod)

		# Expanding ripple ring around Hit Zone center
		var ring_r := base_radius * (1.05 + (1.0 - ease_t) * 0.95)
		draw_arc(Vector2(hit_x, track_cy), ring_r, 0.0, TAU, 32, Color(halo_col.r, halo_col.g, halo_col.b, halo_col.a * 0.9), 2.5)

	for n in manager.player_notes:
		var abs_beat := float(n["abs_beat"])
		var beat_diff := abs_beat - current_beat
		var nx := hit_x + beat_diff * pixels_per_beat
		if nx < lane_rect.position.x + 14.0 or nx > lane_rect.end.x - 14.0:
			continue

		var sound_key := String(n["sound"])
		var col := state.get_sound_color(sound_key)
		var radius := base_radius
		var tint := Color.WHITE
		var res := String(n.get("result", ""))
		if res == "PERFECT":
			tint = Color(1.22, 1.18, 0.92, 1.0)
			radius = base_radius * 1.12
		elif res == "GOOD":
			tint = Color(1.06, 1.08, 1.02, 1.0)
		elif res == "MISS":
			tint = Color(0.62, 0.36, 0.36, 0.78)
			radius = base_radius * 0.84

		draw_sound_badge(self, Vector2(nx, track_cy), radius, sound_key, col, Color.WHITE, true, tint, 10.0)

	# Extra tutorial prompt on Elder Trader Round 1
	if show_elder_hint and is_player_turn and manager.current_round_idx == 0:
		var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.01)
		draw_string(
			font,
			Vector2(hit_x + 40.0, 20.0),
			"← TEKAN [%s] SAAT NOT MASUK GARIS!" % next_key,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			14,
			Color(1.0, 0.92, 0.45, pulse)
		)
