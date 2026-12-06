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
var _splashes: Array[Dictionary] = []
var _fever_time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func trigger_key_glow(sound_key: String, quality: String = "HIT") -> void:
	_key_glow_key = sound_key
	_key_glow_quality = quality
	_key_glow_timer = _key_glow_duration
	if quality == "PERFECT":
		spawn_splash(sound_key, 10)
	elif quality == "SUSTAIN":
		spawn_splash(sound_key, 3)
	queue_redraw()


func spawn_splash(sound_key: String, count: int = 8) -> void:
	var col: Color = state.get_sound_color(sound_key) if state != null else Color("#FFE066")
	for i in range(count):
		var ang := (float(i) / float(maxi(count, 1))) * TAU + _rng.randf_range(-0.35, 0.35)
		var spd := _rng.randf_range(95.0, 210.0)
		_splashes.append({
			"off": Vector2.ZERO,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"t": 0.34,
			"max_t": 0.34,
			"sz": _rng.randf_range(4.5, 8.5),
			"col": col.lerp(Color("#FFF5C0"), _rng.randf_range(0.15, 0.55)),
		})
	if _splashes.size() > 36:
		_splashes = _splashes.slice(_splashes.size() - 36)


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
	_fever_time += delta
	if _key_glow_timer > 0.0:
		_key_glow_timer = maxf(_key_glow_timer - delta, 0.0)
	for i in range(_splashes.size() - 1, -1, -1):
		var sp: Dictionary = _splashes[i]
		sp["t"] = float(sp["t"]) - delta
		sp["off"] = Vector2(sp["off"]) + Vector2(sp["vel"]) * delta
		sp["vel"] = Vector2(sp["vel"]) * maxf(1.0 - delta * 4.5, 0.0)
		if float(sp["t"]) <= 0.0:
			_splashes.remove_at(i)
	if visible:
		queue_redraw()


static func StateColorMatch(col: Color, key: String) -> bool:
	match key:
		"A": return col.is_equal_approx(Color("#8A8A45"))
		"S": return col.is_equal_approx(Color("#7F8FA2"))
		"D": return col.is_equal_approx(Color("#A34735"))
		"F": return col.is_equal_approx(Color("#D89C0C"))
	return false


static func draw_sound_badge(canvas: CanvasItem, center: Vector2, radius: float, sound_key: String, fill_col: Color, outline_col: Color, unlocked: bool = true, tint: Color = Color.WHITE, pill_extra_w: float = 0.0) -> void:
	_ensure_textures()
	var font: Font = ThemeDB.fallback_font
	if canvas is Control:
		var ctrl_font := (canvas as Control).get_theme_default_font()
		if ctrl_font != null:
			font = ctrl_font

	var emblem_idx: int = int(KEY_TO_EMBLEM_IDX.get(sound_key, 1))
	if sound_key == "":
		emblem_idx = int(KEY_TO_EMBLEM_IDX.get("A", 1))
		for k in ["A", "S", "D", "F"]:
			if StateColorMatch(fill_col, k):
				emblem_idx = int(KEY_TO_EMBLEM_IDX[k])
				break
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

	var badge_char := "" if sound_key == "" else (sound_key if unlocked else "?")
	if badge_char != "":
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

	# Fever glow border when COMBO >= 8
	if manager != null and manager.combo_count >= 8:
		var fv := 0.5 + 0.5 * sin(_fever_time * 10.0)
		draw_rect(Rect2(box_rect.position - Vector2(2, 2), box_rect.size + Vector2(4, 4)), Color(1.0, 0.84, 0.30, 0.45 + 0.35 * fv), false, 4.0)

	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	draw_string(font, Vector2(4.0, 20.0), "BEAT TRACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#F6EFE2"))

	if manager == null or clock == null or state == null:
		return

	var current_beat := clock.get_current_beat()
	var is_player_turn := (manager.phase == NegotiationManager.Phase.PLAYER_TURN or manager.phase == NegotiationManager.Phase.TURN_GAP)
	var track_cy := box_rect.position.y + box_rect.size.y * 0.5

	# 2. Subtle scrolling beat gridlines inside the paper track
	var first_b := int(floor(current_beat))
	for b in range(first_b, first_b + 5):
		var bx := hit_x + (float(b) - current_beat) * pixels_per_beat
		if bx >= lane_rect.position.x + 8.0 and bx <= lane_rect.end.x - 8.0:
			var is_bar := (b >= 0 and (b % 4) == 0)
			var line_col := Color(0.42, 0.34, 0.25, 0.36) if is_bar else Color(0.42, 0.34, 0.25, 0.18)
			draw_line(Vector2(bx, lane_rect.position.y), Vector2(bx, lane_rect.end.y), line_col, 2.0 if is_bar else 1.2)

	# Determine next upcoming PLAYER key (or currently held sustain key) for floating [KEY] hint badge
	var next_key := "A"
	var active_hold_key := ""
	for n in manager.player_notes:
		if bool(n.get("holding", false)):
			active_hold_key = String(n["sound"])
			next_key = active_hold_key
			break
		if not n.get("judged", false):
			next_key = String(n["sound"])
			break

	# Floating [KEY] / [HOLD KEY!] badge right above the Hit Zone
	var is_holding_now := (active_hold_key != "")
	var badge_w := 92.0 if is_holding_now else 48.0
	var hint_rect := Rect2(hit_x - badge_w * 0.5, 0.0, badge_w, 24.0)
	var hint_bg := state.get_sound_color(next_key) if (is_player_turn or is_holding_now) else Color("#694B33")
	draw_rect(hint_rect, hint_bg, true)
	draw_rect(hint_rect, Color("#FFE082") if is_holding_now else Color.WHITE, false, 2.0 if is_holding_now else 1.5)
	var hint_txt := ("HOLD [%s]!" % next_key) if is_holding_now else ("[%s]" % next_key)
	draw_string(font, Vector2(hint_rect.position.x, 17.0), hint_txt, HORIZONTAL_ALIGNMENT_CENTER, badge_w, 13 if is_holding_now else 14, Color.WHITE)

	# 3. Draw ONLY Player notes on the rail using artist voice-emblem sprites (including FNF Hold Notes!)
	var base_radius := clampf(lane_rect.size.y * 0.33, 24.0, 32.0)

	# Interactive FNF Target Receptor Ring at hit_x (compresses when held)
	var held_color := Color(0.95, 0.85, 0.52, 0.45)
	var any_held := false
	for hk in ["A", "S", "D", "F"]:
		if bool(manager.held_keys.get(hk, false)):
			any_held = true
			held_color = state.get_sound_color(hk)
			break
	var rec_r := base_radius * (0.88 if any_held else 1.02)
	draw_arc(Vector2(hit_x, track_cy), rec_r, 0.0, TAU, 32, Color(held_color.r, held_color.g, held_color.b, 0.72 if any_held else 0.32), 3.0 if any_held else 2.0)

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
		var hold_beats := float(n.get("hold_beats", 0.0))
		var is_holding := bool(n.get("holding", false))
		var hold_done := bool(n.get("hold_done", false))
		var end_beat := abs_beat + hold_beats
		var beat_diff := abs_beat - current_beat
		var nx := hit_x + beat_diff * pixels_per_beat
		var tail_x := hit_x + (end_beat - current_beat) * pixels_per_beat
		if tail_x < lane_rect.position.x + 14.0 or nx > lane_rect.end.x - 14.0:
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

		var hold_status := String(n.get("hold_status", ""))
		if hold_beats > 0.05:
			var is_broken := (hold_status == "DROPPED" or hold_status == "MISSED" or res == "MISS")
			var is_completed := (hold_status == "PERFECT" or hold_status == "OK")
			if not is_completed:
				var head_x := maxf(nx, hit_x) if is_holding else nx
				if is_broken and float(n.get("hold_release_beat", -1.0)) > 0.0:
					head_x = maxf(nx, hit_x + (float(n["hold_release_beat"]) - current_beat) * pixels_per_beat)
				var clamped_tail_x := minf(tail_x, lane_rect.end.x - 14.0)
				var span_w := maxf(clamped_tail_x - head_x, 0.0)
				var mid_x := head_x + span_w * 0.5
				var draw_tint := Color(1.42, 1.35, 1.05, 1.0) if is_holding else (Color(0.55, 0.36, 0.36, 0.48) if is_broken else tint)
				if span_w > 2.0:
					# 1. Sustain ribbon behind the leading head
					draw_sound_badge(self, Vector2(mid_x, track_cy), radius * 0.86, "", col, Color.WHITE, true, Color(draw_tint.r, draw_tint.g, draw_tint.b, (0.92 if is_holding else (0.42 if is_broken else 0.78))), maxf(span_w + 6.0, 6.0))
					# Active golden sustain beam core while holding!
					if is_holding:
						var pulse_beam := 0.70 + 0.30 * sin(Time.get_ticks_msec() * 0.022)
						draw_line(Vector2(head_x, track_cy), Vector2(clamped_tail_x, track_cy), Color(1.0, 0.95, 0.65, 0.85 * pulse_beam), 5.0)
					# 2. Crisp Tail-Cap release marker circle at exact hold end
					if tail_x >= lane_rect.position.x + 14.0 and tail_x <= lane_rect.end.x - 14.0:
						var cap_r := radius * (0.48 if is_holding else 0.40)
						var cap_col := Color(1.0, 0.92, 0.52, 0.95) if is_holding else (Color(0.62, 0.42, 0.42, 0.45) if is_broken else Color(col.r, col.g, col.b, 0.92))
						draw_circle(Vector2(tail_x, track_cy), cap_r, cap_col)
						draw_arc(Vector2(tail_x, track_cy), cap_r, 0.0, TAU, 20, Color.WHITE if not is_broken else Color(0.8, 0.5, 0.5, 0.45), 2.2)
				# 3. Leading key emblem anchored crisply at head_x (clamped at hit_x while holding)
				if head_x >= lane_rect.position.x + 14.0 and head_x <= lane_rect.end.x - 14.0:
					draw_sound_badge(self, Vector2(head_x, track_cy), radius * (1.10 if is_holding else 1.0), sound_key, col, Color.WHITE, true, draw_tint, 8.0)
		else:
			if nx >= lane_rect.position.x + 14.0:
				draw_sound_badge(self, Vector2(nx, track_cy), radius, sound_key, col, Color.WHITE, true, tint, 10.0)

	# 4. Crisp Paper-Cutout Diamond Starburst Splash on PERFECT hits!
	for sp in _splashes:
		var t_rem := float(sp["t"])
		var t_max := maxf(float(sp["max_t"]), 0.01)
		var p_a := clampf(t_rem / t_max, 0.0, 1.0)
		var pos := Vector2(hit_x, track_cy) + Vector2(sp["off"])
		var c: Color = sp["col"]
		var sz := float(sp["sz"]) * (0.55 + 0.55 * p_a)
		var d_poly := PackedVector2Array([
			pos + Vector2(0.0, -sz * 1.25),
			pos + Vector2(sz * 0.78, 0.0),
			pos + Vector2(0.0, sz * 1.25),
			pos + Vector2(-sz * 0.78, 0.0),
		])
		draw_polygon(d_poly, PackedColorArray([Color(c.r, c.g, c.b, 0.92 * p_a)]))
		draw_polyline(PackedVector2Array([d_poly[0], d_poly[1], d_poly[2], d_poly[3], d_poly[0]]), Color(0.18, 0.12, 0.08, 0.65 * p_a), 1.3)

	# Extra tutorial prompt on Elder Trader Round 1
	if show_elder_hint and is_player_turn and manager.current_round_idx == 0:
		var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.01)
		draw_string(
			font,
			Vector2(hit_x + 56.0, 20.0),
			"← PRESS [%s] ON THE TARGET LINE!" % next_key,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			14,
			Color(1.0, 0.92, 0.45, pulse)
		)
