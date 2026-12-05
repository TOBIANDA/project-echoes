extends Control

enum Screen { TITLE, MARKETPLACE, NEGOTIATION, ENDING, INTRO }

const COL_INK := Color("#3B281E")
const COL_CREAM := Color("#F6EFE2")
const COL_SAND := Color("#EDE4D3")
const COL_UMBER := Color("#694B33")
const COL_ORANGE := Color("#DF6B35")
const COL_ORANGE_HOVER := Color("#EC7D49")
const COL_TEAL := Color("#2F5D62")
const COL_TEAL_HOVER := Color("#3D767C")

var state := MarketplaceState.new()
var clock: RhythmClock
var manager: NegotiationManager
var juice: JuiceController

var current_screen: Screen = Screen.TITLE
var last_npc_played: Dictionary = {}
var last_risky_played: bool = false

var backdrop: BackdropShape
var title_screen: Control
var title_logo: TitleLogo
var intro_screen: Control
var market_screen: Control
var neg_screen: Control
var ending_screen: Control
var pause_overlay: Control
var settings_overlay: Control
var howto_overlay: Control
var inventory_overlay: Control
var tutorial_spotlight: TutorialSpotlight

enum TutStage {
	NONE,
	INTRO_PLAYER,
	INTRO_NPC,
	LISTEN_NPC,
	FREEZE_HIT_A1,
	PLAY_TO_A2,
	FREEZE_HIT_A2,
	PLAY_R1_REST,
	EXPLAIN_BAR,
	PLAY_R2_PRE_S,
	FREEZE_HIT_S,
	PLAY_R2_REST
}
var is_tutorial_mode: bool = false
var tut_stage: TutStage = TutStage.NONE
var _saved_unlocked_sounds: Array[String] = []

# Settings UI refs
var music_val_label: Label
var sfx_val_label: Label
var settings_to_market_btn: Button

# Marketplace UI refs (1 character per page + side info card)
var market_item_label: Label
var market_sounds_box: HBoxContainer
var market_hero_shape: CharacterShape
var market_name_plate: PanelContainer
var market_hero_name: Label
var market_hero_status: Label
var market_page_dots: Array[Button] = []
var market_stage_label: Label
var panel_npc_title: Label
var market_ask_box: ItemSlotWidget
var market_ask_name: Label
var market_offer_box: ItemSlotWidget
var market_offer_name: Label
var btn_safe: Button
var btn_risky: Button

# Negotiation UI refs (Figma WIREFRAME-AR INGAME layout)
var neg_stage: Control
var neg_hud: Control
var menu_btn: Button
var bar_lbl: Label
var haggle_widget: HaggleBarWidget
var warning_pill: PanelContainer
var warning_label: Label
var shortcut_lbl: Label
var carried_item_box: ItemSlotWidget
var carried_item_name: Label
var wanted_item_box: ItemSlotWidget
var wanted_item_name: Label
var round_label: Label
var hearts_label: Label
var sound_row: SoundRowWidget
var turn_pill_label: Label
var judgement_icon: TextureRect
var judgement_label: Label
var player_vocal_pop: Label
var player_card_panel: PanelContainer
var npc_frame_panel: PanelContainer
var npc_shape: CharacterShape
var npc_receptors: NpcVocalReceptors
var npc_mood_label: Label
var npc_name_label: Label
var npc_speech_label: Label
var beat_bar: BeatBar
var red_flash: ColorRect
var result_overlay: PanelContainer
var result_title: Label
var result_reward_wrap: VBoxContainer
var result_reward_box: ItemSlotWidget
var result_reward_name: Label
var result_body: Label
var result_primary_btn: Button
var result_secondary_btn: Button
var _last_won_is_ending: bool = false
var _spoken_pattern: Array[String] = []
var _solo_blend: float = 0.0
var judgement_font: Font = null
var _feedback_tex: Dictionary = {}
var _ui_tex: Dictionary = {}
var _mb_tex: Dictionary = {}
var _comic_tex: Array[Texture2D] = []
var _comic_bg_tex: Texture2D = null

# Audio & Music players for Title / Intro / Marketplace / UI SFX
var _market_bgm_player: AudioStreamPlayer
var _title_bgm_wav: AudioStream = null
var _intro_bgm_wav: AudioStream = null
var _market_bgm_wav: AudioStream = null
var _ui_sfx_player: AudioStreamPlayer
var _panel_sfx_player: AudioStreamPlayer
var _ui_click_wav: AudioStream = null
var _locked_sfx_wav: AudioStream = null
var _comic_fade_wavs: Array[AudioStream] = []
var _intro_typing_wav: AudioStream = null
var _intro_panel_sfx: Dictionary = {}
var _outro_panel_sfx: Dictionary = {}

# Intro & Outro Comic Strip + Inventory refs
var _intro_panels: Array[TextureRect] = []
var _intro_caption_labels: Array[Label] = []
var _intro_type_tween: Tween = null
var _intro_step: int = 0
var _intro_timer: float = 0.0
var _intro_played: bool = false
var _intro_next_btn: Button = null
var _intro_hint_lbl: Label = null
var _outro_container: Control = null
var _outro_card: Control = null
var _outro_steps: Array[Dictionary] = []
var _outro_step: int = 0
var _outro_timer: float = 0.0
var _ending_title_tag: Label = null
var _ending_badge: Label = null
var _ending_desc: Label = null
var _ending_btn: Button = null
var _current_level_keys: Array[String] = ["A", "S", "D", "F"]
var _inv_list_label: Label = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var font_path := "res://assets/drive/font/Almendra-Regular.ttf"
	if ResourceLoader.exists(font_path):
		var ui_font := load(font_path) as Font
		if ui_font != null:
			var app_theme := Theme.new()
			app_theme.default_font = ui_font
			theme = app_theme
	var judge_font_path := "res://assets/drive/font/CoffeeBrunch-vnrMM.ttf"
	if ResourceLoader.exists(judge_font_path):
		judgement_font = load(judge_font_path) as Font
	for fb_k in ["PERFECT", "GOOD", "MISS"]:
		var fb_p := "res://assets/drive/ASSET/feedback-beat/%s.png" % fb_k
		if ResourceLoader.exists(fb_p):
			_feedback_tex[fb_k] = load(fb_p) as Texture2D
	for ui_k in [
		"BACK", "CLOSE", "MENU_CARD", "card", "balon", "button-menu-in-game", "button-primer",
		"button-sekunder", "inventory-in-game", "our-item-card", "rival-item-card",
		"SLIDE_BAR-base", "SLIDE_BAR-bullet", "SLIDE_BAR-top", "text_block"
	]:
		var ui_p := "res://assets/drive/ASSET/UI/%s.png" % ui_k
		if ResourceLoader.exists(ui_p):
			_ui_tex[ui_k] = load(ui_p) as Texture2D
	for mb_k in [
		"wood_frame_panel", "rolled_scroll", "wax_seal", "parchment_banner",
		"square_parchment", "wood_plank_beam", "wood_board_npc", "arrow_left", "arrow_right",
		"btn_wood_close", "btn_wood_help", "ribbon_red", "ribbon_teal",
		"ribbon_olive", "pennant_purple", "pennant_teal", "pennant_olive",
		"pennant_red", "pennant_gold", "hex_brown", "hex_red", "hex_olive",
		"hex_slate", "hex_blue", "slot_wood", "map_route_strip", "wood_board_npc"
	]:
		var mb_p := "res://assets/moodboard/ui/%s.png" % mb_k
		if ResourceLoader.exists(mb_p):
			_mb_tex[mb_k] = load(mb_p) as Texture2D
	var comic_bg_p := "res://assets/drive/ASSET/komikStripIntro/backgroundnya.png"
	if ResourceLoader.exists(comic_bg_p):
		_comic_bg_tex = load(comic_bg_p) as Texture2D
	for ci in range(1, 5):
		var cp := "res://assets/drive/ASSET/komikStripIntro/%d.png" % ci
		_comic_tex.append((load(cp) as Texture2D) if ResourceLoader.exists(cp) else null)
	state.load_data("res://data/npcs.json")

	clock = RhythmClock.new()
	add_child(clock)
	manager = NegotiationManager.new()
	add_child(manager)
	juice = JuiceController.new()
	add_child(juice)

	_market_bgm_player = AudioStreamPlayer.new()
	_market_bgm_player.bus = "Music"
	add_child(_market_bgm_player)
	_title_bgm_wav = _load_looping_bgm("res://assets/audio/bgm/title_screen.wav")
	_intro_bgm_wav = _load_looping_bgm("res://assets/audio/bgm/intro_comic.wav")
	_market_bgm_wav = _load_looping_bgm("res://assets/audio/bgm/marketplace_how2play.wav")
	if _title_bgm_wav != null:
		_market_bgm_player.stream = _title_bgm_wav
	elif _market_bgm_wav != null:
		_market_bgm_player.stream = _market_bgm_wav

	_ui_sfx_player = AudioStreamPlayer.new()
	_ui_sfx_player.bus = "SFX"
	add_child(_ui_sfx_player)
	_panel_sfx_player = AudioStreamPlayer.new()
	_panel_sfx_player.bus = "SFX"
	add_child(_panel_sfx_player)
	if ResourceLoader.exists("res://assets/audio/sfx/ui_click.wav"):
		_ui_click_wav = load("res://assets/audio/sfx/ui_click.wav") as AudioStream
	if ResourceLoader.exists("res://assets/audio/sfx/bold_haggle_locked.wav"):
		_locked_sfx_wav = load("res://assets/audio/sfx/bold_haggle_locked.wav") as AudioStream
	for cf_i in range(1, 4):
		var cf_p := "res://assets/audio/sfx/comic_fade_%d.wav" % cf_i
		if ResourceLoader.exists(cf_p):
			_comic_fade_wavs.append(load(cf_p) as AudioStream)
	if ResourceLoader.exists("res://assets/audio/sfx/intro_typing.wav"):
		_intro_typing_wav = load("res://assets/audio/sfx/intro_typing.wav") as AudioStream
	for ip_k in [1, 3, 4]:
		var ip_p := "res://assets/audio/sfx/intro_panel_%d.wav" % ip_k
		if ResourceLoader.exists(ip_p):
			_intro_panel_sfx[ip_k] = load(ip_p) as AudioStream
	for op_k in [1, 2, 3, 4]:
		var op_p := "res://assets/audio/sfx/outro_panel_%d.wav" % op_k
		if ResourceLoader.exists(op_p):
			_outro_panel_sfx[op_k] = load(op_p) as AudioStream

	clock.beat_tick.connect(_on_beat_tick)
	manager.state_changed.connect(_on_neg_state_changed)
	manager.npc_vocalized.connect(_on_npc_vocalized)
	manager.judgement_made.connect(_on_judgement_made)
	manager.sustain_tick.connect(_on_sustain_tick)
	manager.npc_rejected.connect(_on_npc_rejected)
	manager.last_stand_started.connect(_on_last_stand_started)
	manager.negotiation_finished.connect(_on_neg_finished)

	_build_background()
	_build_title_screen()
	_build_intro_screen()
	_build_marketplace_screen()
	_build_negotiation_screen()
	_build_ending_screen()
	_build_pause_overlay()
	_build_settings_overlay()
	_build_howto_overlay()
	_build_inventory_overlay()
	_build_tutorial_spotlight()

	_apply_bus_volume("Music", 0.80)
	_apply_bus_volume("SFX", 0.80)
	_switch_screen(Screen.TITLE)


func _play_ui_click() -> void:
	if _ui_sfx_player != null and _ui_click_wav != null:
		_ui_sfx_player.stream = _ui_click_wav
		_ui_sfx_player.play()


func _play_locked_sfx() -> void:
	if _ui_sfx_player != null and _locked_sfx_wav != null:
		_ui_sfx_player.stream = _locked_sfx_wav
		_ui_sfx_player.play()


func _play_comic_fade(idx: int) -> void:
	if _ui_sfx_player != null and not _comic_fade_wavs.is_empty():
		_ui_sfx_player.stream = _comic_fade_wavs[idx % _comic_fade_wavs.size()]
		_ui_sfx_player.play()


func _attach_click_sfx(btn: BaseButton) -> void:
	if not btn.has_meta("_has_click_sfx"):
		btn.set_meta("_has_click_sfx", true)
		btn.pressed.connect(func():
			if not btn.get_meta("skip_click_sfx", false):
				_play_ui_click()
		)


func _make_tex_style(tex_key: String, m_l: float = 24.0, m_t: float = 18.0, m_r: float = 24.0, m_b: float = 18.0, mod_col: Color = Color.WHITE) -> StyleBox:
	var tex: Texture2D = _ui_tex.get(tex_key, null)
	if tex == null:
		return _make_card_style(COL_CREAM, COL_UMBER, 16)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = m_l
	sb.texture_margin_top = m_t
	sb.texture_margin_right = m_r
	sb.texture_margin_bottom = m_b
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	sb.modulate_color = mod_col
	return sb


func _make_mb_style(mb_key: String, m_l: float = 28.0, m_t: float = 24.0, m_r: float = 28.0, m_b: float = 24.0, mod_col: Color = Color.WHITE) -> StyleBox:
	var tex: Texture2D = _mb_tex.get(mb_key, null)
	if tex == null:
		return _make_card_style(COL_CREAM, COL_UMBER, 16)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = m_l
	sb.texture_margin_top = m_t
	sb.texture_margin_right = m_r
	sb.texture_margin_bottom = m_b
	sb.content_margin_left = 26.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	sb.modulate_color = mod_col
	return sb


func _add_mb_decal(parent: Node, mb_key: String, pos: Vector2, sz: Vector2, alpha: float = 1.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.position = pos
	tr.size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.modulate = Color(1.0, 1.0, 1.0, alpha)
	if _mb_tex.has(mb_key):
		tr.texture = _mb_tex[mb_key]
	parent.add_child(tr)
	return tr


func _style_hex_dot(btn: Button, hex_key: String) -> void:
	_attach_click_sfx(btn)
	var h_tex: Texture2D = _mb_tex.get(hex_key, null)
	if h_tex == null:
		_style_button(btn, COL_ORANGE, COL_ORANGE_HOVER)
		return
	var norm := StyleBoxTexture.new()
	norm.texture = h_tex
	var hov := StyleBoxTexture.new()
	hov.texture = h_tex
	hov.modulate_color = Color(1.15, 1.12, 1.08)
	var prs := StyleBoxTexture.new()
	prs.texture = h_tex
	prs.modulate_color = Color(0.85, 0.82, 0.80)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_color_override("font_color", Color("#FFF6E5"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("#FFE082"))


func _make_corner_close_btn(on_close: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.custom_minimum_size = Vector2(36, 36)
	btn.size = Vector2(36, 36)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	if _ui_tex.has("CLOSE"):
		btn.texture_normal = _ui_tex["CLOSE"]
	btn.mouse_entered.connect(func(): btn.modulate = Color(1.15, 1.10, 1.10))
	btn.mouse_exited.connect(func(): btn.modulate = Color.WHITE)
	btn.pressed.connect(func():
		_play_ui_click()
		on_close.call()
	)
	return btn


func _style_slider(sl: HSlider) -> void:
	if _ui_tex.has("SLIDE_BAR-bullet"):
		var bul: Texture2D = _ui_tex["SLIDE_BAR-bullet"]
		sl.add_theme_icon_override("grabber", bul)
		sl.add_theme_icon_override("grabber_highlight", bul)
	if _ui_tex.has("SLIDE_BAR-base"):
		var s_base := StyleBoxTexture.new()
		s_base.texture = _ui_tex["SLIDE_BAR-base"]
		s_base.texture_margin_left = 12
		s_base.texture_margin_right = 12
		s_base.texture_margin_top = 4
		s_base.texture_margin_bottom = 4
		s_base.content_margin_top = 10
		s_base.content_margin_bottom = 10
		sl.add_theme_stylebox_override("slider", s_base)
	if _ui_tex.has("SLIDE_BAR-top"):
		var s_top := StyleBoxTexture.new()
		s_top.texture = _ui_tex["SLIDE_BAR-top"]
		s_top.texture_margin_left = 10
		s_top.texture_margin_right = 10
		s_top.texture_margin_top = 4
		s_top.texture_margin_bottom = 4
		sl.add_theme_stylebox_override("grabber_area", s_top)
		sl.add_theme_stylebox_override("grabber_area_highlight", s_top)


func _apply_bus_volume(bus_name: String, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear_val, 0.0001)))


func _make_card_style(bg_col: Color = COL_CREAM, border_col: Color = COL_UMBER, radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


func _style_button(btn: Button, base_col: Color = COL_ORANGE, hover_col: Color = COL_ORANGE_HOVER) -> void:
	_attach_click_sfx(btn)
	var use_ribbon := (btn.custom_minimum_size.x >= 160.0 and _ui_tex.has("button-primer") and _ui_tex.has("button-sekunder"))
	if use_ribbon:
		var is_teal := (base_col.is_equal_approx(COL_TEAL))
		var tex_k := "button-sekunder" if is_teal else "button-primer"
		var tint := Color.WHITE
		if not is_teal and not base_col.is_equal_approx(COL_ORANGE):
			tint = base_col.lerp(Color.WHITE, 0.55)
		var normal := _make_tex_style(tex_k, 26, 16, 36, 16, tint)
		normal.content_margin_top = 8
		normal.content_margin_bottom = 8
		var hover := _make_tex_style(tex_k, 26, 16, 36, 16, tint * Color(1.12, 1.09, 1.05))
		hover.content_margin_top = 8
		hover.content_margin_bottom = 8
		var pressed := _make_tex_style(tex_k, 26, 16, 36, 16, tint * Color(0.84, 0.80, 0.78))
		pressed.content_margin_top = 8
		pressed.content_margin_bottom = 8
		var disabled := _make_tex_style(tex_k, 26, 16, 36, 16, Color(0.62, 0.58, 0.54, 0.82))
		disabled.content_margin_top = 8
		disabled.content_margin_bottom = 8
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)
	else:
		var normal := _make_card_style(base_col, COL_UMBER, 12)
		normal.content_margin_top = 8
		normal.content_margin_bottom = 8
		var hover := _make_card_style(hover_col, COL_UMBER, 12)
		hover.content_margin_top = 8
		hover.content_margin_bottom = 8
		var pressed := _make_card_style(base_col.darkened(0.18), COL_UMBER, 12)
		pressed.content_margin_top = 8
		pressed.content_margin_bottom = 8
		var disabled := _make_card_style(Color("#9A8F82"), Color("#6E655C"), 12)
		disabled.content_margin_top = 8
		disabled.content_margin_bottom = 8
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color("#DFD6CA"))


func _build_background() -> void:
	backdrop = BackdropShape.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)


func _build_title_screen() -> void:
	# Original centered Main Menu layout: Layered Artist LOGO (base + decor1..4 + FX) at top-center + MENU_CARD.png
	title_screen = Control.new()
	title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_screen)

	# Top-center Frameless Layered Official Artist Logo (torn-paper cutout + floating decor1..4 + FX)
	title_logo = TitleLogo.new()
	title_logo.position = Vector2(288, 36)
	title_logo.size = Vector2(660, 209)
	title_screen.add_child(title_logo)

	# Centered 4-button menu card (UI/MENU_CARD.png)
	var menu_card := PanelContainer.new()
	menu_card.position = Vector2(435, 278)
	menu_card.size = Vector2(410, 384)
	var mc_sb := _make_tex_style("MENU_CARD", 34, 30, 34, 30)
	mc_sb.content_margin_left = 36
	mc_sb.content_margin_right = 36
	mc_sb.content_margin_top = 28
	mc_sb.content_margin_bottom = 28
	menu_card.add_theme_stylebox_override("panel", mc_sb)
	title_screen.add_child(menu_card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 16)
	menu_card.add_child(mv)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(300, 58)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.add_theme_font_size_override("font_size", 24)
	_style_button(play_btn, COL_ORANGE, COL_ORANGE_HOVER)
	play_btn.pressed.connect(func():
		if not _intro_played:
			_start_comic_intro()
		else:
			_switch_screen(Screen.MARKETPLACE)
	)
	mv.add_child(play_btn)

	var tutorial_btn := Button.new()
	tutorial_btn.text = "TUTORIAL"
	tutorial_btn.custom_minimum_size = Vector2(300, 58)
	tutorial_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tutorial_btn.add_theme_font_size_override("font_size", 22)
	_style_button(tutorial_btn, Color("#C68B3C"), Color("#D99D4E"))
	tutorial_btn.pressed.connect(func(): _start_playable_tutorial())
	mv.add_child(tutorial_btn)

	var settings_btn := Button.new()
	settings_btn.text = "SETTINGS"
	settings_btn.custom_minimum_size = Vector2(300, 58)
	settings_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_btn.add_theme_font_size_override("font_size", 22)
	_style_button(settings_btn, COL_TEAL, COL_TEAL_HOVER)
	settings_btn.pressed.connect(func(): _open_settings(false))
	mv.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.text = "QUIT"
	quit_btn.custom_minimum_size = Vector2(300, 58)
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_btn.add_theme_font_size_override("font_size", 22)
	_style_button(quit_btn, Color("#8E5A4B"), Color("#A66B5A"))
	quit_btn.pressed.connect(func(): get_tree().quit())
	mv.add_child(quit_btn)

	# Developer quick button to preview Outro Comic Strip
	var dev_outro_btn := Button.new()
	dev_outro_btn.text = "DEV: OUTRO"
	dev_outro_btn.position = Vector2(1134, 672)
	dev_outro_btn.size = Vector2(126, 34)
	dev_outro_btn.add_theme_font_size_override("font_size", 13)
	_style_button(dev_outro_btn, Color(0.18, 0.14, 0.11, 0.86), COL_ORANGE)
	dev_outro_btn.pressed.connect(func(): _switch_screen(Screen.ENDING))
	title_screen.add_child(dev_outro_btn)


func _build_intro_screen() -> void:
	intro_screen = Control.new()
	intro_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_screen.visible = false
	add_child(intro_screen)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	if _comic_bg_tex != null:
		bg.texture = _comic_bg_tex
	intro_screen.add_child(bg)

	var panel_captions := [
		{ "pos": Vector2(968, 54), "text": "The bunker hatch creaks open..." },
		{ "pos": Vector2(46, 278), "text": "Nothing left outside but dust and ruins." },
		{ "pos": Vector2(856, 618), "text": "In this bazaar, voice is currency." },
		{ "pos": Vector2(46, 386), "text": "One last item to trade — time to haggle." },
	]

	_intro_panels.clear()
	_intro_caption_labels.clear()
	for i in range(4):
		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i < _comic_tex.size() and _comic_tex[i] != null:
			tr.texture = _comic_tex[i]
		tr.visible = false
		tr.modulate.a = 0.0
		intro_screen.add_child(tr)

		# Classic comic-book narration caption box placed at varied positions per panel
		var cap_cfg: Dictionary = panel_captions[i]
		var cap_box := PanelContainer.new()
		cap_box.position = cap_cfg["pos"]
		cap_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cb_sb := StyleBoxFlat.new()
		cb_sb.bg_color = Color("#F7EED8")
		cb_sb.border_color = Color("#241B16")
		cb_sb.set_border_width_all(2)
		cb_sb.set_corner_radius_all(2)
		cb_sb.shadow_color = Color(0.10, 0.07, 0.05, 0.72)
		cb_sb.shadow_size = 1
		cb_sb.shadow_offset = Vector2(3, 3)
		cb_sb.content_margin_left = 12
		cb_sb.content_margin_right = 12
		cb_sb.content_margin_top = 6
		cb_sb.content_margin_bottom = 6
		cap_box.add_theme_stylebox_override("panel", cb_sb)
		tr.add_child(cap_box)

		var cap_lbl := Label.new()
		cap_lbl.text = String(cap_cfg["text"])
		cap_lbl.visible_characters = 0
		cap_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap_lbl.add_theme_font_size_override("font_size", 16)
		cap_lbl.add_theme_color_override("font_color", Color("#241B16"))
		cap_box.add_child(cap_lbl)

		_intro_panels.append(tr)
		_intro_caption_labels.append(cap_lbl)

	# Click anywhere on any panel to reveal the next panel (or enter Marketplace on last panel)
	var click_catch := Control.new()
	click_catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	click_catch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	click_catch.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_advance_comic_intro()
	)
	intro_screen.add_child(click_catch)

	# Frameless text-only "Lewati" button (no background box) in top-right corner
	var skip_btn := Button.new()
	skip_btn.text = "Skip »"
	skip_btn.flat = true
	skip_btn.position = Vector2(1148, 4)
	skip_btn.size = Vector2(118, 30)
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip_btn.add_theme_font_size_override("font_size", 16)
	skip_btn.add_theme_color_override("font_color", Color("#F6EFE2"))
	skip_btn.add_theme_color_override("font_hover_color", Color("#FFE082"))
	skip_btn.add_theme_color_override("font_pressed_color", Color("#DF6B35"))
	skip_btn.add_theme_color_override("font_outline_color", Color("#1A130F"))
	skip_btn.add_theme_constant_override("outline_size", 4)
	for sb_name in ["normal", "hover", "pressed", "focus"]:
		skip_btn.add_theme_stylebox_override(sb_name, StyleBoxEmpty.new())
	_attach_click_sfx(skip_btn)
	skip_btn.pressed.connect(func():
		_intro_played = true
		_switch_screen(Screen.MARKETPLACE)
	)
	intro_screen.add_child(skip_btn)


func _start_comic_intro() -> void:
	_intro_step = 0
	_intro_timer = 0.0
	if _intro_type_tween != null and _intro_type_tween.is_valid():
		_intro_type_tween.kill()
	for i in range(_intro_panels.size()):
		var p := _intro_panels[i]
		p.visible = false
		p.modulate.a = 0.0
		p.position = Vector2(0, 14)
		if i < _intro_caption_labels.size():
			_intro_caption_labels[i].visible_characters = 0
	_switch_screen(Screen.INTRO)
	_reveal_comic_panel(0)


func _reveal_comic_panel(idx: int) -> void:
	if idx < 0 or idx >= _intro_panels.size():
		return
	# Ensure any previously revealed panel finishes its typewriter cleanly
	if _intro_type_tween != null and _intro_type_tween.is_valid():
		_intro_type_tween.kill()
	for prev_i in range(idx):
		if prev_i < _intro_caption_labels.size():
			_intro_caption_labels[prev_i].visible_characters = -1

	var p := _intro_panels[idx]
	p.visible = true
	p.modulate.a = 0.0
	p.position = Vector2(0, 16)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_comic_fade(idx)
	var sfx_map := { 0: 1, 2: 3, 3: 4 }
	if sfx_map.has(idx):
		_play_panel_sfx(_intro_panel_sfx.get(sfx_map[idx], null))

	# Smooth typewriter reveal for this panel's comic narration + typing SFX
	if idx < _intro_caption_labels.size():
		var lbl := _intro_caption_labels[idx]
		var total_chars := lbl.text.length()
		lbl.visible_characters = 0
		var dur := clampf(float(total_chars) / 42.0, 0.42, 1.05)
		_intro_type_tween = create_tween()
		_intro_type_tween.tween_interval(0.16)
		if _intro_typing_wav != null and not sfx_map.has(idx):
			_intro_type_tween.tween_callback(func(): _play_panel_sfx(_intro_typing_wav))
		_intro_type_tween.tween_property(lbl, "visible_characters", total_chars, dur)
	if _intro_next_btn != null:
		_intro_next_btn.text = "ENTER BAZAAR ▶" if idx >= 3 else "NEXT ▶"


func _advance_comic_intro() -> void:
	if _intro_step < 3:
		_intro_step += 1
		_intro_timer = 0.0
		_reveal_comic_panel(_intro_step)
	else:
		_intro_played = true
		_switch_screen(Screen.MARKETPLACE)


func _build_settings_overlay() -> void:
	# Matches Figma wireframe "SET": centered card with MUSIC VOLUME & SFX VOLUME + numeric value + BACK
	settings_overlay = Control.new()
	settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_overlay.visible = false
	add_child(settings_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.11, 0.16, 0.18, 0.72)
	settings_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -245
	card.offset_right = 245
	card.offset_top = -235
	card.offset_bottom = 235
	var s_sb := _make_tex_style("MENU_CARD", 36, 32, 36, 32)
	s_sb.content_margin_left = 34
	s_sb.content_margin_right = 34
	s_sb.content_margin_top = 24
	s_sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", s_sb)
	settings_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(vbox)

	var header := Label.new()
	header.text = "SETTINGS"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 32)
	header.add_theme_color_override("font_color", COL_UMBER)
	vbox.add_child(header)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(160, 3)
	div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	div.color = Color(0.41, 0.29, 0.20, 0.45)
	vbox.add_child(div)

	# MUSIC VOLUME
	var m_lbl := Label.new()
	m_lbl.text = "MUSIC VOLUME"
	m_lbl.add_theme_font_size_override("font_size", 16)
	m_lbl.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(m_lbl)

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 14)
	vbox.add_child(m_row)

	var m_slider := HSlider.new()
	m_slider.min_value = 0.0
	m_slider.max_value = 100.0
	m_slider.step = 1.0
	m_slider.value = 80.0
	m_slider.custom_minimum_size = Vector2(0, 36)
	m_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_slider(m_slider)
	m_row.add_child(m_slider)

	music_val_label = Label.new()
	music_val_label.text = "80"
	music_val_label.custom_minimum_size = Vector2(36, 0)
	music_val_label.add_theme_font_size_override("font_size", 16)
	music_val_label.add_theme_color_override("font_color", COL_INK)
	m_row.add_child(music_val_label)

	m_slider.value_changed.connect(func(v: float):
		music_val_label.text = str(int(v))
		_apply_bus_volume("Music", v / 100.0)
	)

	# SFX VOLUME
	var s_lbl := Label.new()
	s_lbl.text = "SFX VOLUME"
	s_lbl.add_theme_font_size_override("font_size", 16)
	s_lbl.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(s_lbl)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 14)
	vbox.add_child(s_row)

	var s_slider := HSlider.new()
	s_slider.min_value = 0.0
	s_slider.max_value = 100.0
	s_slider.step = 1.0
	s_slider.value = 80.0
	s_slider.custom_minimum_size = Vector2(0, 36)
	s_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_slider(s_slider)
	s_row.add_child(s_slider)

	sfx_val_label = Label.new()
	sfx_val_label.text = "80"
	sfx_val_label.custom_minimum_size = Vector2(36, 0)
	sfx_val_label.add_theme_font_size_override("font_size", 16)
	sfx_val_label.add_theme_color_override("font_color", COL_INK)
	s_row.add_child(sfx_val_label)

	s_slider.value_changed.connect(func(v: float):
		sfx_val_label.text = str(int(v))
		_apply_bus_volume("SFX", v / 100.0)
	)

	settings_to_market_btn = Button.new()
	settings_to_market_btn.text = "BACK TO MARKET"
	settings_to_market_btn.custom_minimum_size = Vector2(280, 48)
	settings_to_market_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_to_market_btn.add_theme_font_size_override("font_size", 16)
	_style_button(settings_to_market_btn, COL_TEAL, COL_TEAL_HOVER)
	settings_to_market_btn.pressed.connect(func():
		settings_overlay.visible = false
		_switch_screen(Screen.MARKETPLACE)
	)
	vbox.add_child(settings_to_market_btn)

	var back_btn := Button.new()
	back_btn.text = "BACK"
	back_btn.custom_minimum_size = Vector2(280, 52)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_btn.add_theme_font_size_override("font_size", 18)
	_style_button(back_btn, COL_ORANGE, COL_ORANGE_HOVER)
	back_btn.pressed.connect(func():
		settings_overlay.visible = false
		if current_screen == Screen.NEGOTIATION:
			manager.set_paused(false)
	)
	vbox.add_child(back_btn)

	var s_close := _make_corner_close_btn(func():
		settings_overlay.visible = false
		if current_screen == Screen.NEGOTIATION:
			manager.set_paused(false)
	)
	s_close.set_anchors_preset(Control.PRESET_CENTER)
	s_close.offset_left = 194
	s_close.offset_right = 232
	s_close.offset_top = -222
	s_close.offset_bottom = -184
	settings_overlay.add_child(s_close)


func _build_pause_overlay() -> void:
	# Matches Figma WIREFRAME-AR "NEGOITATION MENU": PAUSED card with SETTINGS / MAIN MENU / BACK
	pause_overlay = Control.new()
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	add_child(pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.11, 0.16, 0.18, 0.72)
	pause_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -245
	card.offset_right = 245
	card.offset_top = -225
	card.offset_bottom = 225
	var p_sb := _make_tex_style("MENU_CARD", 36, 32, 36, 32)
	p_sb.content_margin_left = 34
	p_sb.content_margin_right = 34
	p_sb.content_margin_top = 24
	p_sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", p_sb)
	pause_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	card.add_child(vbox)

	var p_hdr := Label.new()
	p_hdr.text = "PAUSED"
	p_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_hdr.add_theme_font_size_override("font_size", 34)
	p_hdr.add_theme_color_override("font_color", COL_UMBER)
	vbox.add_child(p_hdr)

	var p_div := ColorRect.new()
	p_div.custom_minimum_size = Vector2(150, 3)
	p_div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p_div.color = Color(0.41, 0.29, 0.20, 0.45)
	vbox.add_child(p_div)

	var btn_set := Button.new()
	btn_set.text = "SETTINGS"
	btn_set.custom_minimum_size = Vector2(300, 56)
	btn_set.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_set.add_theme_font_size_override("font_size", 20)
	_style_button(btn_set, COL_TEAL, COL_TEAL_HOVER)
	btn_set.pressed.connect(func():
		pause_overlay.visible = false
		_open_settings(true)
	)
	vbox.add_child(btn_set)

	var btn_mm := Button.new()
	btn_mm.text = "MAIN MENU"
	btn_mm.custom_minimum_size = Vector2(300, 56)
	btn_mm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_mm.add_theme_font_size_override("font_size", 20)
	_style_button(btn_mm, Color("#8E5A4B"), Color("#A66B5A"))
	btn_mm.pressed.connect(func():
		pause_overlay.visible = false
		manager.stop_negotiation()
		_switch_screen(Screen.TITLE)
	)
	vbox.add_child(btn_mm)

	var btn_back := Button.new()
	btn_back.text = "BACK"
	btn_back.custom_minimum_size = Vector2(300, 56)
	btn_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_back.add_theme_font_size_override("font_size", 20)
	_style_button(btn_back, COL_ORANGE, COL_ORANGE_HOVER)
	btn_back.pressed.connect(func():
		pause_overlay.visible = false
		manager.set_paused(false)
	)
	vbox.add_child(btn_back)

	var p_close := _make_corner_close_btn(func():
		pause_overlay.visible = false
		manager.set_paused(false)
	)
	p_close.set_anchors_preset(Control.PRESET_CENTER)
	p_close.offset_left = 194
	p_close.offset_right = 232
	p_close.offset_top = -212
	p_close.offset_bottom = -174
	pause_overlay.add_child(p_close)


func _build_inventory_overlay() -> void:
	inventory_overlay = Control.new()
	inventory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	inventory_overlay.visible = false
	add_child(inventory_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.11, 0.16, 0.18, 0.68)
	inventory_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -255
	card.offset_right = 255
	card.offset_top = -205
	card.offset_bottom = 205
	card.add_theme_stylebox_override("panel", _make_tex_style("MENU_CARD", 36, 32, 36, 32))
	inventory_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "BARTER BAG & VOICES"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 28)
	hdr.add_theme_color_override("font_color", COL_UMBER)
	vbox.add_child(hdr)

	_inv_list_label = Label.new()
	_inv_list_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inv_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inv_list_label.custom_minimum_size = Vector2(410, 175)
	_inv_list_label.add_theme_font_size_override("font_size", 17)
	_inv_list_label.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(_inv_list_label)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(220, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.add_theme_font_size_override("font_size", 18)
	_style_button(close_btn, COL_ORANGE, COL_ORANGE_HOVER)
	close_btn.pressed.connect(func(): inventory_overlay.visible = false)
	vbox.add_child(close_btn)

	var i_close := _make_corner_close_btn(func(): inventory_overlay.visible = false)
	i_close.set_anchors_preset(Control.PRESET_CENTER)
	i_close.offset_left = 204
	i_close.offset_right = 242
	i_close.offset_top = -194
	i_close.offset_bottom = -156
	inventory_overlay.add_child(i_close)


func _open_inventory() -> void:
	if _inv_list_label != null:
		var lines := PackedStringArray()
		lines.append("Carrying: %s" % state.get_item_name(state.current_item_id))
		lines.append("")
		lines.append("Unlocked Voices (%d / 4):" % state.unlocked_sounds.size())
		for k in ["A", "S", "D", "F"]:
			if state.unlocked_sounds.has(k):
				lines.append("  ✓ [%s] \"%s\"" % [k, state.get_sound_vowel(k)])
			else:
				lines.append("  🔒 [%s] Locked" % k)
		_inv_list_label.text = "\n".join(lines)
	inventory_overlay.visible = true


func _open_settings(from_ingame: bool) -> void:
	settings_to_market_btn.visible = from_ingame
	settings_overlay.visible = true


func _build_marketplace_screen() -> void:
	# 1-character-per-page Marketplace over connected 4-panel panoramic background
	market_screen = Control.new()
	market_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(market_screen)

	# Clean frameless top controls: Back (top-left) and Tutorial ? (top-right) only
	market_item_label = null
	market_sounds_box = null
	market_page_dots.clear()

	var back_menu_btn := TextureButton.new()
	back_menu_btn.position = Vector2(28, 22)
	back_menu_btn.size = Vector2(52, 44)
	back_menu_btn.ignore_texture_size = true
	back_menu_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	back_menu_btn.tooltip_text = "Back to Main Menu"
	if _ui_tex.has("BACK"):
		back_menu_btn.texture_normal = _ui_tex["BACK"]
	back_menu_btn.mouse_entered.connect(func(): back_menu_btn.modulate = Color(1.16, 1.12, 1.06))
	back_menu_btn.mouse_exited.connect(func(): back_menu_btn.modulate = Color.WHITE)
	_attach_click_sfx(back_menu_btn)
	back_menu_btn.pressed.connect(func(): _switch_screen(Screen.TITLE))
	market_screen.add_child(back_menu_btn)

	var help_btn := Button.new()
	help_btn.position = Vector2(1208, 22)
	help_btn.size = Vector2(44, 44)
	help_btn.text = "?"
	help_btn.tooltip_text = "Start Interactive Tutorial"
	help_btn.add_theme_font_size_override("font_size", 20)
	_style_button(help_btn, COL_TEAL, COL_TEAL_HOVER)
	help_btn.pressed.connect(func(): _start_playable_tutorial())
	market_screen.add_child(help_btn)

	# LEFT / RIGHT PAGE ARROWS
	var prev_btn := Button.new()
	prev_btn.position = Vector2(24, 326)
	prev_btn.size = Vector2(48, 64)
	prev_btn.text = "◀"
	prev_btn.add_theme_font_size_override("font_size", 24)
	_style_button(prev_btn, Color(0.23, 0.16, 0.12, 0.88), COL_ORANGE)
	prev_btn.pressed.connect(func():
		state.select_prev()
		_refresh_marketplace(-1)
	)
	market_screen.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.position = Vector2(1208, 326)
	next_btn.size = Vector2(48, 64)
	next_btn.text = "▶"
	next_btn.add_theme_font_size_override("font_size", 24)
	_style_button(next_btn, Color(0.23, 0.16, 0.12, 0.88), COL_ORANGE)
	next_btn.pressed.connect(func():
		state.select_next()
		_refresh_marketplace(1)
	)
	market_screen.add_child(next_btn)

	# LEFT-CENTER HERO CHARACTER SHOWCASE (large portrait flush with nameplate below)
	market_hero_shape = CharacterShape.new()
	market_hero_shape.position = Vector2(115, 114)
	market_hero_shape.size = Vector2(490, 506)
	market_screen.add_child(market_hero_shape)

	market_name_plate = PanelContainer.new()
	market_name_plate.position = Vector2(170, 614)
	market_name_plate.size = Vector2(380, 68)
	var np_style := _make_card_style(Color(0.18, 0.13, 0.10, 0.90), COL_UMBER, 14)
	np_style.content_margin_top = 6
	np_style.content_margin_bottom = 6
	market_name_plate.add_theme_stylebox_override("panel", np_style)
	market_screen.add_child(market_name_plate)

	var np_v := VBoxContainer.new()
	np_v.alignment = BoxContainer.ALIGNMENT_CENTER
	np_v.add_theme_constant_override("separation", 2)
	market_name_plate.add_child(np_v)

	market_hero_name = Label.new()
	market_hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_hero_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	market_hero_name.add_theme_font_size_override("font_size", 22)
	market_hero_name.add_theme_color_override("font_color", COL_CREAM)
	np_v.add_child(market_hero_name)

	market_hero_status = Label.new()
	market_hero_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_hero_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	market_hero_status.add_theme_font_size_override("font_size", 14)
	market_hero_status.visible = false
	np_v.add_child(market_hero_status)

	# RIGHT SIDE INFO & ACTION CARD (Artist UI/card.png — wooden clipboard + craft paper + nailed top strip)
	var panel := PanelContainer.new()
	panel.position = Vector2(636, 114)
	panel.size = Vector2(544, 522)
	var p_style := _make_tex_style("card" if _ui_tex.has("card") else "MENU_CARD", 56, 84, 56, 44)
	p_style.content_margin_left = 48
	p_style.content_margin_right = 48
	p_style.content_margin_top = 96
	p_style.content_margin_bottom = 34
	panel.add_theme_stylebox_override("panel", p_style)
	market_screen.add_child(panel)

	var p_vbox := VBoxContainer.new()
	p_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_theme_constant_override("separation", 18)
	panel.add_child(p_vbox)

	# Clipboard top nailed strip title: "Trade Offer" (so NPC name appears only once under portrait)
	panel_npc_title = Label.new()
	panel_npc_title.text = "Trade Offer"
	panel_npc_title.position = Vector2(760, 150)
	panel_npc_title.size = Vector2(296, 48)
	panel_npc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_npc_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel_npc_title.add_theme_font_size_override("font_size", 26)
	panel_npc_title.add_theme_color_override("font_color", COL_UMBER)
	market_screen.add_child(panel_npc_title)

	# Developer quick button to preview Outro Comic Strip
	var m_dev_outro := Button.new()
	m_dev_outro.text = "DEV: OUTRO"
	m_dev_outro.position = Vector2(1134, 672)
	m_dev_outro.size = Vector2(126, 34)
	m_dev_outro.add_theme_font_size_override("font_size", 13)
	_style_button(m_dev_outro, Color(0.18, 0.14, 0.11, 0.86), COL_ORANGE)
	m_dev_outro.pressed.connect(func(): _switch_screen(Screen.ENDING))
	market_screen.add_child(m_dev_outro)

	# Unified Open Spiral Book (UI/inventory-in-game.png): Left page = Asking for, Right page = Offering
	var trade_book := Control.new()
	trade_book.custom_minimum_size = Vector2(408, 200)
	trade_book.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p_vbox.add_child(trade_book)

	var book_shadow := Panel.new()
	book_shadow.position = Vector2(2, 3)
	book_shadow.size = Vector2(404, 194)
	book_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs_sb := StyleBoxFlat.new()
	bs_sb.bg_color = Color(0, 0, 0, 0)
	bs_sb.shadow_color = Color(0.16, 0.10, 0.05, 0.22)
	bs_sb.shadow_size = 10
	bs_sb.shadow_offset = Vector2(2, 5)
	bs_sb.corner_radius_top_left = 8
	bs_sb.corner_radius_top_right = 8
	bs_sb.corner_radius_bottom_left = 8
	bs_sb.corner_radius_bottom_right = 8
	book_shadow.add_theme_stylebox_override("panel", bs_sb)
	trade_book.add_child(book_shadow)

	var book_tex := TextureRect.new()
	book_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book_tex.stretch_mode = TextureRect.STRETCH_SCALE
	book_tex.position = Vector2.ZERO
	book_tex.size = Vector2(408, 200)
	book_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ui_tex.has("inventory-in-game"):
		book_tex.texture = _ui_tex["inventory-in-game"]
	trade_book.add_child(book_tex)

	# Left Page: Asking for
	var ask_col := VBoxContainer.new()
	ask_col.position = Vector2(14, 10)
	ask_col.size = Vector2(160, 180)
	ask_col.alignment = BoxContainer.ALIGNMENT_CENTER
	ask_col.add_theme_constant_override("separation", 2)
	trade_book.add_child(ask_col)

	var ask_hdr := Label.new()
	ask_hdr.text = "Asking for"
	ask_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask_hdr.add_theme_font_size_override("font_size", 14)
	ask_hdr.add_theme_color_override("font_color", COL_INK)
	ask_col.add_child(ask_hdr)

	market_ask_box = ItemSlotWidget.new()
	market_ask_box.set_transparent_bg(true)
	market_ask_box.custom_minimum_size = Vector2(138, 124)
	market_ask_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ask_col.add_child(market_ask_box)

	market_ask_name = Label.new()
	market_ask_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_ask_name.add_theme_font_size_override("font_size", 15)
	market_ask_name.add_theme_color_override("font_color", COL_UMBER)
	ask_col.add_child(market_ask_name)

	# Right Page: Offering
	var off_col := VBoxContainer.new()
	off_col.position = Vector2(234, 10)
	off_col.size = Vector2(160, 180)
	off_col.alignment = BoxContainer.ALIGNMENT_CENTER
	off_col.add_theme_constant_override("separation", 2)
	trade_book.add_child(off_col)

	var off_hdr := Label.new()
	off_hdr.text = "Offering"
	off_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_hdr.add_theme_font_size_override("font_size", 14)
	off_hdr.add_theme_color_override("font_color", COL_INK)
	off_col.add_child(off_hdr)

	market_offer_box = ItemSlotWidget.new()
	market_offer_box.set_transparent_bg(true)
	market_offer_box.custom_minimum_size = Vector2(138, 124)
	market_offer_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	off_col.add_child(market_offer_box)

	market_offer_name = Label.new()
	market_offer_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_offer_name.add_theme_font_size_override("font_size", 15)
	market_offer_name.add_theme_color_override("font_color", COL_UMBER)
	off_col.add_child(market_offer_name)

	# Stacked Action Buttons (matched typography size for EASY HAGGLE and BOLD HAGGLE)
	btn_safe = Button.new()
	btn_safe.custom_minimum_size = Vector2(410, 52)
	btn_safe.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_safe.add_theme_font_size_override("font_size", 17)
	_style_button(btn_safe, COL_TEAL, COL_TEAL_HOVER)
	btn_safe.pressed.connect(func(): _begin_selected_negotiation(false))
	p_vbox.add_child(btn_safe)

	btn_risky = Button.new()
	btn_risky.custom_minimum_size = Vector2(410, 52)
	btn_risky.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_risky.add_theme_font_size_override("font_size", 17)
	_style_button(btn_risky, COL_ORANGE, COL_ORANGE_HOVER)
	btn_risky.pressed.connect(func(): _begin_selected_negotiation(true))
	p_vbox.add_child(btn_risky)


func _build_negotiation_screen() -> void:
	# Exact Figma WIREFRAME-AR "INGAME" layout scaled to 1280x720
	neg_screen = Control.new()
	neg_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(neg_screen)

	neg_stage = Control.new()
	neg_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	neg_stage.pivot_offset = Vector2(930, 320)
	neg_screen.add_child(neg_stage)

	neg_hud = Control.new()
	neg_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	neg_hud.mouse_filter = Control.MOUSE_FILTER_PASS
	neg_hud.pivot_offset = Vector2(640, 360)
	neg_screen.add_child(neg_hud)

	# Top-right MENU button shifted right so the red string exits off the right screen edge cleanly
	menu_btn = Button.new()
	menu_btn.text = "MENU"
	menu_btn.position = Vector2(1152, 8)
	menu_btn.size = Vector2(154, 52)
	menu_btn.add_theme_font_size_override("font_size", 16)
	_attach_click_sfx(menu_btn)
	var m_norm := _make_tex_style("button-menu-in-game", 14, 12, 52, 12)
	m_norm.content_margin_left = 4
	m_norm.content_margin_right = 56
	var m_hov := _make_tex_style("button-menu-in-game", 14, 12, 52, 12, Color(1.08, 1.04, 0.98))
	m_hov.content_margin_left = 4
	m_hov.content_margin_right = 56
	var m_prs := _make_tex_style("button-menu-in-game", 14, 12, 52, 12, Color(0.86, 0.82, 0.78))
	m_prs.content_margin_left = 4
	m_prs.content_margin_right = 56
	menu_btn.add_theme_stylebox_override("normal", m_norm)
	menu_btn.add_theme_stylebox_override("hover", m_hov)
	menu_btn.add_theme_stylebox_override("pressed", m_prs)
	menu_btn.add_theme_color_override("font_color", COL_UMBER)
	menu_btn.add_theme_color_override("font_hover_color", COL_ORANGE)
	menu_btn.add_theme_color_override("font_pressed_color", COL_INK)
	menu_btn.pressed.connect(func():
		pause_overlay.visible = true
		manager.set_paused(true)
	)
	neg_hud.add_child(menu_btn)

	# Top-center BAR NEGO + Warning Pill (pinned to neg_hud)
	bar_lbl = Label.new()
	bar_lbl.text = "DEAL BAR"
	bar_lbl.position = Vector2(140, 26)
	bar_lbl.size = Vector2(120, 22)
	bar_lbl.add_theme_font_size_override("font_size", 14)
	bar_lbl.add_theme_color_override("font_color", COL_CREAM)
	neg_hud.add_child(bar_lbl)

	warning_pill = PanelContainer.new()
	warning_pill.position = Vector2(420, 12)
	warning_pill.size = Vector2(440, 32)
	var wp_style := _make_card_style(COL_CREAM, COL_UMBER, 16)
	wp_style.content_margin_top = 3
	wp_style.content_margin_bottom = 3
	warning_pill.add_theme_stylebox_override("panel", wp_style)
	neg_hud.add_child(warning_pill)

	warning_label = Label.new()
	warning_label.text = "Don't stay in NO DEAL area for too long !!!"
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.add_theme_font_size_override("font_size", 14)
	warning_label.add_theme_color_override("font_color", COL_INK)
	warning_pill.add_child(warning_label)

	haggle_widget = HaggleBarWidget.new()
	haggle_widget.position = Vector2(140, 42)
	haggle_widget.size = Vector2(1000, 62)
	neg_hud.add_child(haggle_widget)

	# LEFT PANEL: Widened PLAYER Card aligned cleanly with BAR NEGO & TMPT BEAT left edge (x=136..488)
	player_card_panel = PanelContainer.new()
	player_card_panel.position = Vector2(136, 114)
	player_card_panel.size = Vector2(352, 384)
	player_card_panel.pivot_offset = player_card_panel.size * 0.5
	var pc_sb := _make_tex_style("MENU_CARD", 30, 26, 30, 26)
	pc_sb.content_margin_left = 34
	pc_sb.content_margin_right = 24
	player_card_panel.add_theme_stylebox_override("panel", pc_sb)
	neg_stage.add_child(player_card_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	player_card_panel.add_child(pv)

	var p_hdr := Label.new()
	p_hdr.text = "PLAYER"
	p_hdr.add_theme_font_size_override("font_size", 20)
	p_hdr.add_theme_color_override("font_color", COL_UMBER)
	pv.add_child(p_hdr)

	var items_book := Control.new()
	items_book.custom_minimum_size = Vector2(290, 152)
	items_book.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(items_book)

	var neg_book_tex := TextureRect.new()
	neg_book_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	neg_book_tex.stretch_mode = TextureRect.STRETCH_SCALE
	neg_book_tex.position = Vector2.ZERO
	neg_book_tex.size = Vector2(290, 152)
	neg_book_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ui_tex.has("inventory-in-game"):
		neg_book_tex.texture = _ui_tex["inventory-in-game"]
	items_book.add_child(neg_book_tex)

	# Left page: Your Item
	var c_col := VBoxContainer.new()
	c_col.position = Vector2(8, 6)
	c_col.size = Vector2(114, 140)
	c_col.alignment = BoxContainer.ALIGNMENT_CENTER
	c_col.add_theme_constant_override("separation", 2)
	items_book.add_child(c_col)
	var c_lbl := Label.new()
	c_lbl.text = "Your Item"
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.add_theme_font_size_override("font_size", 12)
	c_lbl.add_theme_color_override("font_color", COL_INK)
	c_col.add_child(c_lbl)
	carried_item_box = ItemSlotWidget.new()
	carried_item_box.set_transparent_bg(true)
	carried_item_box.custom_minimum_size = Vector2(96, 94)
	carried_item_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c_col.add_child(carried_item_box)
	carried_item_name = Label.new()
	carried_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	carried_item_name.add_theme_font_size_override("font_size", 13)
	carried_item_name.add_theme_color_override("font_color", COL_INK)
	c_col.add_child(carried_item_name)

	# Right page: Target Item
	var w_col := VBoxContainer.new()
	w_col.position = Vector2(168, 6)
	w_col.size = Vector2(114, 140)
	w_col.alignment = BoxContainer.ALIGNMENT_CENTER
	w_col.add_theme_constant_override("separation", 2)
	items_book.add_child(w_col)
	var w_lbl := Label.new()
	w_lbl.text = "Target Item"
	w_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w_lbl.add_theme_font_size_override("font_size", 12)
	w_lbl.add_theme_color_override("font_color", COL_INK)
	w_col.add_child(w_lbl)
	wanted_item_box = ItemSlotWidget.new()
	wanted_item_box.set_transparent_bg(true)
	wanted_item_box.custom_minimum_size = Vector2(96, 94)
	wanted_item_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w_col.add_child(wanted_item_box)
	wanted_item_name = Label.new()
	wanted_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wanted_item_name.add_theme_font_size_override("font_size", 13)
	wanted_item_name.add_theme_color_override("font_color", COL_INK)
	w_col.add_child(wanted_item_name)

	round_label = Label.new()
	round_label.text = "Round 1/2"
	round_label.add_theme_font_size_override("font_size", 17)
	round_label.add_theme_color_override("font_color", COL_UMBER)
	pv.add_child(round_label)

	var suara_lbl := Label.new()
	suara_lbl.text = "Voices"
	suara_lbl.add_theme_font_size_override("font_size", 14)
	suara_lbl.add_theme_color_override("font_color", COL_INK)
	pv.add_child(suara_lbl)

	sound_row = SoundRowWidget.new()
	sound_row.custom_minimum_size = Vector2(236, 56)
	sound_row.setup(state)
	sound_row.sound_clicked.connect(_on_sound_key)
	pv.add_child(sound_row)

	# FLOATING JUDGEMENT ARTWORK centered cleanly in open arena gap (x=488..756) above TMPT BEAT
	judgement_icon = TextureRect.new()
	judgement_icon.position = Vector2(490, 396)
	judgement_icon.size = Vector2(264, 72)
	judgement_icon.pivot_offset = judgement_icon.size * 0.5
	judgement_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	judgement_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	judgement_icon.visible = false
	neg_hud.add_child(judgement_icon)

	judgement_label = Label.new()
	judgement_label.position = Vector2(482, 434)
	judgement_label.size = Vector2(280, 82)
	judgement_label.pivot_offset = judgement_label.size * 0.5
	judgement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judgement_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	if judgement_font != null:
		judgement_label.add_theme_font_override("font", judgement_font)
	judgement_label.add_theme_font_size_override("font_size", 34)
	judgement_label.add_theme_color_override("font_color", Color("#FFE066"))
	judgement_label.add_theme_color_override("font_outline_color", Color("#241914"))
	judgement_label.add_theme_constant_override("outline_size", 8)
	judgement_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	judgement_label.add_theme_constant_override("shadow_offset_x", 3)
	judgement_label.add_theme_constant_override("shadow_offset_y", 3)
	judgement_label.text = "READY!"
	neg_hud.add_child(judgement_label)

	# RIGHT-CENTER NPC SHOWCASE (enlarged & lowered so bottom rests flush against TMPT BEAT box)
	npc_frame_panel = PanelContainer.new()
	npc_frame_panel.position = Vector2(726, 126)
	npc_frame_panel.size = Vector2(448, 442)
	npc_frame_panel.pivot_offset = npc_frame_panel.size * 0.5
	npc_frame_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	neg_stage.add_child(npc_frame_panel)

	var npc_inner := Control.new()
	npc_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	npc_frame_panel.add_child(npc_inner)

	npc_shape = CharacterShape.new()
	npc_shape.position = Vector2(12, 16)
	npc_shape.size = Vector2(424, 422)
	npc_inner.add_child(npc_shape)

	# Floating comic vocal pop near PLAYER card when hitting A/S/D/F
	player_vocal_pop = Label.new()
	player_vocal_pop.position = Vector2(436, 188)
	player_vocal_pop.size = Vector2(120, 60)
	player_vocal_pop.pivot_offset = Vector2(60, 30)
	player_vocal_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if judgement_font != null:
		player_vocal_pop.add_theme_font_override("font", judgement_font)
	player_vocal_pop.add_theme_font_size_override("font_size", 32)
	player_vocal_pop.add_theme_color_override("font_outline_color", Color("#241914"))
	player_vocal_pop.add_theme_constant_override("outline_size", 7)
	player_vocal_pop.visible = false
	neg_stage.add_child(player_vocal_pop)

	# Hidden legacy mood label ref (NPC face art already expresses mood directly)
	var mood_pill := PanelContainer.new()
	mood_pill.visible = false
	npc_inner.add_child(mood_pill)

	npc_mood_label = Label.new()
	npc_mood_label.text = ""
	mood_pill.add_child(npc_mood_label)

	# Speech bubble using Artist UI/balon.png — ONLY for NPC spoken words/vocals
	var bubble_wrap := Control.new()
	bubble_wrap.position = Vector2(552, 166)
	bubble_wrap.size = Vector2(214, 134)
	neg_stage.add_child(bubble_wrap)

	var speech_bubble := PanelContainer.new()
	speech_bubble.position = Vector2(0, 0)
	speech_bubble.size = Vector2(214, 134)
	if _ui_tex.has("balon"):
		var sb_tex := StyleBoxTexture.new()
		sb_tex.texture = _ui_tex["balon"]
		sb_tex.content_margin_left = 18
		sb_tex.content_margin_right = 18
		sb_tex.content_margin_top = 14
		sb_tex.content_margin_bottom = 32
		speech_bubble.add_theme_stylebox_override("panel", sb_tex)
	else:
		var sb_style := _make_card_style(COL_CREAM, COL_UMBER, 16)
		sb_style.content_margin_left = 12
		sb_style.content_margin_right = 12
		sb_style.content_margin_top = 10
		sb_style.content_margin_bottom = 10
		speech_bubble.add_theme_stylebox_override("panel", sb_style)
	bubble_wrap.add_child(speech_bubble)

	npc_speech_label = Label.new()
	npc_speech_label.text = "..."
	npc_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	npc_speech_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	npc_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	npc_speech_label.add_theme_font_size_override("font_size", 19)
	npc_speech_label.add_theme_color_override("font_color", COL_UMBER)
	speech_bubble.add_child(npc_speech_label)

	# FNF-style 4 colored vocal circles right below NPC speech bubble that light up as NPC sings!
	npc_receptors = NpcVocalReceptors.new()
	npc_receptors.position = Vector2(556, 294)
	npc_receptors.size = Vector2(218, 60)
	npc_receptors.setup(state)
	neg_stage.add_child(npc_receptors)

	npc_name_label = Label.new()
	npc_name_label.position = Vector2(726, 526)
	npc_name_label.size = Vector2(448, 26)
	npc_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	npc_name_label.add_theme_font_size_override("font_size", 18)
	npc_name_label.add_theme_color_override("font_color", COL_CREAM)
	npc_name_label.add_theme_color_override("font_outline_color", Color("#241914"))
	npc_name_label.add_theme_constant_override("outline_size", 5)
	neg_stage.add_child(npc_name_label)

	# BOTTOM HUD: TMPT BEAT & shortcut hint (fade/slide cleanly away during NPC Solo Zoom!)
	beat_bar = BeatBar.new()
	beat_bar.position = Vector2(140, 530)
	beat_bar.size = Vector2(1000, 142)
	beat_bar.setup(manager, clock, state)
	neg_hud.add_child(beat_bar)

	red_flash = ColorRect.new()
	red_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	red_flash.color = Color(0.9, 0.15, 0.12, 0.0)
	red_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	neg_screen.add_child(red_flash)

	juice.bind_targets(neg_stage, npc_shape, player_card_panel, red_flash, neg_hud)

	# Result Popup Overlay (UI/MENU_CARD.png)
	result_overlay = PanelContainer.new()
	result_overlay.position = Vector2(360, 140)
	result_overlay.size = Vector2(560, 404)
	result_overlay.visible = false
	result_overlay.add_theme_stylebox_override("panel", _make_tex_style("MENU_CARD", 36, 30, 36, 30))
	neg_screen.add_child(result_overlay)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 12)
	result_overlay.add_child(rv)

	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 32)
	rv.add_child(result_title)

	# Visual Reward Item Box (shown on Win, hidden on Fail)
	result_reward_wrap = VBoxContainer.new()
	result_reward_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	result_reward_wrap.add_theme_constant_override("separation", 6)
	rv.add_child(result_reward_wrap)

	var rew_hdr := Label.new()
	rew_hdr.text = "ITEM ACQUIRED"
	rew_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rew_hdr.add_theme_font_size_override("font_size", 13)
	rew_hdr.add_theme_color_override("font_color", COL_TEAL)
	result_reward_wrap.add_child(rew_hdr)

	var rew_frame := PanelContainer.new()
	rew_frame.custom_minimum_size = Vector2(128, 126)
	rew_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rew_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	result_reward_wrap.add_child(rew_frame)

	result_reward_box = ItemSlotWidget.new()
	result_reward_box.set_card_bg(_ui_tex.get("rival-item-card", null), 8.0)
	result_reward_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_reward_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rew_frame.add_child(result_reward_box)

	result_reward_name = Label.new()
	result_reward_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_reward_name.add_theme_font_size_override("font_size", 20)
	result_reward_name.add_theme_color_override("font_color", COL_UMBER)
	result_reward_wrap.add_child(result_reward_name)

	result_body = Label.new()
	result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_body.add_theme_font_size_override("font_size", 16)
	result_body.add_theme_color_override("font_color", COL_INK)
	rv.add_child(result_body)

	var r_btns := HBoxContainer.new()
	r_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	r_btns.add_theme_constant_override("separation", 16)
	rv.add_child(r_btns)

	result_primary_btn = Button.new()
	result_primary_btn.custom_minimum_size = Vector2(200, 48)
	result_primary_btn.add_theme_font_size_override("font_size", 17)
	_style_button(result_primary_btn, COL_ORANGE, COL_ORANGE_HOVER)
	r_btns.add_child(result_primary_btn)

	result_secondary_btn = Button.new()
	result_secondary_btn.custom_minimum_size = Vector2(180, 48)
	result_secondary_btn.add_theme_font_size_override("font_size", 17)
	_style_button(result_secondary_btn, COL_TEAL, COL_TEAL_HOVER)
	r_btns.add_child(result_secondary_btn)


func _load_looping_bgm(res_path: String) -> AudioStream:
	if not ResourceLoader.exists(res_path):
		return null
	var loaded := load(res_path)
	if loaded is AudioStreamWAV:
		var wav: AudioStreamWAV = loaded.duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		return wav
	return loaded as AudioStream


func _play_panel_sfx(wav: AudioStream) -> void:
	if _panel_sfx_player != null and wav != null:
		_panel_sfx_player.stream = wav
		_panel_sfx_player.play()


func _build_ending_screen() -> void:
	ending_screen = Control.new()
	ending_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ending_screen)

	# 1. Artist Outro Comic Strip (3 pages: 1.1+1.2 -> 2 -> 3.1+3.2) shown first on ending!
	_outro_container = Control.new()
	_outro_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_screen.add_child(_outro_container)

	var o_bg := TextureRect.new()
	o_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	o_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	o_bg.stretch_mode = TextureRect.STRETCH_SCALE
	var o_bg_p := "res://assets/drive/ASSET/komikOutro/background.png"
	if ResourceLoader.exists(o_bg_p):
		o_bg.texture = load(o_bg_p) as Texture2D
	_outro_container.add_child(o_bg)

	var outro_defs := [
		{ "path": "res://assets/drive/ASSET/komikOutro/1/1.1.png", "page": 0, "sfx": 1 },
		{ "path": "res://assets/drive/ASSET/komikOutro/1/1.2.png", "page": 0, "sfx": 2 },
		{ "path": "res://assets/drive/ASSET/komikOutro/2/2.png", "page": 1, "sfx": 3 },
		{ "path": "res://assets/drive/ASSET/komikOutro/3/3.1.png", "page": 2, "sfx": 4 },
		{ "path": "res://assets/drive/ASSET/komikOutro/3/3.2.png", "page": 2, "sfx": 0 },
	]
	_outro_steps.clear()
	for d in outro_defs:
		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(String(d["path"])):
			tr.texture = load(String(d["path"])) as Texture2D
		tr.visible = false
		_outro_container.add_child(tr)
		_outro_steps.append({ "node": tr, "page": int(d["page"]), "sfx": int(d["sfx"]) })

	var o_click := Control.new()
	o_click.set_anchors_preset(Control.PRESET_FULL_RECT)
	o_click.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	o_click.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_advance_outro_comic()
	)
	_outro_container.add_child(o_click)

	var o_skip := Button.new()
	o_skip.text = "Skip »"
	o_skip.flat = true
	o_skip.position = Vector2(1148, 4)
	o_skip.size = Vector2(118, 30)
	o_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	o_skip.add_theme_font_size_override("font_size", 16)
	o_skip.add_theme_color_override("font_color", Color("#F6EFE2"))
	o_skip.add_theme_color_override("font_hover_color", Color("#FFE082"))
	o_skip.add_theme_color_override("font_outline_color", Color("#1A130F"))
	o_skip.add_theme_constant_override("outline_size", 4)
	for sb_name in ["normal", "hover", "pressed", "focus"]:
		o_skip.add_theme_stylebox_override(sb_name, StyleBoxEmpty.new())
	_attach_click_sfx(o_skip)
	o_skip.pressed.connect(func(): _show_ending_card())
	_outro_container.add_child(o_skip)

	# 2. Final Ending Card (with attached "THE END" top title placeholder; dynamic Easy vs Bold Master text)
	var end_wrap := Control.new()
	end_wrap.set_anchors_preset(Control.PRESET_CENTER)
	end_wrap.offset_left = -360
	end_wrap.offset_right = 360
	end_wrap.offset_top = -215
	end_wrap.offset_bottom = 215
	end_wrap.visible = false
	ending_screen.add_child(end_wrap)
	_outro_card = end_wrap

	var card := PanelContainer.new()
	card.position = Vector2(0, 34)
	card.size = Vector2(720, 386)
	var ec_sb := _make_tex_style("MENU_CARD", 38, 32, 38, 32)
	ec_sb.content_margin_left = 48
	ec_sb.content_margin_right = 48
	ec_sb.content_margin_top = 44
	ec_sb.content_margin_bottom = 32
	card.add_theme_stylebox_override("panel", ec_sb)
	end_wrap.add_child(card)

	# Attached "THE END" top title placeholder overlapping the top edge of the card
	var title_tag := PanelContainer.new()
	title_tag.position = Vector2(215, 0)
	title_tag.size = Vector2(290, 62)
	var tt_sb := _make_tex_style("text_block", 30, 14, 30, 14)
	tt_sb.content_margin_left = 20
	tt_sb.content_margin_right = 20
	tt_sb.content_margin_top = 8
	tt_sb.content_margin_bottom = 8
	title_tag.add_theme_stylebox_override("panel", tt_sb)
	end_wrap.add_child(title_tag)

	_ending_title_tag = Label.new()
	_ending_title_tag.text = "THE END"
	_ending_title_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_title_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ending_title_tag.add_theme_font_size_override("font_size", 28)
	_ending_title_tag.add_theme_color_override("font_color", COL_UMBER)
	title_tag.add_child(_ending_title_tag)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	card.add_child(vbox)

	_ending_badge = Label.new()
	_ending_badge.text = "TOO BAD"
	_ending_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_badge.add_theme_font_size_override("font_size", 42)
	_ending_badge.add_theme_color_override("font_color", COL_ORANGE)
	vbox.add_child(_ending_badge)

	_ending_desc = Label.new()
	_ending_desc.text = "All you did is for nothing xixixi"
	_ending_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_desc.custom_minimum_size = Vector2(580, 0)
	_ending_desc.add_theme_font_size_override("font_size", 22)
	_ending_desc.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(_ending_desc)

	_ending_btn = Button.new()
	_ending_btn.text = "TRY BOLD HAGGLE"
	_ending_btn.custom_minimum_size = Vector2(280, 56)
	_ending_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ending_btn.add_theme_font_size_override("font_size", 21)
	_style_button(_ending_btn, COL_ORANGE, COL_ORANGE_HOVER)
	vbox.add_child(_ending_btn)


func _build_howto_overlay() -> void:
	# Kept minimal as an unused container for backwards safety; playable tutorial uses TutorialSpotlight
	howto_overlay = Control.new()
	howto_overlay.visible = false
	add_child(howto_overlay)


func _build_tutorial_spotlight() -> void:
	tutorial_spotlight = TutorialSpotlight.new()
	add_child(tutorial_spotlight)
	tutorial_spotlight.continue_pressed.connect(_on_tutorial_continue)
	tutorial_spotlight.skip_pressed.connect(func(): _exit_tutorial_mode(true))


func _start_playable_tutorial() -> void:
	is_tutorial_mode = true
	tut_stage = TutStage.INTRO_PLAYER
	_saved_unlocked_sounds = state.unlocked_sounds.duplicate()
	state.unlocked_sounds = ["A"]

	var tutorial_npc := {
		"npc_id": "elder_trader",
		"display_name": "Elder Trader (Practice)",
		"stage": "Tutorial",
		"bpm": 70,
		"risky_bpm_bonus": 0,
		"required_item": "wooden_stick",
		"reward_item": "stone",
		"unlocks_sound": "",
		"accent_color": "#8E8C62",
		"rounds": [
			{
				"round_number": 1,
				"beats_per_turn": 4,
				"notes": [
					{ "beat": 1.0, "sound": "A" },
					{ "beat": 2.0, "sound": "A" },
					{ "beat": 3.0, "sound": "A" },
					{ "beat": 4.0, "sound": "A" }
				]
			},
			{
				"round_number": 2,
				"beats_per_turn": 4,
				"notes": [
					{ "beat": 1.0, "sound": "A" },
					{ "beat": 2.0, "sound": "A" },
					{ "beat": 3.0, "sound": "S" },
					{ "beat": 4.0, "sound": "A" }
				]
			}
		]
	}

	last_npc_played = tutorial_npc
	last_risky_played = false
	backdrop.set_bg_index(0, true)
	_start_negotiation(tutorial_npc, false)
	manager.set_paused(true)

	# Step 1: Spotlight PLAYER card (Barang dibawa/diminta & Sound buttons)
	tutorial_spotlight.show_coach(
		"STEP 1 / 6",
		"Meet Your PLAYER Card & Voices",
		"On the left is your status: Your Item, Target Item, current round, and unlocked voice keys ([A]).",
		Rect2(134, 112, 354, 390),
		Vector2(520, 210),
		"NEXT ▶",
		false,
		false
	)


func _exit_tutorial_mode(go_to_title: bool) -> void:
	is_tutorial_mode = false
	tut_stage = TutStage.NONE
	tutorial_spotlight.hide_coach()
	if not _saved_unlocked_sounds.is_empty():
		state.unlocked_sounds = _saved_unlocked_sounds.duplicate()
	manager.stop_negotiation()
	if go_to_title:
		_switch_screen(Screen.TITLE)


func _on_tutorial_continue() -> void:
	if not is_tutorial_mode:
		return
	match tut_stage:
		TutStage.INTRO_PLAYER:
			tut_stage = TutStage.INTRO_NPC
			tutorial_spotlight.show_coach(
				"STEP 2 / 6",
				"Listen to the Trader",
				"On the right is the Elder Trader. On her turn, she sings a vocal pattern through voice & speech bubbles. Listen to her rhythm!",
				Rect2(666, 122, 576, 408),
				Vector2(160, 210),
				"LISTEN TO NPC ▶",
				false,
				false
			)
		TutStage.INTRO_NPC:
			tut_stage = TutStage.LISTEN_NPC
			tutorial_spotlight.show_coach(
				"STEP 2 / 6",
				"Listen to the NPC Pattern...",
				"Watch the AA pattern in the speech bubble. Your [A] notes will glide in smoothly from the right!",
				Rect2(),
				Vector2(410, 118),
				"",
				false,
				true
			)
			manager.set_paused(false)
		TutStage.EXPLAIN_BAR:
			tut_stage = TutStage.PLAY_R2_PRE_S
			tutorial_spotlight.show_coach(
				"STEP 5 / 6",
				"Round 2: Listen to [A] & [S]!",
				"New voice [S] (UU) is now unlocked! Listen closely, then answer — time will pause briefly on your first [S] note.",
				Rect2(),
				Vector2(410, 118),
				"",
				false,
				true
			)
			manager.set_paused(false)


func _process(delta: float) -> void:
	if current_screen == Screen.INTRO and intro_screen != null and intro_screen.visible:
		_intro_timer += delta
		if _intro_step < 3 and _intro_timer >= 2.2:
			_intro_timer = 0.0
			_intro_step += 1
			_reveal_comic_panel(_intro_step)

	if current_screen == Screen.ENDING and _outro_container != null and _outro_container.visible:
		_outro_timer += delta
		if _outro_timer >= 2.6:
			_outro_timer = 0.0
			_advance_outro_comic()

	# Cinematic FNF NPC Solo Camera + HUD Reveal
	if current_screen == Screen.NEGOTIATION and neg_stage != null:
		var cur_beat := clock.get_current_beat() if clock != null else 0.0
		var want_solo: bool = (not is_tutorial_mode) and manager.is_npc_camera_focus(cur_beat)
		if npc_receptors != null:
			npc_receptors.set_npc_turn_active(want_solo)
		var target_solo := 1.0 if want_solo else 0.0
		var speed := 11.5 if want_solo else 15.0
		_solo_blend = lerpf(_solo_blend, target_solo, clampf(delta * speed, 0.0, 1.0))
		if absf(_solo_blend - target_solo) < 0.004:
			_solo_blend = target_solo

		var s := _solo_blend
		var cam_z := lerpf(1.0, 1.18, s)
		var cam_pan_x := lerpf(0.0, -210.0, s)
		var cam_pan_y := lerpf(0.0, 28.0, s)
		neg_stage.pivot_offset = Vector2(930.0, 110.0)
		neg_stage.scale = Vector2(cam_z, cam_z)
		neg_stage.position.x = cam_pan_x
		neg_stage.position.y = cam_pan_y
		backdrop.set_stage_camera(cam_z, Vector2(930.0, 110.0), Vector2(930.0 + cam_pan_x, 110.0 + cam_pan_y))

		# Hide Player Card, TMPT BEAT, Shortcut & warning banner during NPC Solo Zoom so only BAR NEGO + NPC remain!
		var ui_alpha := clampf(1.0 - s * 1.65, 0.0, 1.0)
		if player_card_panel != null:
			player_card_panel.modulate.a = ui_alpha
			player_card_panel.position.x = lerpf(136.0, 18.0, s)
			player_card_panel.visible = (ui_alpha > 0.02)
		if beat_bar != null:
			beat_bar.modulate.a = ui_alpha
			beat_bar.position.y = lerpf(530.0, 628.0, s)
			beat_bar.visible = (ui_alpha > 0.02)
		if shortcut_lbl != null:
			shortcut_lbl.modulate.a = ui_alpha
			shortcut_lbl.visible = (ui_alpha > 0.02)
		if warning_pill != null:
			warning_pill.modulate.a = ui_alpha
		if bar_lbl != null:
			bar_lbl.modulate.a = ui_alpha
		if menu_btn != null:
			menu_btn.modulate.a = lerpf(1.0, 0.30, s)
		if s > 0.15 and judgement_icon != null and judgement_label != null:
			judgement_icon.modulate.a = ui_alpha
			judgement_label.modulate.a = ui_alpha
		else:
			if judgement_icon != null:
				judgement_icon.modulate.a = 1.0
			if judgement_label != null:
				judgement_label.modulate.a = 1.0

	if not is_tutorial_mode or current_screen != Screen.NEGOTIATION or manager.is_paused:
		return
	var cur_b := clock.get_current_beat()

	# Freeze 1: First [A] note right at the golden Hit Zone
	if tut_stage == TutStage.LISTEN_NPC and manager.player_notes.size() > 0:
		var b0 := float(manager.player_notes[0]["abs_beat"])
		if cur_b >= b0 - 0.04:
			tut_stage = TutStage.FREEZE_HIT_A1
			manager.set_paused(true)
			tutorial_spotlight.show_coach(
				"STEP 3 / 6",
				"STOP! Press [A] Now",
				"See the [A] note aligned on the yellow target zone (PERFECT)!\nPress [A] on your keyboard right now!",
				Rect2(138, 520, 310, 148),
				Vector2(476, 330),
				"",
				true,
				false
			)
	# Freeze 2: Second [A] note to reinforce exact timing
	elif tut_stage == TutStage.PLAY_TO_A2 and manager.player_notes.size() > 1:
		var b1 := float(manager.player_notes[1]["abs_beat"])
		if cur_b >= b1 - 0.04:
			tut_stage = TutStage.FREEZE_HIT_A2
			manager.set_paused(true)
			tutorial_spotlight.show_coach(
				"STEP 3 / 6",
				"Nice! Press [A] One More Time",
				"Just like before — when [A] enters the yellow zone, hit [A]! Then try the next 2 beats without stopping.",
				Rect2(138, 520, 310, 148),
				Vector2(476, 330),
				"",
				true,
				false
			)
	# Freeze 3: First [S] note in Round 2 (index 6: R1 has 4 notes [0..3], R2 has A[4], A[5], S[6], A[7])
	elif tut_stage == TutStage.PLAY_R2_PRE_S and manager.player_notes.size() > 6:
		var b6 := float(manager.player_notes[6]["abs_beat"])
		if cur_b >= b6 - 0.04:
			tut_stage = TutStage.FREEZE_HIT_S
			manager.set_paused(true)
			tutorial_spotlight.show_coach(
				"STEP 6 / 6",
				"STOP! New Voice [S] (UU)",
				"The blue [S] note is right on the target line!\nPress [S] on your keyboard now!",
				Rect2(138, 520, 310, 148),
				Vector2(476, 330),
				"",
				true,
				false
			)


func _switch_screen(target: Screen) -> void:
	current_screen = target
	title_screen.visible = (target == Screen.TITLE)
	if intro_screen != null:
		intro_screen.visible = (target == Screen.INTRO)
	market_screen.visible = (target == Screen.MARKETPLACE)
	neg_screen.visible = (target == Screen.NEGOTIATION)
	ending_screen.visible = (target == Screen.ENDING)
	backdrop.set_darkened(target == Screen.NEGOTIATION)
	backdrop.set_show_crowd(target == Screen.NEGOTIATION)
	if target == Screen.TITLE or target == Screen.ENDING or target == Screen.INTRO:
		backdrop.set_boss_atmosphere(false)
	if target == Screen.TITLE and title_logo != null:
		title_logo.play_entrance()

	# Screen-specific looping BGM vs Negotiation BPM-locked BGM
	if target == Screen.NEGOTIATION:
		if _market_bgm_player != null and _market_bgm_player.playing:
			_market_bgm_player.stop()
	else:
		var desired_bgm: AudioStream = _market_bgm_wav
		if target == Screen.TITLE and _title_bgm_wav != null:
			desired_bgm = _title_bgm_wav
		elif target == Screen.INTRO and _intro_bgm_wav != null:
			desired_bgm = _intro_bgm_wav
		if _market_bgm_player != null and desired_bgm != null:
			if _market_bgm_player.stream != desired_bgm or not _market_bgm_player.playing:
				_market_bgm_player.stream = desired_bgm
				_market_bgm_player.play()

	if target == Screen.ENDING:
		_start_outro_comic()

	if target == Screen.MARKETPLACE:
		manager.stop_negotiation()
		backdrop.reset_stage_camera()
		_refresh_marketplace(0)
	elif target != Screen.NEGOTIATION:
		backdrop.reset_stage_camera()


func _start_outro_comic() -> void:
	if _outro_steps.is_empty():
		_show_ending_card()
		return
	_outro_step = 0
	_outro_timer = 0.0
	if _outro_container != null:
		_outro_container.visible = true
	if _outro_card != null:
		_outro_card.visible = false
	for s in _outro_steps:
		var tr: TextureRect = s["node"]
		tr.visible = false
		tr.modulate.a = 0.0
	_reveal_outro_step(0)


func _reveal_outro_step(idx: int) -> void:
	if idx < 0 or idx >= _outro_steps.size():
		_show_ending_card()
		return
	_outro_timer = 0.0
	var cur_page: int = int(_outro_steps[idx]["page"])
	for i in range(_outro_steps.size()):
		var tr_i: TextureRect = _outro_steps[i]["node"]
		var pg_i: int = int(_outro_steps[i]["page"])
		if pg_i != cur_page:
			tr_i.visible = false
		elif i < idx:
			tr_i.visible = true
			tr_i.modulate.a = 1.0
	var cur_node: TextureRect = _outro_steps[idx]["node"]
	cur_node.visible = true
	cur_node.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(cur_node, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_play_comic_fade(idx)
	var sfx_id: int = int(_outro_steps[idx]["sfx"])
	if sfx_id > 0:
		_play_panel_sfx(_outro_panel_sfx.get(sfx_id, null))


func _advance_outro_comic() -> void:
	_outro_timer = 0.0
	if _outro_step + 1 < _outro_steps.size():
		_outro_step += 1
		_reveal_outro_step(_outro_step)
	else:
		_show_ending_card()


func _show_ending_card() -> void:
	_outro_timer = 0.0
	if _outro_container != null:
		_outro_container.visible = false
	if _outro_card != null:
		_outro_card.visible = true
	var all_bold := state.has_completed_all_bold()
	if _ending_title_tag != null:
		_ending_title_tag.text = "THE END"
	if _ending_btn != null:
		for c in _ending_btn.pressed.get_connections():
			_ending_btn.pressed.disconnect(c["callable"])
	if all_bold:
		if _ending_badge != null:
			_ending_badge.text = "CONGRATULATION"
			_ending_badge.add_theme_color_override("font_color", COL_ORANGE)
		if _ending_desc != null:
			_ending_desc.text = "You have finished all Bold Haggle levels.\nYou are a master negotiator!"
		if _ending_btn != null:
			_ending_btn.text = "MAIN MENU"
			_ending_btn.pressed.connect(func():
				state.reset_progress()
				_switch_screen(Screen.TITLE)
			)
	else:
		if _ending_badge != null:
			_ending_badge.text = "TOO BAD"
			_ending_badge.add_theme_color_override("font_color", Color("#C93B3B"))
		if _ending_desc != null:
			_ending_desc.text = "All you did is for nothing xixixi"
		if _ending_btn != null:
			_ending_btn.text = "TRY BOLD HAGGLE"
			_ending_btn.pressed.connect(func():
				state.has_reached_ending = true
				_switch_screen(Screen.MARKETPLACE)
			)


func _refresh_marketplace(slide_dir: int = 0) -> void:
	backdrop.set_bg_index(state.selected_npc_index, false)
	if slide_dir != 0:
		market_hero_shape.trigger_slide(slide_dir)
	if market_item_label != null:
		market_item_label.text = "Carrying: %s" % state.get_item_name(state.current_item_id)

	if market_sounds_box != null:
		for child in market_sounds_box.get_children():
			child.queue_free()
		for k in ["A", "S", "D", "F"]:
			var lbl := Label.new()
			var unlocked := state.unlocked_sounds.has(k)
			lbl.text = (" %s:%s " % [k, state.get_sound_vowel(k)]) if unlocked else " ? "
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", state.get_sound_color(k) if unlocked else Color(0.55, 0.50, 0.45))
			market_sounds_box.add_child(lbl)

	# Update top-right page indicator dots (1..4)
	for i in range(market_page_dots.size()):
		var dot := market_page_dots[i]
		var npc_i: Dictionary = state.npcs[i]
		var is_cur := (i == state.selected_npc_index)
		var is_done := state.is_npc_completed(String(npc_i["npc_id"]))
		if is_cur:
			_style_button(dot, COL_ORANGE, COL_ORANGE_HOVER)
		elif is_done:
			_style_button(dot, Color("#5E9E6B"), Color("#70B47E"))
		else:
			_style_button(dot, Color("#8E8072"), Color("#A19385"))

	var sel := state.get_selected_npc()
	if sel.is_empty():
		return

	var npc_id := String(sel["npc_id"])
	var is_boss := (npc_id == "tribal_leader")
	backdrop.set_boss_atmosphere(is_boss, 0.28)
	var np_style := _make_card_style(
		Color(0.12, 0.22, 0.19, 0.94) if is_boss else Color(0.18, 0.13, 0.10, 0.90),
		Color("#26887D") if is_boss else COL_UMBER,
		14
	)
	np_style.content_margin_top = 6
	np_style.content_margin_bottom = 6
	market_name_plate.add_theme_stylebox_override("panel", np_style)
	market_hero_name.add_theme_color_override("font_color", Color("#FFE082") if is_boss else COL_CREAM)
	var completed := state.is_npc_completed(npc_id)
	var can_trade := state.can_negotiate_with(sel)
	var base_bpm := int(sel.get("bpm", 90))
	var bonus_bpm := int(sel.get("risky_bpm_bonus", 15))
	var round_count: int = sel.get("rounds", []).size()
	var req_id := String(sel["required_item"])
	var rew_id := String(sel["reward_item"])

	# Hero portrait showcase on the left-center
	market_hero_shape.setup(
		npc_id,
		Color.from_string(String(sel.get("accent_color", "#8E8C62")), Color.WHITE),
		""
	)
	market_hero_shape.is_selected = false
	market_hero_shape.dimmed = false
	market_hero_shape.is_completed = completed
	market_hero_shape.set_mood("setuju" if completed else "normal")

	market_hero_name.text = String(sel["display_name"]).to_upper()
	if completed:
		market_hero_status.text = "✓ DONE"
		market_hero_status.add_theme_color_override("font_color", Color("#6FCF97"))
		market_hero_status.visible = true
	elif can_trade:
		market_hero_status.text = ""
		market_hero_status.visible = false
	else:
		market_hero_status.text = "🔒 NEEDS: %s" % state.get_item_name(req_id)
		market_hero_status.add_theme_color_override("font_color", Color("#D2C4B4"))
		market_hero_status.visible = true

	# Right side trade card nailed strip always reads "Trade Offer" (avoid duplicate NPC name)
	panel_npc_title.text = "Trade Offer"

	market_ask_box.set_item(state.get_item_texture(req_id), state.get_item_color(req_id), false)
	market_ask_name.text = state.get_item_name(req_id)
	market_offer_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
	market_offer_name.text = state.get_item_name(rew_id)

	btn_safe.disabled = not can_trade
	btn_safe.text = "EASY HAGGLE"

	if state.has_reached_ending:
		btn_risky.disabled = not can_trade
		btn_risky.set_meta("skip_click_sfx", false)
		btn_risky.modulate = Color.WHITE if can_trade else Color(0.85, 0.85, 0.85, 0.8)
		btn_risky.text = "BOLD HAGGLE"
	else:
		btn_risky.disabled = false
		btn_risky.set_meta("skip_click_sfx", true)
		btn_risky.modulate = Color(0.76, 0.72, 0.68, 0.90)
		btn_risky.text = "🔒 BOLD HAGGLE"


func _begin_selected_negotiation(risky: bool) -> void:
	if risky and not state.has_reached_ending:
		_play_locked_sfx()
		if market_hero_status != null:
			market_hero_status.text = "🔒 LOCKED"
			market_hero_status.add_theme_color_override("font_color", Color("#FF9E80"))
			market_hero_status.visible = true
		var base_x := btn_risky.position.x
		var tw := create_tween()
		tw.tween_property(btn_risky, "position:x", base_x - 7.0, 0.04)
		tw.tween_property(btn_risky, "position:x", base_x + 7.0, 0.05)
		tw.tween_property(btn_risky, "position:x", base_x, 0.04)
		return
	var sel := state.get_selected_npc()
	if sel.is_empty() or not state.can_negotiate_with(sel):
		return
	last_npc_played = sel
	last_risky_played = risky
	_start_negotiation(sel, risky)


func _get_npc_active_keys(npc: Dictionary) -> Array[String]:
	var used_map: Dictionary = {}
	for r in npc.get("rounds", []):
		for list_key in ["notes", "npc_notes", "player_notes"]:
			for n in r.get(list_key, []):
				var sk := String(n.get("sound", ""))
				if sk != "":
					used_map[sk] = true
	var out: Array[String] = []
	for k in ["A", "S", "D", "F"]:
		if used_map.has(k):
			out.append(k)
	if out.is_empty():
		out.append("A")
	return out


func _start_negotiation(npc: Dictionary, risky: bool) -> void:
	_switch_screen(Screen.NEGOTIATION)
	result_overlay.visible = false
	judgement_icon.visible = false
	judgement_label.text = "READY!"
	judgement_label.add_theme_color_override("font_color", COL_CREAM)
	_spoken_pattern.clear()
	npc_speech_label.text = "..."
	npc_mood_label.text = "Normal"

	var req_id := String(npc["required_item"])
	var rew_id := String(npc["reward_item"])
	carried_item_box.set_item(state.get_item_texture(req_id), state.get_item_color(req_id), false)
	carried_item_name.text = state.get_item_name(req_id)
	wanted_item_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
	wanted_item_name.text = state.get_item_name(rew_id)

	# Show ONLY the voice buttons actually used in this level (Tutorial starts with [A], unlocks [S] in Round 2)
	if is_tutorial_mode:
		_current_level_keys = ["A"]
	else:
		_current_level_keys = _get_npc_active_keys(npc)
	sound_row.set_active_keys(_current_level_keys)
	if npc_receptors != null:
		npc_receptors.set_active_keys(_current_level_keys)

	npc_shape.setup(
		String(npc["npc_id"]),
		Color.from_string(String(npc.get("accent_color", "#8E8C62")), Color.WHITE),
		""
	)
	npc_shape.sweat_intensity = 0.0
	var is_boss := (String(npc["npc_id"]) == "tribal_leader")
	npc_name_label.text = String(npc["display_name"]).to_upper()
	npc_name_label.add_theme_color_override("font_color", Color("#FFE082") if is_boss else COL_CREAM)
	npc_frame_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_solo_blend = 0.0
	backdrop.reset_stage_camera()
	backdrop.set_boss_atmosphere(is_boss, 0.72)
	haggle_widget.set_duel_icons(
		state.get_item_texture(req_id),
		npc_shape._get_active_texture(),
		Color.from_string(String(npc.get("accent_color", "#8E8C62")), Color.WHITE)
	)
	beat_bar.show_elder_hint = is_tutorial_mode

	_update_hud(0.50, 3)
	manager.start_negotiation(npc, risky, clock)


func _update_hud(haggle_val: float, _hearts_val: int) -> void:
	haggle_widget.set_haggle(haggle_val)

	# Highlight warning pill if inside NO DEAL zone + drive artist expression sprites
	if haggle_val <= 0.18:
		warning_label.add_theme_color_override("font_color", Color("#C93B3B"))
		npc_shape.set_mood("gasetuju")
		npc_mood_label.text = "NO DEAL!"
	elif haggle_val >= 0.82:
		warning_label.add_theme_color_override("font_color", COL_INK)
		npc_shape.set_mood("setuju")
		npc_mood_label.text = "DEAL!"
	else:
		warning_label.add_theme_color_override("font_color", COL_INK)
	npc_shape.queue_redraw()


func _on_beat_tick(_beat_index: int, beat_in_bar: int) -> void:
	if current_screen != Screen.NEGOTIATION:
		return
	juice.pulse_beat()
	haggle_widget.pulse_beat()
	var is_strong := (beat_in_bar == 0 or beat_in_bar == 2 or manager.is_last_stand)
	# Keep background & crowd 100% calm (zero beat-bop / jedak-jeduk)
	backdrop.pulse_beat_bop(0.0, 0.0)
	if is_strong:
		juice.hud_bop(0.005 if manager.is_last_stand else 0.003)
	if manager.phase == NegotiationManager.Phase.COUNT_IN:
		judgement_label.text = "READY... %d!" % (beat_in_bar + 1)
		judgement_label.add_theme_color_override("font_color", COL_CREAM)
	elif manager.phase == NegotiationManager.Phase.TURN_GAP:
		var gap_idx := int(floorf(clock.get_current_beat() - manager.current_turn_start_beat))
		manager.play_turn_gap_cue(clampi(gap_idx, 0, 1))


func _on_neg_state_changed(phase_name: String, round_idx: int, total_rounds: int) -> void:
	var prefix := "LAST" if manager.is_last_stand else "Round"
	round_label.text = "%s %d/%d" % [prefix, round_idx + 1, total_rounds]
	match phase_name:
		"COUNT_IN":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(false)
			judgement_label.text = "READY!"
			judgement_label.add_theme_color_override("font_color", COL_CREAM)
		"NPC_TURN":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(true)
			if not manager.is_last_stand:
				judgement_label.text = ""
				judgement_icon.visible = false
			_spoken_pattern.clear()
			npc_speech_label.text = "..."
			# Stage 4: Between Round 1 and Round 2 in playable tutorial, spotlight BAR NEGO & unlock S
			if is_tutorial_mode and round_idx == 1 and tut_stage == TutStage.PLAY_R1_REST:
				tut_stage = TutStage.EXPLAIN_BAR
				if not state.unlocked_sounds.has("S"):
					state.unlocked_sounds.append("S")
				_current_level_keys = ["A", "S"]
				sound_row.set_active_keys(_current_level_keys)
				if npc_receptors != null:
					npc_receptors.set_active_keys(_current_level_keys)
				manager.set_paused(true)
				tutorial_spotlight.show_coach(
					"STEP 4 / 6",
					"Meet the DEAL BAR (DEAL vs NO DEAL)",
					"Awesome! Every PERFECT pushes the pin toward DEAL (green). Avoid MISSes so you do not stay too long in NO DEAL (red)!",
					Rect2(132, 8, 1018, 102),
					Vector2(410, 150),
					"TRY VOICE [S] ▶",
					false,
					false
				)
		"TURN_GAP":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(false)
			if not is_tutorial_mode and not manager.is_last_stand:
				judgement_label.text = "GET READY!"
				judgement_label.add_theme_color_override("font_color", Color("#FFE082"))
				judgement_icon.visible = false
			if manager.haggle < 0.82 and manager.haggle > 0.18:
				npc_mood_label.text = "Your Turn..."
		"PLAYER_TURN":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(false)
			if not is_tutorial_mode and judgement_label.text == "GET READY!":
				judgement_label.text = ""
			if manager.haggle < 0.82 and manager.haggle > 0.18:
				npc_mood_label.text = "Listening"
		"PRE_NPC_GAP":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(false)


func _on_npc_vocalized(sound_key: String, _note_index: int) -> void:
	juice.vocal_tilt(true, sound_key)
	var s_col := state.get_sound_color(sound_key)
	npc_shape.trigger_vocal(state.get_sound_vowel(sound_key), s_col, sound_key, 0.28, true)
	if npc_receptors != null:
		npc_receptors.trigger_vocal(sound_key)
	_spoken_pattern.append(state.get_sound_vowel(sound_key))
	npc_speech_label.text = " · ".join(_spoken_pattern)


func _on_sound_key(sound_key: String) -> void:
	if current_screen != Screen.NEGOTIATION or settings_overlay.visible or pause_overlay.visible:
		return
	if not _current_level_keys.has(sound_key):
		return
	if not state.unlocked_sounds.has(sound_key):
		return
	# Instant textured glow feedback whenever an unlocked vocal key is pressed
	sound_row.trigger_key_glow(sound_key)
	beat_bar.trigger_key_glow(sound_key, "HIT")
	if not manager.can_accept_player_input():
		manager.held_keys[sound_key] = true
		return
	juice.vocal_tilt(false, sound_key)
	manager.handle_player_input(sound_key)


func _on_sustain_tick(sound_key: String, haggle_val: float) -> void:
	_update_hud(haggle_val, manager.hearts)
	beat_bar.trigger_key_glow(sound_key, "SUSTAIN")
	sound_row.trigger_key_glow(sound_key)


func _show_player_vocal_pop(sound_key: String) -> void:
	if player_vocal_pop == null:
		return
	player_vocal_pop.text = state.get_sound_vowel(sound_key) + "!"
	player_vocal_pop.add_theme_color_override("font_color", state.get_sound_color(sound_key).lightened(0.25))
	player_vocal_pop.position = Vector2(436.0, 198.0)
	player_vocal_pop.scale = Vector2(1.28, 1.28)
	player_vocal_pop.modulate.a = 1.0
	player_vocal_pop.visible = true
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(player_vocal_pop, "position:y", 168.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(player_vocal_pop, "scale", Vector2.ONE, 0.16)
	tw.tween_property(player_vocal_pop, "modulate:a", 0.0, 0.38).set_delay(0.10)


func _pop_judgement() -> void:
	if judgement_icon != null and judgement_icon.visible:
		judgement_icon.scale = Vector2(1.26, 1.26)
		var tw := create_tween()
		tw.tween_property(judgement_icon, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if judgement_label != null and judgement_label.text != "":
		judgement_label.scale = Vector2(1.20, 1.20)
		var tw2 := create_tween()
		tw2.tween_property(judgement_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_judgement_made(j: int, reason: String, sound_key: String, haggle_val: float, hearts_val: int, combo: int) -> void:
	# Protect haggle bar during playable tutorial so new players never fail out mid-coaching
	if is_tutorial_mode and manager.haggle < 0.24:
		manager.haggle = 0.30
		manager.no_deal_danger_time = 0.0
		haggle_val = 0.30
	_update_hud(haggle_val, hearts_val)
	match j:
		InputEvaluator.Judgement.PERFECT:
			beat_bar.trigger_key_glow(sound_key, "PERFECT")
			_show_player_vocal_pop(sound_key)
			var p_tex: Texture2D = _feedback_tex.get("PERFECT", null) as Texture2D
			judgement_icon.texture = p_tex
			judgement_icon.visible = (p_tex != null)
			judgement_label.text = ("COMBO x%d" % combo) if combo >= 2 else ("" if p_tex != null else "PERFECT!")
			judgement_label.add_theme_color_override("font_color", Color("#FFE066"))
			_pop_judgement()
			juice.trigger_perfect_feedback()
			if haggle_val > 0.18 and haggle_val < 0.82:
				npc_shape.set_mood("normal")
				npc_mood_label.text = "Normal"
		InputEvaluator.Judgement.GOOD:
			beat_bar.trigger_key_glow(sound_key, "GOOD")
			_show_player_vocal_pop(sound_key)
			var g_tex: Texture2D = _feedback_tex.get("GOOD", null) as Texture2D
			judgement_icon.texture = g_tex
			judgement_icon.visible = (g_tex != null)
			judgement_label.text = "" if g_tex != null else "GOOD"
			judgement_label.add_theme_color_override("font_color", Color("#7ED6A7"))
			_pop_judgement()
			if haggle_val > 0.18 and haggle_val < 0.82:
				npc_shape.set_mood("normal")
				npc_mood_label.text = "Normal"
		InputEvaluator.Judgement.MISS:
			if reason != "MISSED":
				beat_bar.trigger_key_glow(sound_key, "MISS")
			var m_tex: Texture2D = _feedback_tex.get("MISS", null) as Texture2D
			judgement_icon.texture = m_tex
			judgement_icon.visible = (m_tex != null)
			var sub := ""
			match reason:
				"WRONG_KEY":
					sub = "WRONG KEY"
				"EARLY":
					sub = "TOO EARLY"
				"LATE":
					sub = "TOO LATE"
				"EXTRA":
					sub = "OFF BEAT"
				"MISSED":
					sub = "MISSED"
			judgement_label.text = sub if m_tex != null else ("MISS!\n(%s)" % sub)
			judgement_label.add_theme_color_override("font_color", Color("#FF6B6B"))
			_pop_judgement()
			juice.trigger_miss_feedback()
			if haggle_val > 0.18:
				npc_mood_label.text = "Confused ?"
				npc_shape.set_mood("bingung")


func _on_npc_rejected(reject_line: String, next_bpm: float) -> void:
	npc_shape.trigger_rejection_drama()
	juice.trigger_miss_feedback()
	npc_mood_label.text = "REJECTED!"
	npc_speech_label.text = reject_line
	judgement_icon.visible = false
	judgement_label.text = "REJECTED! FINAL STAND"
	judgement_label.add_theme_color_override("font_color", Color("#FF6B6B"))
	_update_hud(manager.haggle, manager.hearts)


func _on_last_stand_started(total_rounds: int, next_bpm: float) -> void:
	backdrop.last_stand_fx = true
	round_label.text = "LAST 1/%d" % total_rounds
	judgement_icon.visible = false
	judgement_label.text = "FINAL OFFER!"
	judgement_label.add_theme_color_override("font_color", Color("#FFE066"))
	_update_hud(manager.haggle, manager.hearts)


func _on_neg_finished(won: bool, quick_deal: bool) -> void:
	result_overlay.visible = true
	for c in result_primary_btn.pressed.get_connections():
		result_primary_btn.pressed.disconnect(c["callable"])
	for c in result_secondary_btn.pressed.get_connections():
		result_secondary_btn.pressed.disconnect(c["callable"])

	if is_tutorial_mode:
		tutorial_spotlight.hide_coach()
		is_tutorial_mode = false
		tut_stage = TutStage.NONE
		if not _saved_unlocked_sounds.is_empty():
			state.unlocked_sounds = _saved_unlocked_sounds.duplicate()
		npc_mood_label.text = "READY!"
		npc_shape.set_mood("setuju")
		result_reward_wrap.visible = false
		result_title.text = "TUTORIAL COMPLETE!"
		result_title.add_theme_color_override("font_color", COL_ORANGE)
		result_body.text = "You mastered vocal rhythm & the DEAL BAR!\nNow go win over all 4 traders in the Bazaar."
		result_primary_btn.text = "ENTER BAZAAR"
		result_primary_btn.pressed.connect(func(): _switch_screen(Screen.MARKETPLACE))
		result_secondary_btn.visible = true
		result_secondary_btn.text = "Back to Menu"
		result_secondary_btn.pressed.connect(func(): _switch_screen(Screen.TITLE))
		return

	if won:
		npc_mood_label.text = "DEAL!"
		npc_shape.set_mood("setuju")
		npc_shape.trigger_deal_spark()
		var outcome := state.complete_npc(last_npc_played, last_risky_played)
		_last_won_is_ending = bool(outcome["is_ending"])
		var rew_id := String(outcome["reward_item"])
		result_title.text = "QUICK DEAL!" if quick_deal else "TRADE COMPLETE!"
		result_title.add_theme_color_override("font_color", COL_ORANGE)

		result_reward_wrap.visible = true
		result_reward_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
		result_reward_name.text = state.get_item_name(rew_id)

		var new_s := String(outcome["unlocked_sound"])
		if new_s != "":
			result_body.text = "New Voice Unlocked: [%s] \"%s\"" % [new_s, state.get_sound_vowel(new_s)]
		elif bool(outcome.get("was_replay", false)):
			result_body.text = "Replay complete!"
		else:
			result_body.text = "Trade complete!"

		result_primary_btn.text = "WATCH ENDING" if _last_won_is_ending else "Back to Market"
		result_primary_btn.pressed.connect(func():
			if _last_won_is_ending:
				_switch_screen(Screen.ENDING)
			else:
				_switch_screen(Screen.MARKETPLACE)
		)
		result_secondary_btn.visible = false
	else:
		result_reward_wrap.visible = false
		npc_mood_label.text = "NO DEAL"
		npc_shape.set_mood("gasetuju")
		result_title.text = "NEGOTIATION FAILED"
		result_title.add_theme_color_override("font_color", Color("#C93B3B"))
		result_body.text = "Press [R] to retry."

		result_primary_btn.text = "Quick Retry (R)"
		result_primary_btn.pressed.connect(func(): _start_negotiation(last_npc_played, last_risky_played))
		result_secondary_btn.visible = true
		result_secondary_btn.text = "Back to Market"
		result_secondary_btn.pressed.connect(func(): _switch_screen(Screen.MARKETPLACE))


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or event.echo:
		return
	if not event.pressed:
		if current_screen == Screen.NEGOTIATION:
			if event.keycode == KEY_A:
				manager.handle_player_release("A")
			elif event.keycode == KEY_S:
				manager.handle_player_release("S")
			elif event.keycode == KEY_D:
				manager.handle_player_release("D")
			elif event.keycode == KEY_F:
				manager.handle_player_release("F")
		return

	if pause_overlay.visible:
		if event.keycode == KEY_ESCAPE:
			pause_overlay.visible = false
			manager.set_paused(false)
		return

	if settings_overlay.visible:
		if event.keycode == KEY_ESCAPE:
			settings_overlay.visible = false
			if current_screen == Screen.NEGOTIATION:
				manager.set_paused(false)
		return

	if is_tutorial_mode and tutorial_spotlight.visible and not tutorial_spotlight.banner_only:
		if tut_stage == TutStage.FREEZE_HIT_A1:
			if event.keycode == KEY_A:
				tut_stage = TutStage.PLAY_TO_A2
				manager.set_paused(false)
				tutorial_spotlight.hide_coach()
				_on_sound_key("A")
			elif event.keycode == KEY_ESCAPE:
				_exit_tutorial_mode(true)
			return
		elif tut_stage == TutStage.FREEZE_HIT_A2:
			if event.keycode == KEY_A:
				tut_stage = TutStage.PLAY_R1_REST
				manager.set_paused(false)
				tutorial_spotlight.show_coach(
					"STEP 3 / 6",
					"Great! Hit the Next 2 [A] Beats!",
					"Press [A] right as the next 2 notes hit the yellow/green target zone.",
					Rect2(),
					Vector2(410, 118),
					"",
					false,
					true
				)
				_on_sound_key("A")
			elif event.keycode == KEY_ESCAPE:
				_exit_tutorial_mode(true)
			return
		elif tut_stage == TutStage.FREEZE_HIT_S:
			if event.keycode == KEY_S:
				tut_stage = TutStage.PLAY_R2_REST
				manager.set_paused(false)
				tutorial_spotlight.show_coach(
					"STEP 6 / 6",
					"Perfect! Finish the Final Note!",
					"Press [A] to complete the tutorial!",
					Rect2(),
					Vector2(410, 118),
					"",
					false,
					true
				)
				_on_sound_key("S")
			elif event.keycode == KEY_ESCAPE:
				_exit_tutorial_mode(true)
			return
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_on_tutorial_continue()
			return
		elif event.keycode == KEY_ESCAPE:
			_exit_tutorial_mode(true)
			return
		return

	if inventory_overlay != null and inventory_overlay.visible:
		if event.keycode == KEY_ESCAPE:
			inventory_overlay.visible = false
			_play_ui_click()
		return

	if current_screen == Screen.INTRO:
		if event.keycode == KEY_ESCAPE:
			_intro_played = true
			_play_ui_click()
			_switch_screen(Screen.MARKETPLACE)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_play_ui_click()
			_advance_comic_intro()
		return

	if current_screen == Screen.ENDING and _outro_container != null and _outro_container.visible:
		if event.keycode == KEY_ESCAPE:
			_play_ui_click()
			_show_ending_card()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_play_ui_click()
			_advance_outro_comic()
		return

	if howto_overlay.visible:
		howto_overlay.visible = false
		return

	if current_screen == Screen.MARKETPLACE:
		if event.keycode == KEY_ESCAPE:
			_switch_screen(Screen.TITLE)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			state.select_next()
			_refresh_marketplace(1)
		elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
			state.select_prev()
			_refresh_marketplace(-1)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_begin_selected_negotiation(false)
	elif current_screen == Screen.NEGOTIATION:
		if event.keycode == KEY_R:
			_start_negotiation(last_npc_played, last_risky_played)
		elif event.keycode == KEY_ESCAPE:
			pause_overlay.visible = true
			manager.set_paused(true)
		elif event.keycode == KEY_A:
			_on_sound_key("A")
		elif event.keycode == KEY_S:
			_on_sound_key("S")
		elif event.keycode == KEY_D:
			_on_sound_key("D")
		elif event.keycode == KEY_F:
			_on_sound_key("F")
