class_name BackdropShape
extends Control

const BG_PATHS := [
	"res://assets/drive/ASSET/BG/bg_1.jpg",
	"res://assets/drive/ASSET/BG/bg_2.jpg",
	"res://assets/drive/ASSET/BG/bg_3.jpg",
	"res://assets/drive/ASSET/BG/bg_4.jpg",
]
const BUILDING_PATH := "res://assets/drive/ASSET/BG/building.png"

const CROWD_LAYERS := [
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-back.png", "speed": -18.0, "y_ratio": 0.43, "h_ratio": 0.42, "alpha": 0.62, "parallax": 0.35, "offset": 0.15, "bob_freq": 1.6, "bob_amp": 7.0 },
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-back2.png", "speed": -14.0, "y_ratio": 0.44, "h_ratio": 0.40, "alpha": 0.56, "parallax": 0.45, "offset": 0.65, "bob_freq": 1.4, "bob_amp": 6.5 },
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-left.png", "speed": 26.0, "y_ratio": 0.47, "h_ratio": 0.48, "alpha": 0.42, "parallax": 0.70, "offset": 0.05, "bob_freq": 2.2, "bob_amp": 11.0 },
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-right.png", "speed": -22.0, "y_ratio": 0.48, "h_ratio": 0.46, "alpha": 0.38, "parallax": 0.75, "offset": 0.52, "bob_freq": 2.0, "bob_amp": 10.0 },
]

var darkened: bool = false
var show_crowd: bool = false
var boss_atmosphere: bool = false
var boss_focus_x: float = 0.28 # 0.28 on Marketplace (left), 0.72 in Negotiation (right)
var last_stand_fx: bool = false
var target_bg_index: int = 0
var pan_pos: float = 0.0

# FNF Stage Camera transform & Beat Bop
var cam_zoom: float = 1.0
var cam_world_focus: Vector2 = Vector2(640.0, 360.0)
var cam_screen_focus: Vector2 = Vector2(640.0, 360.0)
var _bop_zoom: float = 0.0
var _crowd_bop: float = 0.0

var _bg_textures: Array[Texture2D] = []
var _building_tex: Texture2D = null
var _crowd_textures: Array[Texture2D] = []
var _smoke_tex: Texture2D = null
var _crowd_time: float = 0.0
var _boss_blend: float = 0.0


func _ready() -> void:
	for p in BG_PATHS:
		if ResourceLoader.exists(p):
			_bg_textures.append(load(p) as Texture2D)
		else:
			_bg_textures.append(null)
	if ResourceLoader.exists(BUILDING_PATH):
		_building_tex = load(BUILDING_PATH) as Texture2D
	for cfg in CROWD_LAYERS:
		var cp := String(cfg["path"])
		if ResourceLoader.exists(cp):
			_crowd_textures.append(load(cp) as Texture2D)
		else:
			_crowd_textures.append(null)
	# Soft radial mist texture for eerie Tribal Leader smoke/fog
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.38), Color(1.0, 1.0, 1.0, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.width = 128
	gtex.height = 128
	_smoke_tex = gtex


func set_darkened(is_dark: bool) -> void:
	darkened = is_dark
	queue_redraw()


func set_show_crowd(enabled: bool) -> void:
	show_crowd = enabled
	queue_redraw()


func set_boss_atmosphere(enabled: bool, focus_x_ratio: float = 0.28) -> void:
	boss_atmosphere = enabled
	if enabled:
		boss_focus_x = focus_x_ratio
	queue_redraw()


func set_bg_index(idx: int, instant: bool = false) -> void:
	target_bg_index = clampi(idx, 0, BG_PATHS.size() - 1)
	if instant:
		pan_pos = float(target_bg_index)
	queue_redraw()


func set_stage_camera(zoom_val: float, world_focus: Vector2, screen_focus: Vector2) -> void:
	cam_zoom = zoom_val
	cam_world_focus = world_focus
	cam_screen_focus = screen_focus
	queue_redraw()


func reset_stage_camera() -> void:
	cam_zoom = 1.0
	cam_world_focus = Vector2(640.0, 360.0)
	cam_screen_focus = Vector2(640.0, 360.0)
	_bop_zoom = 0.0
	_crowd_bop = 0.0
	last_stand_fx = false
	queue_redraw()


func pulse_beat_bop(cam_amount: float = 0.025, crowd_amount: float = 1.0) -> void:
	_bop_zoom = maxf(_bop_zoom, cam_amount)
	_crowd_bop = maxf(_crowd_bop, crowd_amount)
	queue_redraw()


func _process(delta: float) -> void:
	var needs_redraw := false
	var target_boss := 1.0 if boss_atmosphere else 0.0
	if absf(_boss_blend - target_boss) > 0.005:
		_boss_blend = lerpf(_boss_blend, target_boss, clampf(delta * 3.5, 0.0, 1.0))
		needs_redraw = true
	elif _boss_blend != target_boss:
		_boss_blend = target_boss
		needs_redraw = true

	if _bop_zoom > 0.0005:
		_bop_zoom = lerpf(_bop_zoom, 0.0, clampf(delta * 11.0, 0.0, 1.0))
		needs_redraw = true
	elif _bop_zoom != 0.0:
		_bop_zoom = 0.0
		needs_redraw = true

	if _crowd_bop > 0.005:
		_crowd_bop = lerpf(_crowd_bop, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		needs_redraw = true
	elif _crowd_bop != 0.0:
		_crowd_bop = 0.0
		needs_redraw = true

	if show_crowd or _boss_blend > 0.01 or last_stand_fx:
		_crowd_time += delta
		needs_redraw = true
	var target_f := float(target_bg_index)
	if absf(pan_pos - target_f) > 0.0015:
		pan_pos = lerpf(pan_pos, target_f, clampf(delta * 6.5, 0.0, 1.0))
		needs_redraw = true
	elif pan_pos != target_f:
		pan_pos = target_f
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var total_zoom := maxf(cam_zoom + _bop_zoom, 0.85)
	var use_cam := (absf(total_zoom - 1.0) > 0.001 or cam_world_focus.distance_to(cam_screen_focus) > 0.5)

	var has_any := false
	for tex in _bg_textures:
		if tex != null:
			has_any = true
			break

	if use_cam:
		var cam_origin := cam_screen_focus - cam_world_focus * total_zoom
		draw_set_transform(cam_origin, 0.0, Vector2(total_zoom, total_zoom))

	if has_any:
		# 1. Connected 4-panel panoramic background with smooth horizontal slide
		var base_offset_x := -pan_pos * w
		# Outer edge bleed so zooming/panning at bg_1 or bg_4 never reveals empty void
		if _bg_textures[0] != null and base_offset_x > -w * 0.5:
			draw_texture_rect(_bg_textures[0], Rect2(base_offset_x - w + 1.0, 0.0, w, h), false)
		for i in range(_bg_textures.size()):
			var tex := _bg_textures[i]
			if tex == null:
				continue
			var panel_x := base_offset_x + float(i) * w
			if panel_x + w < -w * 0.6 or panel_x > w * 1.6:
				continue
			draw_texture_rect(tex, Rect2(panel_x, 0.0, w + 1.0, h), false)
		var last_idx := _bg_textures.size() - 1
		if last_idx >= 0 and _bg_textures[last_idx] != null:
			var right_end := base_offset_x + float(last_idx + 1) * w
			if right_end < w * 1.6:
				draw_texture_rect(_bg_textures[last_idx], Rect2(right_end - 1.0, 0.0, w, h), false)

		# 1b. Parallax ruined-city skyline silhouette layer (BG/building.png)
		if _building_tex != null:
			var b_alpha := 0.36 if darkened else 0.56
			var b_x := -pan_pos * w * 0.65
			draw_texture_rect_region(
				_building_tex,
				Rect2(b_x, h * 0.02, w * 4.0, h * 0.92),
				Rect2(0.0, 0.0, 7680.0, 1000.0),
				Color(1.0, 0.96, 0.90, b_alpha),
				false
			)

		# 2. Living Crowd-BG walking silhouettes + FNF BPM Beat Bop — ONLY during Negotiation
		if show_crowd:
			for i in range(CROWD_LAYERS.size()):
				var ctex := _crowd_textures[i]
				if ctex == null:
					continue
				var cfg: Dictionary = CROWD_LAYERS[i]
				var bop_squash := 1.0 - _crowd_bop * (0.045 if i >= 2 else 0.025)
				var bop_stretch := 1.0 + _crowd_bop * (0.055 if i >= 2 else 0.032)
				var draw_h := h * float(cfg["h_ratio"]) * bop_squash
				var base_h := h * float(cfg["h_ratio"])
				var aspect := float(ctex.get_width()) / maxf(float(ctex.get_height()), 1.0)
				var draw_w := base_h * aspect * bop_stretch
				var span := w + draw_w
				var raw_x := float(cfg["offset"]) * span + _crowd_time * float(cfg["speed"]) - pan_pos * w * float(cfg["parallax"])
				var wrapped_x := fposmod(raw_x, span) - draw_w
				# Combine walking bob + synced BPM down-bounce!
				var phase := fposmod(_crowd_time * float(cfg["bob_freq"]) + float(cfg["offset"]) * 3.0, 1.0)
				var zigzag := 1.0 - absf(phase * 2.0 - 1.0)
				var base_y := h * float(cfg["y_ratio"]) - zigzag * float(cfg["bob_amp"])
				var draw_y := base_y + (base_h - draw_h)
				var alpha := float(cfg["alpha"]) * (0.48 if darkened else 1.0)
				draw_texture_rect(ctex, Rect2(wrapped_x, draw_y, draw_w, draw_h), false, Color(1, 1, 1, alpha))
	else:
		draw_rect(Rect2(-w * 0.5, -h * 0.5, w * 2.0, h * 2.0), Color("#D8CFC2"))

	if use_cam:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Darkened slate-teal tint during Negotiation so Rhythm UI pops
	if darkened:
		draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.16, 0.18, 0.58))

	# LAST STAND Comic Speedlines along screen perimeter (Mix Art: Sketch Ink × FNF Intensity)
	if last_stand_fx:
		var pulse_ls := 0.5 + 0.5 * sin(_crowd_time * 9.0)
		var cx_s := w * 0.5
		var cy_s := h * 0.46
		for sp_i in range(36):
			var ang := float(sp_i) * (TAU / 36.0) + sin(_crowd_time * 7.0 + float(sp_i)) * 0.018
			var dir := Vector2(cos(ang), sin(ang))
			var inner_r := 470.0 + fmod(float(sp_i) * 43.0, 120.0) - _crowd_bop * 26.0
			var outer_r := 820.0
			var p1 := Vector2(cx_s, cy_s) + dir * inner_r
			var p2 := Vector2(cx_s, cy_s) + dir * outer_r
			var line_c := Color(0.98, 0.86, 0.52, 0.16 + 0.10 * pulse_ls) if (sp_i % 3 == 0) else Color(0.14, 0.08, 0.06, 0.22 + 0.08 * pulse_ls)
			draw_line(p1, p2, line_c, 2.2 if (sp_i % 2 == 0) else 1.4)

	# Localized Soft Mist Atmosphere ONLY around Tribal Leader (lighter & cleaner)
	if _boss_blend > 0.01 and _smoke_tex != null:
		var b := _boss_blend
		var pulse := 0.5 + 0.5 * sin(_crowd_time * 1.15)
		var fx := w * boss_focus_x
		var fy := h * 0.52

		# 1. Concentrated soft smoky shadow cloud focused around Tribal Leader (reduced darkness)
		var cloud_w := w * 0.56
		var cloud_h := h * 1.04
		draw_texture_rect(
			_smoke_tex,
			Rect2(fx - cloud_w * 0.5, fy - cloud_h * 0.5, cloud_w, cloud_h),
			false,
			Color(0.08, 0.13, 0.12, (0.32 + 0.06 * pulse) * b)
		)

		# 2. Drifting soft grey-emerald smoke wisps localized around Tribal Leader's side
		for i in range(10):
			var fi := float(i)
			var cyc := fposmod(_crowd_time * (0.14 + fmod(fi * 0.031, 0.10)) + fi * 0.17, 1.0)
			var spread_x := (fmod(fi * 0.37, 1.0) - 0.5) * (w * 0.40) + sin(_crowd_time * 0.9 + fi * 1.8) * 30.0
			var px := fx + spread_x
			var py := h * (0.96 - cyc * 0.84)
			var puff_w := 240.0 + fmod(fi * 53.0, 140.0)
			var puff_h := 145.0 + fmod(fi * 31.0, 85.0)
			var fade := sin(cyc * PI)
			var col := Color(0.14, 0.21, 0.19, 0.24 * fade * b) if (i % 3 != 0) else Color(0.28, 0.36, 0.31, 0.18 * fade * b)
			draw_texture_rect(_smoke_tex, Rect2(px - puff_w * 0.5, py - puff_h * 0.5, puff_w, puff_h), false, col)

		# 3. Subtle gilded & emerald spores rising near Tribal Leader
		for j in range(10):
			var fj := float(j)
			var cyc := fposmod(_crowd_time * (0.08 + fmod(fj * 0.019, 0.07)) + fj * 0.19, 1.0)
			var sx := fx + (fmod(fj * 0.41, 1.0) - 0.5) * (w * 0.36) + sin(_crowd_time * 1.1 + fj * 2.1) * 18.0
			var sy := h * (0.95 - cyc * 0.88)
			var fa := sin(cyc * PI) * 0.46 * b
			var is_gold := (j % 2 == 0)
			var outer_c := Color(0.95, 0.76, 0.26, fa * 0.30) if is_gold else Color(0.45, 0.84, 0.54, fa * 0.30)
			var core_c := Color(1.0, 0.93, 0.64, fa) if is_gold else Color(0.80, 0.98, 0.78, fa)
			draw_circle(Vector2(sx, sy), 3.6, outer_c)
			draw_circle(Vector2(sx, sy), 1.5, core_c)
