class_name HomeSilhouette
extends Control

## Spark-inspired asymmetric Home Page atmosphere & hero silhouette:
## - Soft dark-warm left atmospheric gradient (gives Title & Ribbon buttons high-contrast stage)
## - Warm golden desert sunlight rim bloom behind the right-side hero
## - 3/4 Nomad Traveler Silhouette anchored flush to the bottom-right edge with gentle breathing sway
## - Minimalist drifting warm dust motes catching the light

const HERO_TEX_PATH := "res://assets/art/home_hero_silhouette.png"
const BG_TEX_PATH := "res://assets/drive/ASSET/BG/bg_1.jpg"

var _t: float = 0.0
var _bg_tex: Texture2D = null
var _hero_tex: Texture2D = null
var _motes: Array[Dictionary] = []
var _left_grad_tex: GradientTexture2D = null
var _sun_grad_tex: GradientTexture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(BG_TEX_PATH):
		_bg_tex = load(BG_TEX_PATH) as Texture2D
	if ResourceLoader.exists(HERO_TEX_PATH):
		_hero_tex = load(HERO_TEX_PATH) as Texture2D

	# Left atmospheric vignette gradient (subtle warm-umber depth for crisp Title & Menu readability)
	var lg := Gradient.new()
	lg.colors = PackedColorArray([
		Color(0.12, 0.09, 0.07, 0.42),
		Color(0.14, 0.10, 0.08, 0.22),
		Color(0.14, 0.10, 0.08, 0.0),
	])
	lg.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	_left_grad_tex = GradientTexture2D.new()
	_left_grad_tex.gradient = lg
	_left_grad_tex.fill = GradientTexture2D.FILL_LINEAR
	_left_grad_tex.fill_from = Vector2(0.0, 0.5)
	_left_grad_tex.fill_to = Vector2(1.0, 0.5)
	_left_grad_tex.width = 256
	_left_grad_tex.height = 16

	# Warm golden backlight bloom behind hero silhouette
	var sg := Gradient.new()
	sg.colors = PackedColorArray([
		Color(1.0, 0.90, 0.68, 0.42),
		Color(0.98, 0.80, 0.52, 0.16),
		Color(0.98, 0.80, 0.52, 0.0),
	])
	sg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_sun_grad_tex = GradientTexture2D.new()
	_sun_grad_tex.gradient = sg
	_sun_grad_tex.fill = GradientTexture2D.FILL_RADIAL
	_sun_grad_tex.fill_from = Vector2(0.5, 0.5)
	_sun_grad_tex.fill_to = Vector2(0.5, 0.0)
	_sun_grad_tex.width = 256
	_sun_grad_tex.height = 256

	# Seed 28 deterministic drifting golden dust motes
	var rng := RandomNumberGenerator.new()
	rng.seed = 202605
	for i in range(28):
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(1.6, 4.2),
			"vx": rng.randf_range(0.006, 0.018),
			"vy": rng.randf_range(-0.010, -0.002),
			"phase": rng.randf_range(0.0, TAU),
			"spd": rng.randf_range(0.8, 1.8),
			"alpha": rng.randf_range(0.24, 0.62),
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var area := size if size.x > 10.0 else get_viewport_rect().size
	if area.x <= 1.0 or area.y <= 1.0:
		return

	# 0. Dedicated Home Page scenic background (cover-fitted with ultra-subtle slow drift)
	if _bg_tex != null:
		var bsz := _bg_tex.get_size()
		var cover := maxf(area.x / maxf(bsz.x, 1.0), area.y / maxf(bsz.y, 1.0)) * 1.02
		var dst_sz := bsz * cover
		var drift_x := sin(_t * 0.22) * 5.0
		var bg_pos := (area - dst_sz) * 0.5 + Vector2(drift_x, 0.0)
		draw_texture_rect(_bg_tex, Rect2(bg_pos, dst_sz), false)

	# 1. Soft dark-warm gradient scrim on the left half for Title & Menu contrast
	if _left_grad_tex != null:
		draw_texture_rect(_left_grad_tex, Rect2(0.0, 0.0, area.x * 0.54, area.y), false)

	# 2. Warm golden sunlight rim bloom behind the silhouette on the right
	var sun_c := Vector2(area.x * 0.72, area.y * 0.48)
	var sun_pulse := 1.0 + sin(_t * 0.9) * 0.04
	if _sun_grad_tex != null:
		var sun_sz := Vector2(640.0, 640.0) * sun_pulse
		draw_texture_rect(_sun_grad_tex, Rect2(sun_c - sun_sz * 0.5, sun_sz), false)

	# 3. Back-layer dust motes (behind silhouette)
	_draw_motes(area, 0, 14)

	# 4. 3/4 Nomad Traveler Silhouette anchored flush to bottom-right edge
	if _hero_tex != null:
		var tex_sz := _hero_tex.get_size()
		var base_h := area.y * 0.87
		var breath_scale := 1.0 + sin(_t * 1.15) * 0.008
		var draw_h := base_h * breath_scale
		var draw_w := draw_h * (tex_sz.x / maxf(tex_sz.y, 1.0))
		var sway_x := sin(_t * 0.75) * 3.0
		# Anchor flush to bottom edge (+6px bleed so breathing never leaves a bottom gap)
		var dest := Rect2(
			area.x * 0.73 - draw_w * 0.5 + sway_x,
			area.y - draw_h + 6.0,
			draw_w,
			draw_h
		)
		# Soft warm rim shadow slightly offset behind silhouette
		draw_texture_rect(_hero_tex, Rect2(dest.position + Vector2(-4.0, -2.0), dest.size), false, Color(1.0, 0.87, 0.64, 0.16))
		# Main charcoal silhouette
		draw_texture_rect(_hero_tex, dest, false, Color(1.0, 1.0, 1.0, 0.98))

	# 5. Front-layer dust motes (drifting gently in front of silhouette & across left)
	_draw_motes(area, 14, _motes.size())


func _draw_motes(area: Vector2, start_idx: int, end_idx: int) -> void:
	for i in range(start_idx, mini(end_idx, _motes.size())):
		var m: Dictionary = _motes[i]
		var px := fposmod(float(m["x"]) + _t * float(m["vx"]), 1.0) * area.x
		var py := fposmod(float(m["y"]) + _t * float(m["vy"]) + sin(_t * float(m["spd"]) + float(m["phase"])) * 0.012, 1.0) * area.y
		var tw := 0.55 + 0.45 * sin(_t * float(m["spd"]) * 1.4 + float(m["phase"]))
		var a := float(m["alpha"]) * tw
		var r := float(m["r"])
		draw_circle(Vector2(px, py), r * 2.1, Color(1.0, 0.90, 0.65, a * 0.22))
		draw_circle(Vector2(px, py), r, Color(1.0, 0.95, 0.82, a))
