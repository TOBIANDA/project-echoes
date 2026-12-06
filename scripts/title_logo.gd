class_name TitleLogo
extends Control

## Refined Frameless Layered Official Artist Logo (PROJEKT : EKHOS):
## - Hero centerpiece: torn-paper cutout (LOGO-base-cutout.png) with organic drop shadow & sunlit diagonal sheen
## - Balanced framing composition:
##   * Left: carved wooden staff (decor1) tucked cleanly beside the left edge without crowding letter 'E'
##   * Right: 3-tier emerald crystal arc (decor2 high accent, decor3 focal mid-right, decor4 lower support)
##     with clean breathing room from letter 'S' and clear Large -> Medium -> Accent hierarchy
## - Synchronized sunlight wave: paper sheen hands off into crisp specular crystal facet glints
## - Soft feathered atmospheric shadows & restrained emerald rim bloom (no harsh flat polygon shadow copies)
## - Smooth mouse parallax, gentle breeze sway, Music-bus breath reactivity & staggered entrance

const BASE_W := 1200.0
const BASE_H := 380.0

const PATH_BASE := "res://assets/drive/ASSET/UI/LOGO/LOGO-base-cutout.png"
const PATH_SHADOW := "res://assets/drive/ASSET/UI/LOGO/LOGO-base-shadow.png"
const PATH_DECOR1 := "res://assets/drive/ASSET/UI/LOGO/LOGO-decor1.png"
const PATH_DECOR2 := "res://assets/drive/ASSET/UI/LOGO/LOGO-decor2.png"
const PATH_DECOR3 := "res://assets/drive/ASSET/UI/LOGO/LOGO-decor3.png"
const PATH_DECOR4 := "res://assets/drive/ASSET/UI/LOGO/LOGO-decor4.png"

const SHEEN_SHADER_CODE := """
shader_type canvas_item;

uniform float progress : hint_range(-0.6, 1.8) = -0.4;
uniform float band_width : hint_range(0.04, 0.35) = 0.135;
uniform float intensity : hint_range(0.0, 0.6) = 0.24;
uniform vec4 core_color : source_color = vec4(1.0, 0.99, 0.93, 1.0);
uniform vec4 edge_color : source_color = vec4(0.98, 0.86, 0.58, 1.0);

void fragment() {
	float diag = UV.x * 0.84 + UV.y * 0.30;
	float dist = abs(diag - progress);
	float wide_band = smoothstep(band_width * 1.45, 0.0, dist);
	float core_band = smoothstep(band_width * 0.50, 0.0, dist);
	core_band = core_band * core_band;
	float dist2 = abs(diag - (progress - 0.115));
	float trail_band = smoothstep(band_width * 0.38, 0.0, dist2) * 0.40;
	float v_fade = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(core_band * 1.15, 0.0, 1.0));
	float a = (wide_band * 0.34 + core_band * 0.66 + trail_band) * v_fade * intensity;
	COLOR = vec4(col, clamp(a, 0.0, 0.34));
}
"""

const CRYSTAL_GLINT_SHADER_CODE := """
shader_type canvas_item;

uniform float glint_progress : hint_range(-0.8, 2.2) = -0.6;
uniform float glint_strength : hint_range(0.0, 1.0) = 0.30;
uniform float brightness : hint_range(0.85, 1.25) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float diag = UV.x * 0.72 + UV.y * 0.52;
	float dist = abs(diag - glint_progress);
	float sharp = smoothstep(0.10, 0.0, dist);
	sharp = sharp * sharp;
	float halo = smoothstep(0.26, 0.0, dist) * 0.28;
	float spec = (sharp * 0.85 + halo) * glint_strength;
	vec3 lit = tex.rgb * brightness + vec3(0.90, 1.0, 0.78) * spec;
	COLOR = vec4(lit, tex.a);
}
"""

var _paper_shadow: TextureRect
var _card_root: Control
var _base_rect: TextureRect
var _sheen_rect: ColorRect
var _sheen_mat: ShaderMaterial
var _fx_back: _LogoFxLayer
var _fx_front: _LogoFxLayer

var _decors: Array[Dictionary] = []
var _time: float = 0.0
var _manual_override: bool = false
var _manual_mouse_norm: Vector2 = Vector2.ZERO
var _mouse_smooth: Vector2 = Vector2.ZERO
var _audio_pulse: float = 0.0
var _entrance_tween: Tween
var _entrance_progress: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layers()


func _build_layers() -> void:
	var scale_k: float = size.x / BASE_W
	if scale_k <= 0.001:
		scale_k = 720.0 / BASE_W
		size = Vector2(BASE_W * scale_k, BASE_H * scale_k)

	var base_tex: Texture2D = load(PATH_BASE) as Texture2D if ResourceLoader.exists(PATH_BASE) else null
	if base_tex == null and ResourceLoader.exists("res://assets/drive/ASSET/UI/LOGO/LOGO-base.png"):
		base_tex = load("res://assets/drive/ASSET/UI/LOGO/LOGO-base.png") as Texture2D
	var shadow_tex: Texture2D = load(PATH_SHADOW) as Texture2D if ResourceLoader.exists(PATH_SHADOW) else base_tex

	# 1) Organic torn-paper-shaped feathered drop shadow directly on the ruined-city sky
	_paper_shadow = TextureRect.new()
	_paper_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_paper_shadow.texture = shadow_tex
	_paper_shadow.position = Vector2(4.0, 8.0)
	_paper_shadow.size = size
	_paper_shadow.pivot_offset = size * 0.5
	_paper_shadow.modulate = Color(1.0, 1.0, 1.0, 0.88)
	_paper_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper_shadow)

	# 2) Floating pivot root (unclipped so staff & crystals frame the torn paper in open air)
	_card_root = Control.new()
	_card_root.position = Vector2.ZERO
	_card_root.size = size
	_card_root.pivot_offset = size * 0.5
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card_root)

	# 3) Back FX layer (soft feathered crystal cast shadows, restrained emerald bloom, subtle dust)
	_fx_back = _LogoFxLayer.new()
	_fx_back.is_foreground = false
	_fx_back.position = Vector2.ZERO
	_fx_back.size = size
	_fx_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_fx_back)

	# 4) Frameless torn crumpled paper cutout (PROJEKT : EKHOS), clipping ONLY its own sunlit sheen
	_base_rect = TextureRect.new()
	_base_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_base_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_base_rect.texture = base_tex
	_base_rect.position = Vector2.ZERO
	_base_rect.size = size
	_base_rect.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_base_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_base_rect)

	# 5) Warm diagonal paper sunlight sheen (clipped strictly inside the torn paper silhouette)
	var shader := Shader.new()
	shader.code = SHEEN_SHADER_CODE
	_sheen_mat = ShaderMaterial.new()
	_sheen_mat.shader = shader
	_sheen_mat.set_shader_parameter("progress", -0.45)
	_sheen_mat.set_shader_parameter("band_width", 0.135)
	_sheen_mat.set_shader_parameter("intensity", 0.24)
	_sheen_mat.set_shader_parameter("core_color", Color(1.0, 0.99, 0.93, 1.0))
	_sheen_mat.set_shader_parameter("edge_color", Color(0.98, 0.86, 0.58, 1.0))

	_sheen_rect = ColorRect.new()
	_sheen_rect.position = Vector2.ZERO
	_sheen_rect.size = size
	_sheen_rect.material = _sheen_mat
	_sheen_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_rect.add_child(_sheen_rect)

	var crystal_shader := Shader.new()
	crystal_shader.code = CRYSTAL_GLINT_SHADER_CODE

	# 6) Refined Framing Decor Configuration (exact aspect ratios, balanced left/right silhouette):
	#    Paper alpha_bbox in 1200x380 space = x:[268..1012], y:[37..348] (center x=640)
	#    - decor1 (left staff): hugs left edge x:[~14..285], y:[~68..342] -> 20+ raw px clear of 'E'
	#    - decor2 (high accent shard): x:[1004..1040], y:[44..89] -> crisp upper jewel
	#    - decor3 (main focal crystal): x:[1038..1226], y:[96..210] -> 26 raw px breathing gap past 'S'
	#    - decor4 (lower curved support): x:[1008..1152], y:[224..343] -> completes graceful right arc
	var decor_specs: Array[Dictionary] = [
		{
			"id": "decor2",
			"path": PATH_DECOR2,
			"raw_pos": Vector2(1012.0, 38.0),
			"raw_size": Vector2(40.0, 50.0),
			"base_rot_deg": -7.0,
			"pivot_frac": Vector2(0.5, 0.5),
			"float_amp": Vector2(1.4, 3.4),
			"float_freq": Vector2(0.88, 1.48),
			"phase": 0.2,
			"rot_deg": 4.0,
			"rot_freq": 1.12,
			"scale_amp": 0.028,
			"parallax": Vector2(4.4, 3.0),
			"x_clamp": Vector2(-3.0, 6.0),
			"y_clamp": Vector2(-5.5, 5.5),
			"entry_offset": Vector2(10.0, -8.0),
			"glint_delay": 0.04,
			"glow_radius": 22.0,
			"glow_color": Color(0.46, 0.84, 0.34, 0.14),
			"soft_shadow_offset": Vector2(3.0, 6.0),
			"soft_shadow_radius": Vector2(14.0, 12.0),
			"soft_shadow_alpha": 0.09,
			"is_crystal": true,
		},
		{
			"id": "decor4",
			"path": PATH_DECOR4,
			"raw_pos": Vector2(1004.0, 218.0),
			"raw_size": Vector2(144.0, 118.8),
			"base_rot_deg": 4.5,
			"pivot_frac": Vector2(0.5, 0.5),
			"float_amp": Vector2(1.4, 3.4),
			"float_freq": Vector2(0.66, 1.08),
			"phase": 1.85,
			"rot_deg": 2.4,
			"rot_freq": 0.82,
			"scale_amp": 0.020,
			"parallax": Vector2(6.5, 4.4),
			"x_clamp": Vector2(-3.0, 8.5),
			"y_clamp": Vector2(-4.5, 6.5),
			"entry_offset": Vector2(14.0, 10.0),
			"glint_delay": 0.16,
			"glow_radius": 42.0,
			"glow_color": Color(0.38, 0.80, 0.28, 0.11),
			"soft_shadow_offset": Vector2(6.0, 11.0),
			"soft_shadow_radius": Vector2(42.0, 26.0),
			"soft_shadow_alpha": 0.11,
			"is_crystal": true,
		},
		{
			"id": "decor3",
			"path": PATH_DECOR3,
			"raw_pos": Vector2(1028.0, 86.0),
			"raw_size": Vector2(188.0, 113.7),
			"base_rot_deg": -6.0,
			"pivot_frac": Vector2(0.5, 0.5),
			"float_amp": Vector2(2.0, 4.4),
			"float_freq": Vector2(0.60, 0.96),
			"phase": 3.25,
			"rot_deg": 2.2,
			"rot_freq": 0.74,
			"scale_amp": 0.024,
			"parallax": Vector2(9.2, 5.8),
			"x_clamp": Vector2(-4.5, 11.0),
			"y_clamp": Vector2(-6.0, 7.0),
			"entry_offset": Vector2(18.0, -4.0),
			"glint_delay": 0.09,
			"glow_radius": 52.0,
			"glow_color": Color(0.42, 0.84, 0.28, 0.13),
			"soft_shadow_offset": Vector2(7.0, 12.0),
			"soft_shadow_radius": Vector2(54.0, 28.0),
			"soft_shadow_alpha": 0.12,
			"is_crystal": true,
		},
		{
			"id": "decor1",
			"path": PATH_DECOR1,
			"raw_pos": Vector2(-32.0, 44.0),
			"raw_size": Vector2(400.0, 326.6),
			"base_rot_deg": -2.0,
			"pivot_frac": Vector2(0.45, 0.85),
			"float_amp": Vector2(1.4, 2.0),
			"float_freq": Vector2(0.54, 0.88),
			"phase": 0.0,
			"rot_deg": 1.6,
			"rot_freq": 0.70,
			"scale_amp": 0.010,
			"parallax": Vector2(8.8, 5.0),
			"x_clamp": Vector2(-9.5, 4.5),
			"y_clamp": Vector2(-5.0, 5.0),
			"entry_offset": Vector2(-14.0, 6.0),
			"glint_delay": 0.0,
			"glow_radius": 0.0,
			"glow_color": Color.TRANSPARENT,
			"soft_shadow_offset": Vector2.ZERO,
			"soft_shadow_radius": Vector2.ZERO,
			"soft_shadow_alpha": 0.0,
			"is_crystal": false,
		},
	]

	_decors.clear()
	for spec in decor_specs:
		var p: String = spec["path"]
		if not ResourceLoader.exists(p):
			continue
		var tex := load(p) as Texture2D
		if tex == null:
			continue
		var pos_px: Vector2 = spec["raw_pos"] * scale_k
		var size_px: Vector2 = spec["raw_size"] * scale_k

		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture = tex
		tr.position = pos_px
		tr.size = size_px
		tr.pivot_offset = size_px * spec["pivot_frac"]
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var c_mat: ShaderMaterial = null
		if spec["is_crystal"]:
			c_mat = ShaderMaterial.new()
			c_mat.shader = crystal_shader
			c_mat.set_shader_parameter("glint_progress", -0.6)
			c_mat.set_shader_parameter("glint_strength", 0.42)
			c_mat.set_shader_parameter("brightness", 1.0)
			tr.material = c_mat

		_card_root.add_child(tr)

		var entry := spec.duplicate()
		entry["node"] = tr
		entry["crystal_mat"] = c_mat
		entry["base_pos"] = pos_px
		entry["size_px"] = size_px
		entry["scale_k"] = scale_k
		_decors.append(entry)

	# 7) Foreground delicate crystal catchlights (strictly flanking outer margins)
	_fx_front = _LogoFxLayer.new()
	_fx_front.is_foreground = true
	_fx_front.position = Vector2.ZERO
	_fx_front.size = size
	_fx_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_fx_front)

	_apply_animation_state(0.0)


func play_entrance() -> void:
	if _entrance_tween != null and _entrance_tween.is_valid():
		_entrance_tween.kill()
	_entrance_progress = 0.0
	if _card_root != null:
		_card_root.modulate.a = 0.72
		_card_root.scale = Vector2(0.96, 0.96)
	if _paper_shadow != null:
		_paper_shadow.modulate.a = 0.45

	_entrance_tween = create_tween().set_parallel(true)
	_entrance_tween.tween_property(self, "_entrance_progress", 1.0, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _card_root != null:
		_entrance_tween.tween_property(_card_root, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_entrance_tween.tween_property(_card_root, "scale", Vector2.ONE, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _paper_shadow != null:
		_entrance_tween.tween_property(_paper_shadow, "modulate:a", 0.88, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_audit_state(t: float, mouse_norm: Vector2 = Vector2.ZERO, audio_energy: float = 0.25) -> void:
	_manual_override = true
	_time = t
	_manual_mouse_norm = Vector2(clampf(mouse_norm.x, -1.0, 1.0), clampf(mouse_norm.y, -1.0, 1.0))
	_mouse_smooth = _manual_mouse_norm
	_audio_pulse = clampf(audio_energy, 0.0, 1.0)
	_entrance_progress = 1.0
	if _card_root != null:
		_card_root.modulate.a = 1.0
		_card_root.scale = Vector2.ONE
	if _paper_shadow != null:
		_paper_shadow.modulate.a = 0.88
	_apply_animation_state(0.0)


func clear_audit_state() -> void:
	_manual_override = false


func _process(delta: float) -> void:
	if not visible or _manual_override:
		return
	var dt := minf(delta, 0.05)
	_time += dt

	var vp := get_viewport()
	if vp != null:
		var vp_size := vp.get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			var mp := vp.get_mouse_position()
			var target_norm := Vector2(
				clampf((mp.x / vp_size.x - 0.5) * 2.0, -1.0, 1.0),
				clampf((mp.y / vp_size.y - 0.5) * 2.0, -1.0, 1.0)
			)
			_mouse_smooth = _mouse_smooth.lerp(target_norm, clampf(dt * 5.2, 0.0, 1.0))

	var target_energy := 0.18 + 0.14 * (0.5 + 0.5 * sin(_time * 2.6))
	var bus_idx := AudioServer.get_bus_index("Music")
	if bus_idx >= 0:
		var peak_db := AudioServer.get_bus_peak_volume_left_db(bus_idx, 0)
		if peak_db > -55.0:
			var lin := clampf(db_to_linear(peak_db) * 1.4, 0.0, 1.0)
			target_energy = maxf(target_energy * 0.5, lin)
	_audio_pulse = lerpf(_audio_pulse, target_energy, clampf(dt * 7.0, 0.0, 1.0))

	_apply_animation_state(dt)


func _apply_animation_state(_delta: float) -> void:
	if _card_root == null or _base_rect == null:
		return

	var ep := _entrance_progress
	var entry_inv := 1.0 - ep

	# Gentle organic floating breath for the torn-paper hero centerpiece
	var card_bob_y := sin(_time * 1.28) * 1.6 - entry_inv * 12.0
	var card_sway_x := sin(_time * 0.70) * 0.8 + _mouse_smooth.x * -1.8
	var card_tilt_deg := sin(_time * 0.88) * 0.24 + _mouse_smooth.x * 0.22
	_card_root.position = Vector2(card_sway_x, card_bob_y)
	_card_root.rotation = deg_to_rad(card_tilt_deg)

	# Grounded counter-shifting torn-paper shadow
	if _paper_shadow != null:
		_paper_shadow.position = Vector2(
			4.0 + card_sway_x * 0.55 - _mouse_smooth.x * 2.4,
			8.0 - card_bob_y * 0.26 + _mouse_smooth.y * 1.6
		)
		_paper_shadow.rotation = _card_root.rotation

	# Synchronized 4.8s sunlight cycle: paper sheen (0.0..1.35s) hands off into crystal facet glints (1.05..2.05s)
	var sun_cycle := fmod(_time + 1.35, 4.8)
	if _sheen_mat != null:
		var sheen_prog := -0.45
		if sun_cycle < 1.35:
			var u := sun_cycle / 1.35
			var eased := u * u * (3.0 - 2.0 * u)
			sheen_prog = lerpf(-0.38, 1.48, eased)
		_sheen_mat.set_shader_parameter("progress", sheen_prog)
		_sheen_mat.set_shader_parameter("intensity", 0.23 + _audio_pulse * 0.06)

	# Animate each framing decor layer + build soft feathered shadows & blooms
	var crystal_halos: Array[Dictionary] = []
	var soft_shadows: Array[Dictionary] = []
	for d in _decors:
		var tr: TextureRect = d["node"]
		var base_pos: Vector2 = d["base_pos"]
		var base_rot: float = float(d["base_rot_deg"])
		var float_amp: Vector2 = d["float_amp"]
		var float_freq: Vector2 = d["float_freq"]
		var phase: float = d["phase"]
		var rot_deg: float = d["rot_deg"]
		var rot_freq: float = d["rot_freq"]
		var scale_amp: float = d["scale_amp"]
		var parallax: Vector2 = d["parallax"]
		var x_clamp: Vector2 = d["x_clamp"]
		var y_clamp: Vector2 = d["y_clamp"]
		var entry_off: Vector2 = d["entry_offset"]
		var sk: float = float(d["scale_k"])

		var decay := exp(-_time * 3.0)
		var dx := sin(_time * float_freq.x + phase) * float_amp.x - sin(phase) * float_amp.x * decay + _mouse_smooth.x * parallax.x
		var dy := sin(_time * float_freq.y + phase * 1.15) * float_amp.y - sin(phase * 1.15) * float_amp.y * decay + _mouse_smooth.y * parallax.y
		dx = clampf(dx, x_clamp.x, x_clamp.y) + entry_off.x * entry_inv
		dy = clampf(dy, y_clamp.x, y_clamp.y) + entry_off.y * entry_inv

		var pulse_boost := (1.0 + _audio_pulse * 0.22) if d["is_crystal"] else (1.0 + _audio_pulse * 0.07)
		var sc := 1.0 + sin(_time * (float_freq.y * 0.9) + phase) * scale_amp * pulse_boost * (1.0 - decay)
		var ang := base_rot + (sin(_time * rot_freq + phase * 0.8) - sin(phase * 0.8) * decay) * rot_deg + _mouse_smooth.x * (0.85 if d["is_crystal"] else 0.60)

		tr.position = base_pos + Vector2(dx, dy)
		tr.scale = Vector2(sc, sc)
		tr.rotation = deg_to_rad(ang)

		if d["is_crystal"]:
			var c_mat: ShaderMaterial = d["crystal_mat"]
			var lum := 1.0 + 0.05 * (0.5 + 0.5 * sin(_time * 1.85 + phase)) + _audio_pulse * 0.045
			if c_mat != null:
				var g_start := 0.98 + float(d["glint_delay"])
				var g_dur := 0.72
				var g_prog := -0.65
				if sun_cycle >= g_start and sun_cycle <= g_start + g_dur:
					var gu := (sun_cycle - g_start) / g_dur
					var ge := gu * gu * (3.0 - 2.0 * gu)
					g_prog = lerpf(-0.35, 1.75, ge)
				c_mat.set_shader_parameter("glint_progress", g_prog)
				c_mat.set_shader_parameter("glint_strength", 0.30 + _audio_pulse * 0.12)
				c_mat.set_shader_parameter("brightness", lum)

			var center_px: Vector2 = tr.position + d["size_px"] * 0.5
			var sh_off: Vector2 = d["soft_shadow_offset"] * sk
			var sh_rad: Vector2 = d["soft_shadow_radius"] * sk
			soft_shadows.append({
				"center": center_px + sh_off + Vector2(-dx * 0.16, -dy * 0.12),
				"rx": sh_rad.x * sc,
				"ry": sh_rad.y * sc,
				"angle": tr.rotation,
				"alpha": float(d["soft_shadow_alpha"]),
			})
			crystal_halos.append({
				"center": center_px,
				"radius": float(d["glow_radius"]) * sk * (0.95 + 0.09 * sin(_time * 1.65 + phase) + _audio_pulse * 0.08),
				"color": d["glow_color"],
				"pulse": 0.78 + 0.22 * sin(_time * 2.0 + phase) + _audio_pulse * 0.20,
			})

	if _fx_back != null:
		_fx_back.anim_time = _time
		_fx_back.audio_pulse = _audio_pulse
		_fx_back.soft_shadows = soft_shadows
		_fx_back.crystal_halos = crystal_halos
		_fx_back.queue_redraw()
	if _fx_front != null:
		_fx_front.anim_time = _time
		_fx_front.audio_pulse = _audio_pulse
		_fx_front.queue_redraw()


class _LogoFxLayer extends Control:
	var is_foreground: bool = false
	var anim_time: float = 0.0
	var audio_pulse: float = 0.0
	var soft_shadows: Array[Dictionary] = []
	var crystal_halos: Array[Dictionary] = []

	func _draw_diamond(center: Vector2, rx: float, ry: float, angle: float, col: Color) -> void:
		var ca := cos(angle)
		var sa := sin(angle)
		var pts := PackedVector2Array([
			center + Vector2(0.0 * ca - (-ry) * sa, 0.0 * sa + (-ry) * ca),
			center + Vector2(rx * ca - 0.0 * sa, rx * sa + 0.0 * ca),
			center + Vector2(0.0 * ca - ry * sa, 0.0 * sa + ry * ca),
			center + Vector2((-rx) * ca - 0.0 * sa, (-rx) * sa + 0.0 * ca),
		])
		draw_colored_polygon(pts, col)

	func _draw_soft_ellipse(center: Vector2, rx: float, ry: float, angle: float, base_col: Color) -> void:
		var segs := 20
		var ca := cos(angle)
		var sa := sin(angle)
		for step in range(5):
			var frac := 1.0 - float(step) / 5.0
			var falloff := (1.0 - frac) * (1.0 - frac) + 0.14
			var a := base_col.a * falloff * 0.42
			var pts := PackedVector2Array()
			pts.resize(segs)
			for i in range(segs):
				var th := TAU * float(i) / float(segs)
				var lx := cos(th) * rx * frac
				var ly := sin(th) * ry * frac
				pts[i] = center + Vector2(lx * ca - ly * sa, lx * sa + ly * ca)
			draw_colored_polygon(pts, Color(base_col.r, base_col.g, base_col.b, a))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 1.0 or h <= 1.0:
			return

		if not is_foreground:
			# 1) Ultra-soft feathered elliptical shadows beneath floating crystals (replaces harsh polygon copies)
			for sh in soft_shadows:
				_draw_soft_ellipse(
					sh["center"],
					float(sh["rx"]),
					float(sh["ry"]),
					float(sh["angle"]),
					Color(0.14, 0.10, 0.06, float(sh["alpha"]))
				)

			# 2) Restrained 6-step emerald atmospheric bloom behind floating crystal shards
			for halo in crystal_halos:
				var c: Vector2 = halo["center"]
				var r: float = halo["radius"]
				var col: Color = halo["color"]
				var p: float = halo["pulse"]
				for step in range(6):
					var t_frac := 1.0 - float(step) / 6.0
					var rr := r * t_frac
					var falloff := (1.0 - t_frac) * (1.0 - t_frac) + 0.12
					var aa := col.a * p * falloff * 0.42
					draw_circle(c, rr, Color(col.r, col.g, col.b, aa))

			# 3) Tasteful minimal drifting motes flanking left staff & right crystals (zero clutter over text)
			for i in range(8):
				var fi := float(i)
				var is_right := (i % 2 == 0)
				var base_x_frac := (0.87 + fmod(fi * 0.036, 0.15)) if is_right else (0.04 + fmod(fi * 0.035, 0.14))
				var speed := 0.052 + fmod(fi * 0.018, 0.042)
				var phase := fmod(anim_time * speed + fi * 0.34, 1.0)
				var x := base_x_frac * w + sin(anim_time * (0.82 + fmod(fi, 3.0) * 0.24) + fi * 2.1) * 5.0
				var y := lerpf(h * 1.02, -h * 0.04, phase)
				var fade := sin(phase * PI)
				var twinkle := 0.55 + 0.45 * sin(anim_time * (2.2 + fmod(fi, 4.0) * 0.55) + fi * 1.7)
				var alpha := fade * twinkle * (0.34 if is_right else 0.28) * (0.9 + audio_pulse * 0.22)
				if is_right:
					var rx := 1.7 + fmod(fi * 0.5, 1.2)
					var ry := rx * 1.45
					var ang := anim_time * 0.62 + fi * 1.1
					_draw_diamond(Vector2(x, y), rx, ry, ang, Color(0.28, 0.66, 0.20, alpha))
					_draw_diamond(Vector2(x, y), rx * 0.45, ry * 0.45, ang, Color(0.86, 0.99, 0.70, alpha * 0.90))
				else:
					var is_sage := (i % 4 == 1)
					var col := Color(0.36, 0.66, 0.26, alpha) if is_sage else Color(0.82, 0.54, 0.24, alpha)
					var rad := 1.4 + fmod(fi * 0.55, 1.2)
					draw_circle(Vector2(x, y), rad * 2.0, Color(col.r, col.g, col.b, alpha * 0.22))
					draw_circle(Vector2(x, y), rad, col)
		else:
			# 4) Delicate 4-point foreground sparkles strictly around the outer crystal arc & staff
			var edge_specs := [
				Vector3(0.06, 0.26, 0.4),
				Vector3(0.86, 0.16, 2.2),
				Vector3(1.01, 0.42, 3.8),
				Vector3(0.92, 0.84, 5.0),
			]
			for idx in range(edge_specs.size()):
				var sp: Vector3 = edge_specs[idx]
				var fi := float(idx)
				var x := sp.x * w + sin(anim_time * 0.76 + sp.z) * 4.0
				var y := sp.y * h + cos(anim_time * 1.02 + sp.z) * 5.5
				var tw := 0.45 + 0.55 * sin(anim_time * 2.1 + sp.z * 1.3)
				var a := tw * (0.28 + audio_pulse * 0.12)
				if sp.x > 0.5:
					var rx := 2.0 + fmod(fi * 0.5, 1.1)
					var ry := rx * 1.55
					_draw_diamond(Vector2(x, y), rx * 1.6, ry * 1.6, 0.35 + sp.z, Color(0.45, 0.84, 0.30, a * 0.22))
					_draw_diamond(Vector2(x, y), rx, ry, 0.35 + sp.z, Color(0.28, 0.62, 0.18, a * 0.70))
					_draw_diamond(Vector2(x, y), rx * 0.45, ry * 0.45, 0.35 + sp.z, Color(0.94, 1.0, 0.84, a))
				else:
					var r := 1.7 + fmod(fi * 0.45, 1.0)
					draw_circle(Vector2(x, y), r * 2.1, Color(0.84, 0.58, 0.28, a * 0.22))
					draw_circle(Vector2(x, y), r, Color(0.76, 0.48, 0.22, a * 0.68))
					draw_circle(Vector2(x, y), r * 0.45, Color(1.0, 0.96, 0.86, a * 0.92))
