class_name BackdropShape
extends Control

const BG_PATHS := [
	"res://assets/drive/ASSET/BG/bg_1.jpg",
	"res://assets/drive/ASSET/BG/bg_2.jpg",
	"res://assets/drive/ASSET/BG/bg_3.jpg",
	"res://assets/drive/ASSET/BG/bg_4.jpg",
]

const CROWD_LAYERS := [
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-back.png", "speed": -18.0, "y_ratio": 0.43, "h_ratio": 0.42, "alpha": 0.62, "parallax": 0.35, "offset": 0.15, "bob_freq": 1.6, "bob_amp": 7.0 },
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-back2.png", "speed": -14.0, "y_ratio": 0.44, "h_ratio": 0.40, "alpha": 0.56, "parallax": 0.45, "offset": 0.65, "bob_freq": 1.4, "bob_amp": 6.5 },
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-left.png", "speed": 26.0, "y_ratio": 0.47, "h_ratio": 0.48, "alpha": 0.42, "parallax": 0.70, "offset": 0.05, "bob_freq": 2.2, "bob_amp": 11.0 },
	{ "path": "res://assets/drive/ASSET/Crowd-BG/crowd-right.png", "speed": -22.0, "y_ratio": 0.48, "h_ratio": 0.46, "alpha": 0.38, "parallax": 0.75, "offset": 0.52, "bob_freq": 2.0, "bob_amp": 10.0 },
]

var darkened: bool = false
var show_crowd: bool = false
var boss_atmosphere: bool = false
var boss_focus_x: float = 0.28 # 0.28 on Marketplace (left), 0.80 in Negotiation (right)
var target_bg_index: int = 0
var pan_pos: float = 0.0
var _bg_textures: Array[Texture2D] = []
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


func _process(delta: float) -> void:
	var needs_redraw := false
	var target_boss := 1.0 if boss_atmosphere else 0.0
	if absf(_boss_blend - target_boss) > 0.005:
		_boss_blend = lerpf(_boss_blend, target_boss, clampf(delta * 3.5, 0.0, 1.0))
		needs_redraw = true
	elif _boss_blend != target_boss:
		_boss_blend = target_boss
		needs_redraw = true

	if show_crowd or _boss_blend > 0.01:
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

	var has_any := false
	for tex in _bg_textures:
		if tex != null:
			has_any = true
			break

	if has_any:
		# 1. Connected 4-panel panoramic background with smooth horizontal slide
		var base_offset_x := -pan_pos * w
		for i in range(_bg_textures.size()):
			var tex := _bg_textures[i]
			if tex == null:
				continue
			var panel_x := base_offset_x + float(i) * w
			if panel_x + w < -4.0 or panel_x > w + 4.0:
				continue
			draw_texture_rect(tex, Rect2(panel_x, 0.0, w + 1.0, h), false)

		# 2. Living Crowd-BG walking silhouettes — ONLY during in-game Negotiation
		if show_crowd:
			for i in range(CROWD_LAYERS.size()):
				var ctex := _crowd_textures[i]
				if ctex == null:
					continue
				var cfg: Dictionary = CROWD_LAYERS[i]
				var draw_h := h * float(cfg["h_ratio"])
				var aspect := float(ctex.get_width()) / maxf(float(ctex.get_height()), 1.0)
				var draw_w := draw_h * aspect
				var span := w + draw_w
				var raw_x := float(cfg["offset"]) * span + _crowd_time * float(cfg["speed"]) - pan_pos * w * float(cfg["parallax"])
				var wrapped_x := fposmod(raw_x, span) - draw_w
				# Crisp linear zigzag up-down walking bob (triangle wave 0 -> 1 -> 0)
				var phase := fposmod(_crowd_time * float(cfg["bob_freq"]) + float(cfg["offset"]) * 3.0, 1.0)
				var zigzag := 1.0 - absf(phase * 2.0 - 1.0)
				var draw_y := h * float(cfg["y_ratio"]) - zigzag * float(cfg["bob_amp"])
				var alpha := float(cfg["alpha"]) * (0.45 if darkened else 1.0)
				draw_texture_rect(ctex, Rect2(wrapped_x, draw_y, draw_w, draw_h), false, Color(1, 1, 1, alpha))
	else:
		draw_rect(Rect2(0, 0, w, h), Color("#D8CFC2"))

	# Darkened slate-teal tint during Negotiation so Rhythm UI pops
	if darkened:
		draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.16, 0.18, 0.62))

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
