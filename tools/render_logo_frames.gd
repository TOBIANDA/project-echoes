extends Control
## Renders seamless 4.8s loop frames of TitleLogo into temp folders for GIF/WebP export:
##   1) transparent_gif/  -> crisp 1-bit-friendly transparent alpha (no muddy shadow fringe)
##   2) transparent_webp/ -> full 8-bit alpha with soft feathered shadow & emerald blooms
##   3) banner/           -> full TitleLogo over official title-screen sky backdrop

const OUT_W := 960
const OUT_H := 320
const FPS := 24
const DURATION := 4.8
const TOTAL_FRAMES := 115 # 4.8s * 24fps = 115.2 -> exact 4.8s cycle

var _out_dir := ""
var _vp_gif: SubViewport
var _vp_webp: SubViewport
var _vp_banner: SubViewport
var _logo_gif: TitleLogo
var _logo_webp: TitleLogo
var _logo_banner: TitleLogo
var _frame_idx := 0
var _warmup := 2


func _ready() -> void:
	_out_dir = OS.get_environment("LOGO_EXPORT_DIR")
	if _out_dir.is_empty():
		_out_dir = ProjectSettings.globalize_path("res://exports/_logo_frames_tmp")
	DirAccess.make_dir_recursive_absolute(_out_dir.path_join("gif_alpha"))
	DirAccess.make_dir_recursive_absolute(_out_dir.path_join("webp_alpha"))
	DirAccess.make_dir_recursive_absolute(_out_dir.path_join("banner"))

	# Keep window tiny so it renders quickly without getting in the user's way
	get_window().size = Vector2i(320, 120)
	get_window().title = "Exporting PROJEKT:EKHOS Logo GIF..."

	_vp_gif = _make_viewport(true)
	_logo_gif = _build_logo_in(_vp_gif, false, true)

	_vp_webp = _make_viewport(true)
	_logo_webp = _build_logo_in(_vp_webp, false, false)

	_vp_banner = _make_viewport(false)
	_build_banner_backdrop(_vp_banner)
	_logo_banner = _build_logo_in(_vp_banner, true, false)

	print("LOGO_EXPORT: Initialized 3 SubViewports (", OUT_W, "x", OUT_H, ", ", TOTAL_FRAMES, " frames)")


func _make_viewport(transparent: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(OUT_W, OUT_H)
	vp.transparent_bg = transparent
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_2d = Viewport.MSAA_4X
	add_child(vp)
	return vp


func _build_banner_backdrop(vp: SubViewport) -> void:
	# Official game title-screen backdrop (sunlit wasteland sky + ruined-city silhouette)
	var bg_node := BackdropShape.new()
	bg_node.position = Vector2.ZERO
	bg_node.size = Vector2(OUT_W, OUT_H * 1.95)
	vp.add_child(bg_node)


func _build_logo_in(vp: SubViewport, _is_banner: bool, clean_1bit_gif: bool) -> TitleLogo:
	var logo := TitleLogo.new()
	# Center the 1200x380 logo cleanly inside 960x320 with generous margin so decor1..4 never clip!
	# Logo native visual span: x in [-40..1230], y in [30..375] -> scale 0.72 -> 864 x 273.6
	logo.size = Vector2(840.0, 266.0)
	logo.position = Vector2(46.0, 26.0)
	vp.add_child(logo)

	# Snap decor frequencies to exact integer multiples of TAU / 4.8s for a 100.0% seamless loop!
	var omega := TAU / DURATION
	for d in logo._decors:
		var fx: float = float(d["float_freq"].x)
		var fy: float = float(d["float_freq"].y)
		var fr: float = float(d["rot_freq"])
		d["float_freq"] = Vector2(maxf(1.0, round(fx / omega)) * omega, maxf(1.0, round(fy / omega)) * omega)
		d["rot_freq"] = maxf(1.0, round(fr / omega)) * omega

	if clean_1bit_gif:
		# For 1-bit transparent GIF, disable low-alpha feathered shadow & translucent halo layer
		# so edges stay razor-crisp with zero halo artifacts on any background!
		if logo._paper_shadow != null:
			logo._paper_shadow.visible = false
		if logo._fx_back != null:
			logo._fx_back.visible = false

	return logo


func _process(_delta: float) -> void:
	if _warmup > 0:
		_warmup -= 1
		_apply_t(0.0)
		return

	if _frame_idx >= TOTAL_FRAMES:
		print("LOGO_EXPORT: DONE (", TOTAL_FRAMES, " frames)")
		get_tree().quit(0)
		return

	# Save previous frame rendered by GPU, then advance to next frame's state
	var fname := "frame_%04d.png" % _frame_idx
	_vp_gif.get_texture().get_image().save_png(_out_dir.path_join("gif_alpha").path_join(fname))
	_vp_webp.get_texture().get_image().save_png(_out_dir.path_join("webp_alpha").path_join(fname))
	_vp_banner.get_texture().get_image().save_png(_out_dir.path_join("banner").path_join(fname))

	_frame_idx += 1
	if _frame_idx < TOTAL_FRAMES:
		var t_next := float(_frame_idx) / float(TOTAL_FRAMES) * DURATION
		_apply_t(t_next)


func _apply_t(t_loop: float) -> void:
	# Offset by +4.8s so startup exp(-t*3) decay is strictly 0.0
	var t_eval := DURATION + t_loop
	var omega := TAU / DURATION
	var audio_e := 0.24 + 0.14 * (0.5 + 0.5 * sin(t_loop * omega * 2.0))
	var mouse_n := Vector2(sin(t_loop * omega) * 0.16, cos(t_loop * omega) * 0.10)

	for logo in [_logo_gif, _logo_webp, _logo_banner]:
		logo.set_audit_state(t_eval, mouse_n, audio_e)
		# Override card root bob/sway/tilt to exact seamless omega period so frame 0 == frame N
		var card_bob_y := sin(t_loop * omega) * 2.0
		var card_sway_x := sin(t_loop * omega) * 0.9 - mouse_n.x * 1.4
		var card_tilt_deg := sin(t_loop * omega) * 0.26 + mouse_n.x * 0.18
		logo._card_root.position = Vector2(card_sway_x, card_bob_y)
		logo._card_root.rotation = deg_to_rad(card_tilt_deg)
		if logo._paper_shadow != null and logo._paper_shadow.visible:
			logo._paper_shadow.position = Vector2(
				4.0 + card_sway_x * 0.55 - mouse_n.x * 2.0,
				8.0 - card_bob_y * 0.26 + mouse_n.y * 1.4
			)
			logo._paper_shadow.rotation = logo._card_root.rotation
