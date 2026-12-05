class_name ItemSlotWidget
extends Control

var item_texture: Texture2D = null
var card_bg_texture: Texture2D = null
var transparent_bg: bool = false
var icon_offset_x: float = 0.0
var accent_color: Color = Color("#D8A63A")
var is_featured: bool = false # Stronger golden glow & sparkles for Offered / Reward items
var _time: float = 0.0
var _hover_blend: float = 0.0
var _is_hovered: bool = false

static var _glow_tex: Texture2D = null


static func _ensure_glow_tex() -> void:
	if _glow_tex != null:
		return
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.32), Color(1.0, 1.0, 1.0, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.width = 96
	gtex.height = 96
	_glow_tex = gtex


func _ready() -> void:
	mouse_entered.connect(func(): _is_hovered = true)
	mouse_exited.connect(func(): _is_hovered = false)
	clip_contents = true


func set_item(tex: Texture2D, accent: Color = Color("#D8A63A"), featured: bool = false) -> void:
	item_texture = tex
	accent_color = accent
	is_featured = featured
	queue_redraw()


func set_card_bg(tex: Texture2D, x_shift: float = 0.0) -> void:
	card_bg_texture = tex
	icon_offset_x = x_shift
	queue_redraw()


func set_transparent_bg(enabled: bool) -> void:
	transparent_bg = enabled
	if enabled:
		card_bg_texture = null
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var target_h := 1.0 if _is_hovered else 0.0
	_hover_blend = lerpf(_hover_blend, target_h, clampf(delta * 10.0, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	_ensure_glow_tex()
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.5
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)

	# 1. Artist paper card texture (our-item-card / rival-item-card) or warm parchment fallback
	if card_bg_texture != null:
		draw_texture_rect(card_bg_texture, Rect2(0.0, 0.0, w, h), false, Color(1.0, 1.0, 1.0, 0.96 + 0.04 * _hover_blend))
	elif not transparent_bg:
		var bg_col := Color("#EFE7DA").lerp(Color("#FAF3E4"), _hover_blend * 0.65 + (0.25 if is_featured else 0.0))
		draw_rect(Rect2(0.0, 0.0, w, h), bg_col, true)

	# 2. Soft breathing radial aura behind the item
	var aura_col := accent_color.lerp(Color("#FFE48A"), 0.55)
	var aura_a := (0.22 if is_featured else 0.12) + 0.10 * pulse + 0.22 * _hover_blend
	var aura_r := minf(w, h) * (0.48 + 0.08 * _hover_blend)
	draw_texture_rect(
		_glow_tex,
		Rect2(cx - aura_r, cy - aura_r, aura_r * 2.0, aura_r * 2.0),
		false,
		Color(aura_col.r, aura_col.g, aura_col.b, aura_a)
	)

	# 3. Item illustration with gentle float + hover pop & subtle tilt
	if item_texture != null:
		var tw := float(item_texture.get_width())
		var th := float(item_texture.get_height())
		var pad := 12.0
		var avail_w := maxf(w - pad * 2.0 - absf(icon_offset_x) * 1.4, 16.0)
		var avail_h := maxf(h - pad * 2.0, 16.0)
		var base_scale := minf(avail_w / maxf(tw, 1.0), avail_h / maxf(th, 1.0))
		var hover_scale := 1.0 + 0.09 * _hover_blend + (0.02 * sin(_time * 2.2) if is_featured else 0.0)
		var draw_w := tw * base_scale * hover_scale
		var draw_h := th * base_scale * hover_scale
		var bob_y := sin(_time * 2.4 + (1.2 if is_featured else 0.0)) * (3.2 if is_featured else 2.2)
		var tilt := deg_to_rad(sin(_time * 1.5) * 1.6 + 3.2 * _hover_blend)

		draw_set_transform(Vector2(cx + icon_offset_x, cy + bob_y), tilt, Vector2.ONE)
		draw_texture_rect(item_texture, Rect2(-draw_w * 0.5, -draw_h * 0.5, draw_w, draw_h), false, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_rect(Rect2(12.0, 12.0, w - 24.0, h - 24.0), accent_color, true)

	# 4. Subtle diagonal shimmer sweep every ~3.8 seconds (or boosted on hover)
	var sweep_cyc := fposmod(_time / 3.8 + (0.45 if is_featured else 0.0), 1.0)
	if sweep_cyc < 0.28:
		var p := sweep_cyc / 0.28
		var sx := lerpf(-w * 0.4, w * 1.4, p)
		var sw := w * 0.24
		var sheen := PackedVector2Array([
			Vector2(sx - sw * 0.5, h),
			Vector2(sx + sw * 0.5, h),
			Vector2(sx + sw * 0.5 + w * 0.25, 0.0),
			Vector2(sx - sw * 0.5 + w * 0.25, 0.0),
		])
		var sa := (0.20 if is_featured else 0.12) * sin(p * PI) * (1.0 + 0.6 * _hover_blend)
		draw_polygon(sheen, PackedColorArray([Color(1.0, 0.98, 0.88, sa)]))

	# 5. Tiny twinkling corner sparkles for featured (Offered / Reward) or hovered items
	if is_featured or _hover_blend > 0.15:
		var sp_strength := maxf(0.85 if is_featured else 0.0, _hover_blend)
		var sp_pts := [Vector2(w * 0.16, h * 0.20), Vector2(w * 0.84, h * 0.24), Vector2(w * 0.80, h * 0.82)]
		for i in range(sp_pts.size()):
			var pt: Vector2 = sp_pts[i]
			var twk := maxf(0.0, sin(_time * 3.4 + float(i) * 2.1))
			if twk > 0.15:
				var r := (4.2 + 2.4 * twk) * sp_strength
				var sc := Color(1.0, 0.94, 0.64, 0.85 * twk * sp_strength)
				draw_line(pt - Vector2(r, 0.0), pt + Vector2(r, 0.0), sc, 1.8)
				draw_line(pt - Vector2(0.0, r), pt + Vector2(0.0, r), sc, 1.8)
				draw_circle(pt, 1.6 * sp_strength, Color(1.0, 1.0, 0.92, sc.a))

	# 6. Crisp animated border glow only when using fallback parchment rect (not cutout cards or transparent book pages)
	if card_bg_texture == null and not transparent_bg:
		var brd_col := Color("#694B33").lerp(Color("#DF6B35"), _hover_blend)
		if is_featured and _hover_blend < 0.2:
			brd_col = Color("#694B33").lerp(Color("#D8A63A"), 0.45 + 0.35 * pulse)
		draw_rect(Rect2(1.5, 1.5, w - 3.0, h - 3.0), brd_col, false, 2.5 + 1.5 * _hover_blend)
