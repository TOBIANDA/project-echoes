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
var npc_bubble_wrap: Control
var npc_speech_label: Label
var beat_bar: BeatBar
var red_flash: ColorRect
var result_overlay: PanelContainer
var result_title: Label
var result_reward_wrap: Control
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
var _outro_bgm_1_2_wav: AudioStream = null
var _outro_bgm_4_5_wav: AudioStream = null
var _ui_sfx_player: AudioStreamPlayer
var _panel_sfx_player: AudioStreamPlayer
var _ui_click_wav: AudioStream = null
var _locked_sfx_wav: AudioStream = null
var _comic_fade_wavs: Array[AudioStream] = []
var _intro_typing_wav: AudioStream = null
var _intro_panel_sfx: Dictionary = {}
var _outro_panel_sfx: Dictionary = {}
var _outro_panel_5_throw_wav: AudioStream = null
var _outro_panel_5_boom_wav: AudioStream = null
var _outro_sfx_tween: Tween = null

# Intro & Outro Comic Strip + Inventory refs
var _intro_text_overlay: Control = null
var _intro_card_wrap: Control = null
var _intro_title_tag: PanelContainer = null
var _intro_text_title: Label = null
var _intro_text_rule: ColorRect = null
var _intro_text_body: Label = null
var _intro_text_dots: Label = null
var _intro_text_prompt: Label = null
var _intro_typing_active: bool = false
var _intro_panels: Array[TextureRect] = []
var _intro_caption_labels: Array[Label] = []
var _intro_type_tween: Tween = null
var _intro_fade_tween: Tween = null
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
var _outro_anim_tween: Tween = null
var _outro_transitioning: bool = false
var _ending_title_tag: Label = null
var _ending_badge: Label = null
var _ending_desc: Label = null
var _ending_score_lbl: Label = null
var _ending_btn: Button = null
var _current_level_keys: Array[String] = ["A", "S", "D", "F"]
var _inv_list_label: Label = null
var credits_overlay: Control = null
var credits_btn: Button = null
var dev_outro_btn: Button = null
var _credits_card_wrap: Control = null
var _credits_back_btn: Button = null
var _credits_from_ending: bool = false
var _credits_decors: Array[Dictionary] = []
var _credits_anim_t: float = 0.0

# Point System HUD & Result refs (using judgement_font = CoffeeBrunch-vnrMM.ttf)
var score_hud_box: Control = null
var score_hud_label: Label = null
var combo_hud_label: Label = null
var result_score_wrap: Control = null
var result_score_label: Label = null
var result_rank_box: PanelContainer = null
var result_rank_label: Label = null
var result_new_best_pill: PanelContainer = null
var result_col_divider: ColorRect = null
var result_unlock_pill: PanelContainer = null
var result_unlock_label: Label = null
var result_stat_perfect: Label = null
var result_stat_good: Label = null
var result_stat_miss: Label = null
var result_stat_combo: Label = null
var result_drop_label: Label = null
var _displayed_score: float = 0.0
var _target_score: int = 0
var _active_score_pop: Label = null
var _score_pop_tween: Tween = null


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
	_outro_bgm_1_2_wav = _load_looping_bgm("res://assets/audio/bgm/outro_panel_1_2.wav")
	_outro_bgm_4_5_wav = _load_looping_bgm("res://assets/audio/bgm/outro_panel_4_5.wav")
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
	_intro_typing_wav = _load_looping_bgm("res://assets/audio/sfx/intro_typing.wav")
	for ip_k in [1, 3, 4]:
		var ip_p := "res://assets/audio/sfx/intro_panel_%d.wav" % ip_k
		if ResourceLoader.exists(ip_p):
			_intro_panel_sfx[ip_k] = load(ip_p) as AudioStream
	for op_k in [1, 2, 3, 4]:
		var op_p := "res://assets/audio/sfx/outro_panel_%d.wav" % op_k
		if ResourceLoader.exists(op_p):
			_outro_panel_sfx[op_k] = load(op_p) as AudioStream
	if ResourceLoader.exists("res://assets/audio/sfx/outro_panel_5_throw.wav"):
		_outro_panel_5_throw_wav = load("res://assets/audio/sfx/outro_panel_5_throw.wav") as AudioStream
	if ResourceLoader.exists("res://assets/audio/sfx/outro_panel_5_boom.wav"):
		_outro_panel_5_boom_wav = load("res://assets/audio/sfx/outro_panel_5_boom.wav") as AudioStream

	manager.set_audio_tuning(state.audio_tuning)
	clock.beat_tick.connect(_on_beat_tick)
	manager.state_changed.connect(_on_neg_state_changed)
	manager.npc_vocalized.connect(_on_npc_vocalized)
	manager.judgement_made.connect(_on_judgement_made)
	manager.sustain_tick.connect(_on_sustain_tick)
	manager.hold_resolved.connect(_on_hold_resolved)
	manager.score_updated.connect(_on_score_updated)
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
	_build_credits_overlay()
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
	# Original non-AI Artist Main Menu layout: building.png backdrop + Centered Layered Artist LOGO + MENU_CARD.png
	title_screen = Control.new()
	title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_screen)

	# Top-center Frameless Layered Official Artist Logo (optically centered at x=640 over MENU_CARD)
	title_logo = TitleLogo.new()
	title_logo.position = Vector2(256, 30)
	title_logo.size = Vector2(720, 228)
	title_screen.add_child(title_logo)

	# Centered 4-button menu card (UI/MENU_CARD.png)
	var menu_card := PanelContainer.new()
	menu_card.position = Vector2(435, 282)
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

	# Credits button (temporarily stacked right above DEV: OUTRO until DEV: OUTRO is removed)
	credits_btn = Button.new()
	credits_btn.text = "CREDITS"
	credits_btn.position = Vector2(1134, 626)
	credits_btn.size = Vector2(126, 38)
	credits_btn.add_theme_font_size_override("font_size", 15)
	_style_button(credits_btn, COL_TEAL, COL_TEAL_HOVER)
	credits_btn.pressed.connect(func(): _open_credits())
	title_screen.add_child(credits_btn)

	# Developer quick button to preview Outro Comic Strip
	dev_outro_btn = Button.new()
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

	# 4 Artist Comic Strip Panels + Restored Classic Comic-Book Narration Captions (Steps 2..5)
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

	# Upgraded Canva 2-Page Scrapbook Story Prologue Overlay (Wasteland Dusk + Textured Parchment + Stamped Ribbon)
	_intro_text_overlay = Control.new()
	_intro_text_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_text_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_screen.add_child(_intro_text_overlay)

	# Atmospheric Wasteland Backdrop (artist bg_4.jpg softly tinted dusk sepia)
	var waste_bg := TextureRect.new()
	waste_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	waste_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	waste_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	waste_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/drive/ASSET/BG/bg_4.jpg"):
		waste_bg.texture = load("res://assets/drive/ASSET/BG/bg_4.jpg") as Texture2D
	waste_bg.modulate = Color(0.55, 0.46, 0.39, 1.0)
	_intro_text_overlay.add_child(waste_bg)

	var dusk_dim := ColorRect.new()
	dusk_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dusk_dim.color = Color(0.11, 0.08, 0.06, 0.56)
	dusk_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_text_overlay.add_child(dusk_dim)

	# Center parchment assembly (crinkled MENU_CARD.png + attached text_block.png YEAR - 3XXX ribbon)
	var card_wrap := Control.new()
	card_wrap.set_anchors_preset(Control.PRESET_CENTER)
	card_wrap.offset_left = -435
	card_wrap.offset_right = 435
	card_wrap.offset_top = -238
	card_wrap.offset_bottom = 228
	card_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_text_overlay.add_child(card_wrap)
	_intro_card_wrap = card_wrap

	var parch_card := PanelContainer.new()
	parch_card.position = Vector2(0, 44)
	parch_card.size = Vector2(870, 412)
	parch_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc_sb := _make_tex_style("MENU_CARD", 38, 32, 38, 32)
	pc_sb.content_margin_left = 68
	pc_sb.content_margin_right = 68
	pc_sb.content_margin_top = 62
	pc_sb.content_margin_bottom = 36
	parch_card.add_theme_stylebox_override("panel", pc_sb)
	card_wrap.add_child(parch_card)

	# Attached "YEAR - 3XXX" hand-painted top banner ribbon (text_block.png)
	_intro_title_tag = PanelContainer.new()
	_intro_title_tag.position = Vector2(215, 0)
	_intro_title_tag.size = Vector2(440, 82)
	_intro_title_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tt_sb := _make_tex_style("text_block", 30, 14, 30, 14)
	tt_sb.content_margin_left = 24
	tt_sb.content_margin_right = 24
	tt_sb.content_margin_top = 10
	tt_sb.content_margin_bottom = 10
	_intro_title_tag.add_theme_stylebox_override("panel", tt_sb)
	card_wrap.add_child(_intro_title_tag)

	_intro_text_title = Label.new()
	_intro_text_title.text = "YEAR - 3XXX"
	_intro_text_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_text_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_text_title.add_theme_font_size_override("font_size", 36)
	_intro_text_title.add_theme_color_override("font_color", COL_ORANGE)
	_intro_text_title.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_intro_text_title.add_theme_constant_override("outline_size", 3)
	_intro_text_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_title_tag.add_child(_intro_text_title)

	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 18)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parch_card.add_child(tv)

	_intro_text_rule = ColorRect.new()
	_intro_text_rule.custom_minimum_size = Vector2(220, 2)
	_intro_text_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_intro_text_rule.color = Color(0.71, 0.33, 0.18, 0.45)
	_intro_text_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(_intro_text_rule)

	_intro_text_body = Label.new()
	_intro_text_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_text_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_text_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_text_body.custom_minimum_size = Vector2(720, 224)
	_intro_text_body.add_theme_font_size_override("font_size", 24)
	_intro_text_body.add_theme_color_override("font_color", Color("#2B1D15"))
	_intro_text_body.add_theme_constant_override("line_spacing", 10)
	_intro_text_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(_intro_text_body)

	_intro_text_dots = Label.new()
	_intro_text_dots.text = "1 / 2"
	_intro_text_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_text_dots.add_theme_font_size_override("font_size", 15)
	_intro_text_dots.add_theme_color_override("font_color", Color("#7A5942"))
	_intro_text_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(_intro_text_dots)

	_intro_text_prompt = Label.new()
	_intro_text_prompt.text = "Click or press Space to continue »"
	_intro_text_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_text_prompt.position = Vector2(400, 650)
	_intro_text_prompt.size = Vector2(480, 32)
	_intro_text_prompt.add_theme_font_size_override("font_size", 17)
	_intro_text_prompt.add_theme_color_override("font_color", Color("#F7EED8"))
	_intro_text_prompt.add_theme_color_override("font_outline_color", Color("#1C130E"))
	_intro_text_prompt.add_theme_constant_override("outline_size", 4)
	_intro_text_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_text_overlay.add_child(_intro_text_prompt)

	# Click anywhere to advance prologue pages -> comic panels -> Marketplace
	var click_catch := Control.new()
	click_catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	click_catch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	click_catch.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_advance_comic_intro()
	)
	intro_screen.add_child(click_catch)

	# Frameless text-only "Skip »" button in top-right corner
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
		_stop_intro_typing()
		_stop_intro_fade()
		_intro_played = true
		_switch_screen(Screen.MARKETPLACE)
	)
	intro_screen.add_child(skip_btn)


func _stop_intro_fade() -> void:
	if _intro_fade_tween != null and _intro_fade_tween.is_valid():
		_intro_fade_tween.kill()
		_intro_fade_tween = null


func _stop_intro_typing() -> void:
	_intro_typing_active = false
	if _intro_type_tween != null and _intro_type_tween.is_valid():
		_intro_type_tween.kill()
		_intro_type_tween = null
	if _panel_sfx_player != null and _panel_sfx_player.stream == _intro_typing_wav:
		_panel_sfx_player.stop()


func _start_comic_intro() -> void:
	_intro_step = 0
	_intro_timer = 0.0
	_stop_intro_typing()
	_stop_intro_fade()
	for i in range(_intro_panels.size()):
		var p := _intro_panels[i]
		p.visible = false
		p.modulate.a = 0.0
		p.position = Vector2(0, 14)
		if i < _intro_caption_labels.size():
			_intro_caption_labels[i].visible_characters = 0
	if _intro_text_overlay != null:
		_intro_text_overlay.visible = true
		_intro_text_overlay.modulate.a = 0.0
	if _intro_card_wrap != null:
		_intro_card_wrap.modulate.a = 0.0
	_switch_screen(Screen.INTRO)
	_show_intro_text_page(0)


func _apply_intro_text_page_content(page_idx: int) -> void:
	if _intro_title_tag != null:
		_intro_title_tag.visible = true
	_intro_text_rule.visible = true
	_intro_text_dots.text = "●   ○   (1 / 2)" if page_idx == 0 else "○   ●   (2 / 2)"

	if page_idx == 0:
		_intro_text_title.text = "YEAR - 3XXX"
		_intro_text_body.text = "A nuclear war tore the world apart.\n\nThe fallout mutated the survivors by stripping away their language,\ntheir words, and their civilization.\n\nReduced to raw sounds and primitive barter,\nhumanity was forced back to basics."
	else:
		_intro_text_title.text = "THE LONE WANDERER"
		_intro_text_body.text = "One lone wanderer refuses to stay silent.\n\nArmed with little more than scrap and a growing voice,\nhe sets out to claim the mythical last recording of human speech."

	var total_chars := _intro_text_body.text.length()
	_intro_text_body.visible_characters = 0
	_intro_text_prompt.modulate.a = 0.0
	_intro_typing_active = true
	if _intro_typing_wav != null:
		_play_panel_sfx(_intro_typing_wav)
	var type_dur := clampf(float(total_chars) / 48.0, 2.2, 4.4)
	_intro_type_tween = create_tween()
	_intro_type_tween.tween_interval(0.18)
	_intro_type_tween.tween_property(_intro_text_body, "visible_characters", total_chars, type_dur)
	_intro_type_tween.tween_callback(func():
		_intro_typing_active = false
		_intro_timer = 0.0
		if _panel_sfx_player != null and _panel_sfx_player.stream == _intro_typing_wav:
			_panel_sfx_player.stop()
		if _intro_text_prompt != null:
			var ptw := create_tween()
			ptw.tween_property(_intro_text_prompt, "modulate:a", 1.0, 0.35)
	)


func _show_intro_text_page(page_idx: int) -> void:
	_stop_intro_typing()
	_stop_intro_fade()
	_intro_timer = 0.0
	if _intro_text_overlay == null:
		return
	_intro_text_overlay.visible = true

	if page_idx == 0:
		# Panel 1: smooth fade-in of prologue backdrop + parchment card + subtle upward glide
		_apply_intro_text_page_content(0)
		_intro_text_overlay.modulate.a = 0.0
		if _intro_card_wrap != null:
			_intro_card_wrap.modulate.a = 0.0
			_intro_card_wrap.offset_top = -220
			_intro_card_wrap.offset_bottom = 246
		_play_comic_fade(0)
		_intro_fade_tween = create_tween().set_parallel(true)
		_intro_fade_tween.tween_property(_intro_text_overlay, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _intro_card_wrap != null:
			_intro_fade_tween.tween_property(_intro_card_wrap, "modulate:a", 1.0, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_intro_fade_tween.tween_property(_intro_card_wrap, "offset_top", -238.0, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_intro_fade_tween.tween_property(_intro_card_wrap, "offset_bottom", 228.0, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		# Panel 2: smooth fade-out of Panel 1 card -> swap content -> fade-in of Panel 2 card
		_intro_text_overlay.modulate.a = 1.0
		_intro_typing_active = true
		if _intro_card_wrap != null:
			_intro_fade_tween = create_tween()
			_intro_fade_tween.set_parallel(true)
			_intro_fade_tween.tween_property(_intro_card_wrap, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			if _intro_text_prompt != null:
				_intro_fade_tween.tween_property(_intro_text_prompt, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_intro_fade_tween.chain().tween_callback(func():
				if _intro_card_wrap != null:
					_intro_card_wrap.offset_top = -222
					_intro_card_wrap.offset_bottom = 244
				_apply_intro_text_page_content(1)
				_play_comic_fade(1)
			)
			_intro_fade_tween.chain().set_parallel(true)
			_intro_fade_tween.tween_property(_intro_card_wrap, "modulate:a", 1.0, 0.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_intro_fade_tween.tween_property(_intro_card_wrap, "offset_top", -238.0, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_intro_fade_tween.tween_property(_intro_card_wrap, "offset_bottom", 228.0, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_apply_intro_text_page_content(1)


func _reveal_comic_panel(idx: int) -> void:
	if idx < 0 or idx >= _intro_panels.size():
		return
	_stop_intro_typing()
	_stop_intro_fade()
	for prev_i in range(idx):
		if prev_i < _intro_caption_labels.size():
			_intro_caption_labels[prev_i].visible_characters = -1
	if _intro_text_overlay != null and _intro_text_overlay.visible:
		var fade_ov := create_tween()
		fade_ov.tween_property(_intro_text_overlay, "modulate:a", 0.0, 0.35)
		fade_ov.tween_callback(func():
			if _intro_text_overlay != null:
				_intro_text_overlay.visible = false
		)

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

	# Smooth typewriter reveal for this panel's restored comic narration caption
	if idx < _intro_caption_labels.size():
		var lbl := _intro_caption_labels[idx]
		var total_chars := lbl.text.length()
		lbl.visible_characters = 0
		var dur := clampf(float(total_chars) / 42.0, 0.42, 1.05)
		_intro_type_tween = create_tween()
		_intro_type_tween.tween_interval(0.16)
		_intro_type_tween.tween_property(lbl, "visible_characters", total_chars, dur)


func _advance_comic_intro() -> void:
	# If Canva prologue text is still typing or fading in, first click completes fade & text cleanly instead of skipping it!
	if _intro_step <= 1 and _intro_typing_active:
		_stop_intro_typing()
		_stop_intro_fade()
		if _intro_text_overlay != null:
			_intro_text_overlay.modulate.a = 1.0
		if _intro_card_wrap != null:
			_intro_card_wrap.modulate.a = 1.0
			_intro_card_wrap.offset_top = -238.0
			_intro_card_wrap.offset_bottom = 228.0
		if _intro_step == 1 and _intro_text_title != null and _intro_text_title.text != "THE LONE WANDERER":
			_apply_intro_text_page_content(1)
			_stop_intro_typing()
		if _intro_text_body != null:
			_intro_text_body.visible_characters = -1
		if _intro_text_prompt != null:
			_intro_text_prompt.modulate.a = 1.0
		_intro_timer = 0.0
		return

	_intro_timer = 0.0
	if _intro_step == 0:
		_intro_step = 1
		_show_intro_text_page(1)
	elif _intro_step >= 1 and _intro_step < 5:
		_intro_step += 1
		_reveal_comic_panel(_intro_step - 2)
	else:
		_stop_intro_typing()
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

	# Top-right Point System HUD (cleanly between Warning Pill and MENU, using CoffeeBrunch-vnrMM.ttf)
	score_hud_box = Control.new()
	score_hud_box.position = Vector2(876, 6)
	score_hud_box.size = Vector2(266, 36)
	score_hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	neg_hud.add_child(score_hud_box)

	score_hud_label = Label.new()
	score_hud_label.position = Vector2(0, 0)
	score_hud_label.size = Vector2(266, 32)
	score_hud_label.pivot_offset = Vector2(266, 16)
	score_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if judgement_font != null:
		score_hud_label.add_theme_font_override("font", judgement_font)
	score_hud_label.add_theme_font_size_override("font_size", 22)
	score_hud_label.add_theme_color_override("font_color", Color("#FFF6E5"))
	score_hud_label.add_theme_color_override("font_outline_color", Color("#241914"))
	score_hud_label.add_theme_constant_override("outline_size", 5)
	score_hud_label.text = "SCORE  000,000"
	score_hud_box.add_child(score_hud_label)

	combo_hud_label = Label.new()
	combo_hud_label.position = Vector2(492, 318)
	combo_hud_label.size = Vector2(260, 34)
	combo_hud_label.pivot_offset = Vector2(130, 17)
	combo_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if judgement_font != null:
		combo_hud_label.add_theme_font_override("font", judgement_font)
	combo_hud_label.add_theme_font_size_override("font_size", 21)
	combo_hud_label.add_theme_color_override("font_color", Color("#FFD166"))
	combo_hud_label.add_theme_color_override("font_outline_color", Color("#241914"))
	combo_hud_label.add_theme_constant_override("outline_size", 5)
	combo_hud_label.visible = false
	neg_hud.add_child(combo_hud_label)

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

	# Speech bubble using Artist UI/balon.png — ONLY for primitive NPC vowel cues (never spoken language)
	npc_bubble_wrap = Control.new()
	npc_bubble_wrap.position = Vector2(552, 166)
	npc_bubble_wrap.size = Vector2(214, 134)
	neg_stage.add_child(npc_bubble_wrap)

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
	npc_bubble_wrap.add_child(speech_bubble)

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

	# Result Popup Overlay (UI/MENU_CARD.png) — Clean 2-Column Scrapbook Layout
	result_overlay = PanelContainer.new()
	result_overlay.position = Vector2(280, 118)
	result_overlay.size = Vector2(720, 484)
	result_overlay.visible = false
	var res_sb := _make_tex_style("MENU_CARD", 36, 30, 36, 30)
	res_sb.content_margin_left = 44
	res_sb.content_margin_right = 44
	res_sb.content_margin_top = 34
	res_sb.content_margin_bottom = 30
	result_overlay.add_theme_stylebox_override("panel", res_sb)
	neg_screen.add_child(result_overlay)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 14)
	result_overlay.add_child(rv)

	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 34)
	rv.add_child(result_title)

	var hdr_rule := ColorRect.new()
	hdr_rule.custom_minimum_size = Vector2(560, 2)
	hdr_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hdr_rule.color = Color(0.36, 0.25, 0.18, 0.26)
	rv.add_child(hdr_rule)

	# Balanced 2-Column Middle Body (Left: Reward Card, Right: Score + Rank + 2x2 Stats)
	var mid_row := HBoxContainer.new()
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_row.add_theme_constant_override("separation", 22)
	rv.add_child(mid_row)

	# LEFT COLUMN: Reward Item Sub-Card (shown on Win, hidden on Fail/Tutorial)
	var rew_card := PanelContainer.new()
	rew_card.custom_minimum_size = Vector2(226, 224)
	var rw_sb := StyleBoxFlat.new()
	rw_sb.bg_color = Color(0.95, 0.91, 0.82, 0.62)
	rw_sb.border_color = Color(0.45, 0.33, 0.24, 0.30)
	rw_sb.set_border_width_all(2)
	rw_sb.set_corner_radius_all(12)
	rw_sb.content_margin_left = 14
	rw_sb.content_margin_right = 14
	rw_sb.content_margin_top = 12
	rw_sb.content_margin_bottom = 12
	rew_card.add_theme_stylebox_override("panel", rw_sb)
	mid_row.add_child(rew_card)
	result_reward_wrap = rew_card

	var rew_v := VBoxContainer.new()
	rew_v.alignment = BoxContainer.ALIGNMENT_CENTER
	rew_v.add_theme_constant_override("separation", 5)
	rew_card.add_child(rew_v)

	var rew_hdr := Label.new()
	rew_hdr.text = "ITEM ACQUIRED"
	rew_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rew_hdr.add_theme_font_size_override("font_size", 12)
	rew_hdr.add_theme_color_override("font_color", COL_TEAL)
	rew_v.add_child(rew_hdr)

	result_reward_box = ItemSlotWidget.new()
	result_reward_box.set_transparent_bg(true)
	result_reward_box.custom_minimum_size = Vector2(106, 106)
	result_reward_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rew_v.add_child(result_reward_box)

	result_reward_name = Label.new()
	result_reward_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_reward_name.add_theme_font_size_override("font_size", 21)
	result_reward_name.add_theme_color_override("font_color", COL_UMBER)
	rew_v.add_child(result_reward_name)

	result_unlock_pill = PanelContainer.new()
	result_unlock_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_unlock_pill.visible = false
	var ul_sb := StyleBoxFlat.new()
	ul_sb.bg_color = Color(0.16, 0.42, 0.44, 0.14)
	ul_sb.border_color = Color(0.16, 0.42, 0.44, 0.48)
	ul_sb.set_border_width_all(1)
	ul_sb.set_corner_radius_all(8)
	ul_sb.content_margin_left = 10
	ul_sb.content_margin_right = 10
	ul_sb.content_margin_top = 3
	ul_sb.content_margin_bottom = 3
	result_unlock_pill.add_theme_stylebox_override("panel", ul_sb)
	rew_v.add_child(result_unlock_pill)

	result_unlock_label = Label.new()
	result_unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_unlock_label.add_theme_font_size_override("font_size", 13)
	result_unlock_label.add_theme_color_override("font_color", COL_TEAL)
	result_unlock_pill.add_child(result_unlock_label)

	# Vertical Divider between Reward Card and Score Card
	result_col_divider = ColorRect.new()
	result_col_divider.custom_minimum_size = Vector2(2, 206)
	result_col_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result_col_divider.color = Color(0.36, 0.25, 0.18, 0.22)
	mid_row.add_child(result_col_divider)

	# RIGHT COLUMN: Structured Point System Scorecard (using CoffeeBrunch-vnrMM.ttf)
	var sc_col := VBoxContainer.new()
	sc_col.custom_minimum_size = Vector2(342, 224)
	sc_col.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_col.add_theme_constant_override("separation", 10)
	mid_row.add_child(sc_col)
	result_score_wrap = sc_col

	# Top Score + Rank Seal Row
	var sc_top := HBoxContainer.new()
	sc_top.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_top.add_theme_constant_override("separation", 16)
	sc_col.add_child(sc_top)

	var sc_left := VBoxContainer.new()
	sc_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_left.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_left.add_theme_constant_override("separation", 2)
	sc_top.add_child(sc_left)

	var sc_eyebrow_row := HBoxContainer.new()
	sc_eyebrow_row.add_theme_constant_override("separation", 8)
	sc_left.add_child(sc_eyebrow_row)

	var sc_eyebrow := Label.new()
	sc_eyebrow.text = "SCORE"
	if judgement_font != null:
		sc_eyebrow.add_theme_font_override("font", judgement_font)
	sc_eyebrow.add_theme_font_size_override("font_size", 14)
	sc_eyebrow.add_theme_color_override("font_color", Color("#6B5342"))
	sc_eyebrow_row.add_child(sc_eyebrow)

	result_new_best_pill = PanelContainer.new()
	result_new_best_pill.visible = false
	var nb_sb := StyleBoxFlat.new()
	nb_sb.bg_color = Color("#E6B830")
	nb_sb.border_color = Color("#5A3E1B")
	nb_sb.set_border_width_all(1)
	nb_sb.set_corner_radius_all(6)
	nb_sb.content_margin_left = 7
	nb_sb.content_margin_right = 7
	nb_sb.content_margin_top = 1
	nb_sb.content_margin_bottom = 1
	result_new_best_pill.add_theme_stylebox_override("panel", nb_sb)
	sc_eyebrow_row.add_child(result_new_best_pill)

	var nb_lbl := Label.new()
	nb_lbl.text = "NEW BEST!"
	if judgement_font != null:
		nb_lbl.add_theme_font_override("font", judgement_font)
	nb_lbl.add_theme_font_size_override("font_size", 11)
	nb_lbl.add_theme_color_override("font_color", Color("#2A1B10"))
	result_new_best_pill.add_child(nb_lbl)

	result_score_label = Label.new()
	result_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if judgement_font != null:
		result_score_label.add_theme_font_override("font", judgement_font)
	result_score_label.add_theme_font_size_override("font_size", 38)
	result_score_label.add_theme_color_override("font_color", COL_UMBER)
	sc_left.add_child(result_score_label)

	# Rank Medallion Stamp (clean rounded square badge)
	result_rank_box = PanelContainer.new()
	result_rank_box.custom_minimum_size = Vector2(82, 82)
	result_rank_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rb_sb := StyleBoxFlat.new()
	rb_sb.bg_color = Color(0.98, 0.95, 0.87, 0.90)
	rb_sb.border_color = Color("#E6B830")
	rb_sb.set_border_width_all(3)
	rb_sb.set_corner_radius_all(14)
	rb_sb.content_margin_left = 4
	rb_sb.content_margin_right = 4
	rb_sb.content_margin_top = 4
	rb_sb.content_margin_bottom = 4
	result_rank_box.add_theme_stylebox_override("panel", rb_sb)
	sc_top.add_child(result_rank_box)

	var rk_v := VBoxContainer.new()
	rk_v.alignment = BoxContainer.ALIGNMENT_CENTER
	rk_v.add_theme_constant_override("separation", 2)
	result_rank_box.add_child(rk_v)

	var rk_eyebrow := Label.new()
	rk_eyebrow.text = "RANK"
	rk_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if judgement_font != null:
		rk_eyebrow.add_theme_font_override("font", judgement_font)
	rk_eyebrow.add_theme_font_size_override("font_size", 11)
	rk_eyebrow.add_theme_color_override("font_color", Color("#6B5342"))
	rk_v.add_child(rk_eyebrow)

	result_rank_label = Label.new()
	result_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if judgement_font != null:
		result_rank_label.add_theme_font_override("font", judgement_font)
	result_rank_label.add_theme_font_size_override("font_size", 42)
	result_rank_label.add_theme_color_override("font_color", Color("#E6B830"))
	result_rank_label.add_theme_color_override("font_outline_color", Color("#241914"))
	result_rank_label.add_theme_constant_override("outline_size", 5)
	rk_v.add_child(result_rank_label)

	var sc_div := ColorRect.new()
	sc_div.custom_minimum_size = Vector2(330, 1)
	sc_div.color = Color(0.36, 0.25, 0.18, 0.22)
	sc_col.add_child(sc_div)

	# Clean 2x2 Stat Grid (aligned mini cards)
	var stat_grid := GridContainer.new()
	stat_grid.columns = 2
	stat_grid.add_theme_constant_override("h_separation", 10)
	stat_grid.add_theme_constant_override("v_separation", 8)
	sc_col.add_child(stat_grid)

	var stat_defs := [
		["PERFECT", Color("#B67D0E")],
		["GOOD", Color("#3B8752")],
		["MISS", Color("#BF3F3F")],
		["MAX COMBO", Color("#D35D28")],
	]
	var stat_val_refs: Array[Label] = []
	for sd in stat_defs:
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(162, 34)
		var c_sb := StyleBoxFlat.new()
		c_sb.bg_color = Color(0.94, 0.89, 0.80, 0.65)
		c_sb.border_color = Color(0.45, 0.33, 0.24, 0.22)
		c_sb.set_border_width_all(1)
		c_sb.set_corner_radius_all(7)
		c_sb.content_margin_left = 10
		c_sb.content_margin_right = 10
		c_sb.content_margin_top = 4
		c_sb.content_margin_bottom = 4
		cell.add_theme_stylebox_override("panel", c_sb)
		stat_grid.add_child(cell)

		var row := HBoxContainer.new()
		cell.add_child(row)

		var k_lbl := Label.new()
		k_lbl.text = String(sd[0])
		k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if judgement_font != null:
			k_lbl.add_theme_font_override("font", judgement_font)
		k_lbl.add_theme_font_size_override("font_size", 13)
		k_lbl.add_theme_color_override("font_color", Color("#5B4535"))
		row.add_child(k_lbl)

		var v_lbl := Label.new()
		v_lbl.text = "0"
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if judgement_font != null:
			v_lbl.add_theme_font_override("font", judgement_font)
		v_lbl.add_theme_font_size_override("font_size", 17)
		v_lbl.add_theme_color_override("font_color", sd[1] as Color)
		row.add_child(v_lbl)
		stat_val_refs.append(v_lbl)

	result_stat_perfect = stat_val_refs[0]
	result_stat_good = stat_val_refs[1]
	result_stat_miss = stat_val_refs[2]
	result_stat_combo = stat_val_refs[3]

	result_drop_label = Label.new()
	result_drop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if judgement_font != null:
		result_drop_label.add_theme_font_override("font", judgement_font)
	result_drop_label.add_theme_font_size_override("font_size", 13)
	result_drop_label.add_theme_color_override("font_color", Color("#A84242"))
	result_drop_label.visible = false
	sc_col.add_child(result_drop_label)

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
	result_primary_btn.custom_minimum_size = Vector2(215, 48)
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


func _play_panel_sfx(wav: AudioStream, vol_db: float = 0.0) -> void:
	if _panel_sfx_player != null and wav != null:
		_panel_sfx_player.volume_db = vol_db
		_panel_sfx_player.stream = wav
		_panel_sfx_player.play()


func _build_ending_screen() -> void:
	ending_screen = Control.new()
	ending_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ending_screen)

	# 1. Artist Outro Comic Strip (3 pages: 1.1+1.2 -> 2 -> 3.1 + 3.1.2 [slide in/out right] -> 3.2) shown first on ending!
	_outro_container = Control.new()
	_outro_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_outro_container.clip_contents = true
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
		{ "path": "res://assets/drive/ASSET/komikOutro/1/1.1.png", "page": 0, "sfx": 1, "dur": 4.2, "fade_in": 2.8 },
		{ "path": "res://assets/drive/ASSET/komikOutro/1/1.2.png", "page": 0, "sfx": 2, "dur": 3.8, "fade_in": 2.4 },
		{ "path": "res://assets/drive/ASSET/komikOutro/2/2.png", "page": 1, "sfx": 3, "dur": 2.6 },
		{ "path": "res://assets/drive/ASSET/komikOutro/3/3.1.png", "page": 2, "sfx": 4, "dur": 5.2 },
		{ "path": "res://assets/drive/ASSET/komikOutro/3/3.1.2.png", "page": 2, "sfx": 0, "dur": 3.0, "slide_in_right": true, "slide_out_right": true },
		{ "path": "res://assets/drive/ASSET/komikOutro/3/3.2.png", "page": 2, "sfx": 0, "dur": 4.8, "slide_in_right": true, "is_panel_5": true },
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
		_outro_steps.append({
			"node": tr,
			"page": int(d["page"]),
			"sfx": int(d["sfx"]),
			"dur": float(d["dur"]),
			"fade_in": float(d.get("fade_in", 0.42)),
			"slide_in_right": bool(d.get("slide_in_right", false)),
			"slide_out_right": bool(d.get("slide_out_right", false)),
			"is_panel_5": bool(d.get("is_panel_5", false)),
		})
	# Outro plays purely automatically on its cinematic timeline (click-next and Skip intentionally disabled)

	# 2. Final Ending Card (with attached "THE END" top title placeholder; dynamic Easy vs Bold Master text)
	var end_wrap := Control.new()
	end_wrap.set_anchors_preset(Control.PRESET_CENTER)
	end_wrap.offset_left = -360
	end_wrap.offset_right = 360
	end_wrap.offset_top = -225
	end_wrap.offset_bottom = 225
	end_wrap.visible = false
	ending_screen.add_child(end_wrap)
	_outro_card = end_wrap

	var card := PanelContainer.new()
	card.position = Vector2(0, 48)
	card.size = Vector2(720, 392)
	var ec_sb := _make_tex_style("MENU_CARD", 38, 32, 38, 32)
	ec_sb.content_margin_left = 48
	ec_sb.content_margin_right = 48
	ec_sb.content_margin_top = 56
	ec_sb.content_margin_bottom = 32
	card.add_theme_stylebox_override("panel", ec_sb)
	end_wrap.add_child(card)

	# Attached "THE END" top title placeholder overlapping the top edge of the card
	var title_tag := PanelContainer.new()
	title_tag.position = Vector2(165, 0)
	title_tag.size = Vector2(390, 84)
	var tt_sb := _make_tex_style("text_block", 30, 14, 30, 14)
	tt_sb.content_margin_left = 24
	tt_sb.content_margin_right = 24
	tt_sb.content_margin_top = 10
	tt_sb.content_margin_bottom = 10
	title_tag.add_theme_stylebox_override("panel", tt_sb)
	end_wrap.add_child(title_tag)

	_ending_title_tag = Label.new()
	_ending_title_tag.text = "THE END"
	_ending_title_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_title_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if judgement_font != null:
		_ending_title_tag.add_theme_font_override("font", judgement_font)
	_ending_title_tag.add_theme_font_size_override("font_size", 46)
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
	_ending_desc.text = "All you did was for nothing xixixi"
	_ending_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_desc.custom_minimum_size = Vector2(580, 0)
	_ending_desc.add_theme_font_size_override("font_size", 22)
	_ending_desc.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(_ending_desc)

	_ending_score_lbl = Label.new()
	_ending_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if judgement_font != null:
		_ending_score_lbl.add_theme_font_override("font", judgement_font)
	_ending_score_lbl.add_theme_font_size_override("font_size", 24)
	_ending_score_lbl.add_theme_color_override("font_color", COL_TEAL)
	_ending_score_lbl.visible = false
	vbox.add_child(_ending_score_lbl)

	_ending_btn = Button.new()
	_ending_btn.text = "TRY BOLD HAGGLE"
	_ending_btn.custom_minimum_size = Vector2(280, 56)
	_ending_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ending_btn.add_theme_font_size_override("font_size", 21)
	_style_button(_ending_btn, COL_ORANGE, COL_ORANGE_HOVER)
	vbox.add_child(_ending_btn)


func _build_credits_overlay() -> void:
	credits_overlay = Control.new()
	credits_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	credits_overlay.visible = false
	add_child(credits_overlay)

	# Dimmed backdrop (click outside to close cleanly)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.14, 0.16, 0.76)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_play_ui_click()
			_close_credits()
	)
	credits_overlay.add_child(dim)

	# Layered artist Credits composition matching credits-example.png (864x533)
	_credits_card_wrap = Control.new()
	_credits_card_wrap.set_anchors_preset(Control.PRESET_CENTER)
	_credits_card_wrap.offset_left = -432
	_credits_card_wrap.offset_right = 432
	_credits_card_wrap.offset_top = -286
	_credits_card_wrap.offset_bottom = 294
	_credits_card_wrap.pivot_offset = Vector2(432, 266)
	_credits_card_wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	credits_overlay.add_child(_credits_card_wrap)

	var base_tr := TextureRect.new()
	base_tr.position = Vector2(0, 27)
	base_tr.size = Vector2(810, 470)
	base_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_tr.stretch_mode = TextureRect.STRETCH_SCALE
	base_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_p := "res://assets/drive/ASSET/UI/credits/credits-base.png"
	if ResourceLoader.exists(base_p):
		base_tr.texture = load(base_p) as Texture2D
	_credits_card_wrap.add_child(base_tr)

	# 4 Floating emerald crystal shards registered pixel-exact to credits-example.png
	var decor_specs := [
		{ "path": "res://assets/drive/ASSET/UI/credits/credits-decor1.png", "pos": Vector2(28, 13), "size": Vector2(99, 90), "phase": 0.0, "amp": 4.0, "rot": 0.045 },
		{ "path": "res://assets/drive/ASSET/UI/credits/credits-decor2.png", "pos": Vector2(740, 29), "size": Vector2(124, 75), "phase": 1.6, "amp": 4.5, "rot": -0.040 },
		{ "path": "res://assets/drive/ASSET/UI/credits/credits-decor3.png", "pos": Vector2(22, 121), "size": Vector2(32, 19), "phase": 3.1, "amp": 3.5, "rot": 0.075 },
		{ "path": "res://assets/drive/ASSET/UI/credits/credits-decor4.png", "pos": Vector2(733, 446), "size": Vector2(131, 61), "phase": 4.4, "amp": 4.2, "rot": -0.050 },
	]
	_credits_decors.clear()
	for ds in decor_specs:
		var tr := TextureRect.new()
		tr.position = ds["pos"]
		tr.size = ds["size"]
		tr.pivot_offset = (ds["size"] as Vector2) * 0.5
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(String(ds["path"])):
			tr.texture = load(String(ds["path"])) as Texture2D
		_credits_card_wrap.add_child(tr)
		_credits_decors.append({
			"node": tr,
			"base_pos": ds["pos"],
			"phase": float(ds["phase"]),
			"amp": float(ds["amp"]),
			"rot": float(ds["rot"]),
		})

	_credits_back_btn = Button.new()
	_credits_back_btn.text = "BACK"
	_credits_back_btn.position = Vector2(315, 522)
	_credits_back_btn.size = Vector2(180, 48)
	_credits_back_btn.add_theme_font_size_override("font_size", 19)
	_style_button(_credits_back_btn, COL_ORANGE, COL_ORANGE_HOVER)
	_credits_back_btn.pressed.connect(func():
		_play_ui_click()
		_close_credits()
	)
	_credits_card_wrap.add_child(_credits_back_btn)


func _open_credits(from_ending: bool = false) -> void:
	if credits_overlay == null:
		return
	_credits_from_ending = from_ending
	if _credits_back_btn != null:
		_credits_back_btn.text = "CONTINUE" if from_ending else "BACK"
	credits_overlay.visible = true
	_credits_anim_t = 0.0
	if _credits_card_wrap != null:
		_credits_card_wrap.scale = Vector2(0.92, 0.92)
		_credits_card_wrap.modulate.a = 0.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_credits_card_wrap, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_credits_card_wrap, "modulate:a", 1.0, 0.22)


func _close_credits() -> void:
	if credits_overlay != null:
		credits_overlay.visible = false
	var was_ending := _credits_from_ending
	_credits_from_ending = false
	if was_ending and current_screen == Screen.ENDING and _outro_card != null:
		_outro_card.visible = true
		_outro_card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_outro_card, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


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
	if credits_overlay != null and credits_overlay.visible:
		_credits_anim_t += delta
		for d in _credits_decors:
			var nd: TextureRect = d["node"]
			var bp: Vector2 = d["base_pos"]
			var ph: float = float(d["phase"])
			var amp: float = float(d["amp"])
			var r_amp: float = float(d["rot"])
			nd.position = bp + Vector2(sin(_credits_anim_t * 1.4 + ph) * (amp * 0.45), cos(_credits_anim_t * 2.1 + ph) * amp)
			nd.rotation = sin(_credits_anim_t * 1.7 + ph) * r_amp

	if current_screen == Screen.INTRO and intro_screen != null and intro_screen.visible:
		# Text-only prologue pages (_intro_step <= 1) wait for user click/Space (no auto-next!)
		if _intro_step >= 2 and _intro_step < 5:
			_intro_timer += delta
			if _intro_timer >= 2.3:
				_intro_timer = 0.0
				_intro_step += 1
				_reveal_comic_panel(_intro_step - 2)

	if current_screen == Screen.ENDING and _outro_container != null and _outro_container.visible and not _outro_transitioning:
		_outro_timer += delta
		var wait_dur := 3.0
		if _outro_step >= 0 and _outro_step < _outro_steps.size():
			wait_dur = float(_outro_steps[_outro_step].get("dur", 3.0))
		if _outro_timer >= wait_dur:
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
		if score_hud_box != null:
			score_hud_box.visible = not is_tutorial_mode
			score_hud_box.modulate.a = lerpf(1.0, 0.35, s)
		if combo_hud_label != null and s > 0.15:
			combo_hud_label.modulate.a = ui_alpha
		elif combo_hud_label != null:
			combo_hud_label.modulate.a = 1.0
		if absf(_displayed_score - float(_target_score)) > 0.5:
			_displayed_score = lerpf(_displayed_score, float(_target_score), clampf(delta * 14.0, 0.0, 1.0))
			if absf(_displayed_score - float(_target_score)) < 2.0:
				_displayed_score = float(_target_score)
			if score_hud_label != null:
				score_hud_label.text = "SCORE  %s" % _format_score(int(round(_displayed_score)), true)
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

	# Screen-specific looping BGM vs Negotiation BPM-locked BGM vs Outro Panel BGMs
	if target == Screen.NEGOTIATION:
		if _market_bgm_player != null and _market_bgm_player.playing:
			_market_bgm_player.stop()
	elif target != Screen.ENDING:
		var desired_bgm: AudioStream = _market_bgm_wav
		if target == Screen.TITLE and _title_bgm_wav != null:
			desired_bgm = _title_bgm_wav
		elif target == Screen.INTRO and _intro_bgm_wav != null:
			desired_bgm = _intro_bgm_wav
		if _market_bgm_player != null and desired_bgm != null:
			if _market_bgm_player.stream != desired_bgm or not _market_bgm_player.playing:
				_market_bgm_player.stream = desired_bgm
				_market_bgm_player.play()

	if target != Screen.INTRO:
		_stop_intro_typing()
	if target != Screen.ENDING:
		_outro_transitioning = false
		_credits_from_ending = false
		if credits_overlay != null:
			credits_overlay.visible = false
		if _outro_sfx_tween != null and _outro_sfx_tween.is_valid():
			_outro_sfx_tween.kill()
			_outro_sfx_tween = null
		if _outro_anim_tween != null and _outro_anim_tween.is_valid():
			_outro_anim_tween.kill()
			_outro_anim_tween = null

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
	_outro_transitioning = false
	if _outro_anim_tween != null and _outro_anim_tween.is_valid():
		_outro_anim_tween.kill()
		_outro_anim_tween = null
	if _outro_container != null:
		_outro_container.visible = true
	if _outro_card != null:
		_outro_card.visible = false
	for s in _outro_steps:
		var tr: TextureRect = s["node"]
		tr.visible = false
		tr.modulate.a = 0.0
		tr.position = Vector2.ZERO
	_reveal_outro_step(0)


func _reveal_outro_step(idx: int) -> void:
	if idx < 0 or idx >= _outro_steps.size():
		_show_ending_card()
		return
	_outro_timer = 0.0
	_outro_transitioning = false
	if _outro_sfx_tween != null and _outro_sfx_tween.is_valid():
		_outro_sfx_tween.kill()
		_outro_sfx_tween = null
	if _outro_anim_tween != null and _outro_anim_tween.is_valid():
		_outro_anim_tween.kill()
		_outro_anim_tween = null

	# Sync latest Drive Outro BGMs: Panel 1-2 -> BGM 1-2, Panel 3 (explosion) -> silent punch, Panel 4/4.5/5 -> BGM 4-5
	if _market_bgm_player != null:
		if idx <= 1 and _outro_bgm_1_2_wav != null:
			if _market_bgm_player.stream != _outro_bgm_1_2_wav or not _market_bgm_player.playing:
				_market_bgm_player.stream = _outro_bgm_1_2_wav
				_market_bgm_player.play()
		elif idx == 2:
			_market_bgm_player.stop()
		elif idx >= 3 and _outro_bgm_4_5_wav != null:
			if _market_bgm_player.stream != _outro_bgm_4_5_wav or not _market_bgm_player.playing:
				_market_bgm_player.stream = _outro_bgm_4_5_wav
				_market_bgm_player.play()

	var cur_page: int = int(_outro_steps[idx]["page"])
	for i in range(_outro_steps.size()):
		var tr_i: TextureRect = _outro_steps[i]["node"]
		var pg_i: int = int(_outro_steps[i]["page"])
		var is_transient: bool = bool(_outro_steps[i].get("slide_out_right", false))
		if pg_i != cur_page or (i < idx and is_transient):
			tr_i.visible = false
			tr_i.position = Vector2.ZERO
		elif i < idx:
			tr_i.visible = true
			tr_i.modulate.a = 1.0
			tr_i.position = Vector2.ZERO
	var cur_node: TextureRect = _outro_steps[idx]["node"]
	var slide_in_r: bool = bool(_outro_steps[idx].get("slide_in_right", false))
	cur_node.visible = true
	if slide_in_r:
		cur_node.position = Vector2(760.0, 0.0)
		cur_node.modulate.a = 0.0
		_outro_anim_tween = create_tween().set_parallel(true)
		_outro_anim_tween.tween_property(cur_node, "position:x", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_outro_anim_tween.tween_property(cur_node, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		var fade_dur: float = float(_outro_steps[idx].get("fade_in", 0.42))
		var fade_ease := Tween.EASE_IN_OUT if fade_dur > 1.0 else Tween.EASE_OUT
		cur_node.position = Vector2.ZERO
		cur_node.modulate.a = 0.0
		_outro_anim_tween = create_tween()
		_outro_anim_tween.tween_property(cur_node, "modulate:a", 1.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(fade_ease)
	_play_comic_fade(idx)
	var sfx_id: int = int(_outro_steps[idx]["sfx"])
	if bool(_outro_steps[idx].get("is_panel_5", false)):
		# Latest Drive Outro Panel 5 SFX sequence: Throw (1) -> Distant Explosion (2)
		if _outro_panel_5_throw_wav != null:
			_play_panel_sfx(_outro_panel_5_throw_wav)
		if _outro_panel_5_boom_wav != null:
			_outro_sfx_tween = create_tween()
			_outro_sfx_tween.tween_interval(0.45)
			_outro_sfx_tween.tween_callback(func():
				if current_screen == Screen.ENDING and _outro_container != null and _outro_container.visible:
					_play_panel_sfx(_outro_panel_5_boom_wav)
			)
	elif sfx_id > 0:
		var sfx_vol := -11.0 if sfx_id == 4 else 0.0
		_play_panel_sfx(_outro_panel_sfx.get(sfx_id, null), sfx_vol)


func _advance_outro_comic() -> void:
	if _outro_transitioning:
		return
	_outro_timer = 0.0
	if _outro_step >= 0 and _outro_step < _outro_steps.size() and bool(_outro_steps[_outro_step].get("slide_out_right", false)):
		# Panel 4.5 slides OUT back to the right, then immediately hands off to Panel 5!
		_outro_transitioning = true
		var cur_node: TextureRect = _outro_steps[_outro_step]["node"]
		if _outro_anim_tween != null and _outro_anim_tween.is_valid():
			_outro_anim_tween.kill()
		_outro_anim_tween = create_tween().set_parallel(true)
		_outro_anim_tween.tween_property(cur_node, "position:x", 760.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_outro_anim_tween.tween_property(cur_node, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_outro_anim_tween.chain().tween_callback(func():
			cur_node.visible = false
			cur_node.position = Vector2.ZERO
			_outro_transitioning = false
			if current_screen != Screen.ENDING or _outro_container == null or not _outro_container.visible:
				return
			if _outro_step + 1 < _outro_steps.size():
				_outro_step += 1
				_reveal_outro_step(_outro_step)
			else:
				_show_ending_card()
		)
		return
	if _outro_step + 1 < _outro_steps.size():
		_outro_step += 1
		_reveal_outro_step(_outro_step)
	else:
		_show_ending_card()


func _show_ending_card() -> void:
	_outro_timer = 0.0
	if _outro_sfx_tween != null and _outro_sfx_tween.is_valid():
		_outro_sfx_tween.kill()
		_outro_sfx_tween = null
	if _market_bgm_player != null and _outro_bgm_4_5_wav != null:
		if _market_bgm_player.stream != _outro_bgm_4_5_wav or not _market_bgm_player.playing:
			_market_bgm_player.stream = _outro_bgm_4_5_wav
			_market_bgm_player.play()
	if _outro_container != null:
		_outro_container.visible = false
	if _outro_card != null:
		_outro_card.visible = false
	state.has_reached_ending = true
	var all_bold := state.has_completed_all_bold()
	if _ending_title_tag != null:
		_ending_title_tag.text = "THE END"
	if _ending_score_lbl != null:
		var career_sc := state.get_total_career_score()
		if career_sc > 0:
			_ending_score_lbl.text = "TOTAL SCORE  %s" % _format_score(career_sc)
			_ending_score_lbl.visible = true
		else:
			_ending_score_lbl.visible = false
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
			_ending_desc.text = "All you did was for nothing xixixi"
		if _ending_btn != null:
			_ending_btn.text = "TRY BOLD HAGGLE"
			_ending_btn.pressed.connect(func():
				state.has_reached_ending = true
				state.selected_npc_index = 0
				_switch_screen(Screen.MARKETPLACE)
			)
	# Immediately present the animated Credits screen when the game finishes!
	# Closing Credits ("CONTINUE" / ESC) smoothly reveals the THE END card underneath.
	_open_credits(true)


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
		var is_bold_done := state.is_npc_bold_completed(String(npc_i["npc_id"]))
		var is_done := state.is_npc_completed(String(npc_i["npc_id"]))
		var is_open := state.can_negotiate_with(npc_i)
		if is_cur:
			_style_button(dot, COL_ORANGE, COL_ORANGE_HOVER)
		elif is_bold_done:
			_style_button(dot, Color("#D89C0C"), Color("#EAB424"))
		elif is_done:
			_style_button(dot, Color("#5E9E6B"), Color("#70B47E"))
		elif is_open:
			_style_button(dot, Color("#8E8072"), Color("#A19385"))
		else:
			_style_button(dot, Color("#4A423C"), Color("#5C524B"))

	var sel := state.get_selected_npc()
	if sel.is_empty():
		return

	var npc_id := String(sel["npc_id"])
	var completed := state.is_npc_completed(npc_id)
	var bold_completed := state.is_npc_bold_completed(npc_id)
	var can_trade := state.can_negotiate_with(sel)
	var can_bold := state.can_bold_haggle_with(sel)
	var is_boss := (npc_id == "tribal_leader") and can_trade
	backdrop.set_boss_atmosphere(is_boss, 0.28)
	var np_style := _make_card_style(
		Color(0.12, 0.22, 0.19, 0.94) if is_boss else Color(0.18, 0.13, 0.10, 0.90),
		Color("#26887D") if is_boss else COL_UMBER,
		14
	)
	np_style.content_margin_top = 6
	np_style.content_margin_bottom = 6
	market_name_plate.add_theme_stylebox_override("panel", np_style)
	market_hero_name.add_theme_color_override("font_color", Color("#FFE082") if is_boss else (COL_CREAM if can_trade else Color("#B8ACA0")))
	var req_id := String(sel["required_item"])
	var rew_id := String(sel["reward_item"])

	# Hero portrait showcase on the left-center (pure dark mystery silhouette when locked!)
	market_hero_shape.setup(
		npc_id,
		Color.from_string(String(sel.get("accent_color", "#8E8C62")), Color.WHITE),
		""
	)
	market_hero_shape.is_selected = false
	market_hero_shape.dimmed = false
	market_hero_shape.is_locked_silhouette = not can_trade
	market_hero_shape.is_completed = completed
	market_hero_shape.set_mood("setuju" if (completed and can_trade) else "normal")
	market_hero_shape.queue_redraw()

	market_hero_name.text = String(sel["display_name"]).to_upper() if can_trade else "???"
	if bold_completed:
		market_hero_status.text = "★ BOLD MASTERED"
		market_hero_status.add_theme_color_override("font_color", Color("#FFE082"))
		market_hero_status.visible = true
	elif completed:
		market_hero_status.text = "✓ EASY DONE"
		market_hero_status.add_theme_color_override("font_color", Color("#6FCF97"))
		market_hero_status.visible = true
	elif can_trade:
		market_hero_status.text = ""
		market_hero_status.visible = false
	else:
		var req_lv := state.get_npc_index(npc_id)
		market_hero_status.text = "🔒 CLEAR LEVEL %d FIRST" % maxi(req_lv, 1)
		market_hero_status.add_theme_color_override("font_color", Color("#D2C4B4"))
		market_hero_status.visible = true

	# Right side trade card nailed strip always reads "Trade Offer" (avoid duplicate NPC name)
	panel_npc_title.text = "Trade Offer"

	market_ask_box.set_item(state.get_item_texture(req_id), state.get_item_color(req_id), false)
	market_ask_box.modulate = Color.WHITE if can_trade else Color(0.20, 0.18, 0.16, 0.85)
	market_ask_name.text = state.get_item_name(req_id) if can_trade else "???"
	market_offer_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
	market_offer_box.modulate = Color.WHITE if can_trade else Color(0.06, 0.05, 0.05, 0.90)
	market_offer_name.text = state.get_item_name(rew_id) if can_trade else "???"

	if can_trade:
		btn_safe.disabled = false
		btn_safe.set_meta("skip_click_sfx", false)
		btn_safe.modulate = Color.WHITE
		btn_safe.text = "EASY HAGGLE"
	else:
		btn_safe.disabled = false
		btn_safe.set_meta("skip_click_sfx", true)
		btn_safe.modulate = Color(0.72, 0.68, 0.64, 0.88)
		btn_safe.text = "🔒 LOCKED"

	if can_bold:
		btn_risky.disabled = false
		btn_risky.set_meta("skip_click_sfx", false)
		btn_risky.modulate = Color.WHITE
		btn_risky.text = "BOLD HAGGLE"
	else:
		btn_risky.disabled = false
		btn_risky.set_meta("skip_click_sfx", true)
		btn_risky.modulate = Color(0.72, 0.68, 0.64, 0.88)
		btn_risky.text = "🔒 BOLD HAGGLE"


func _shake_locked_button(btn: Button, msg: String) -> void:
	_play_locked_sfx()
	if market_hero_status != null:
		market_hero_status.text = msg
		market_hero_status.add_theme_color_override("font_color", Color("#FF9E80"))
		market_hero_status.visible = true
	if btn != null:
		var base_x := btn.position.x
		var tw := create_tween()
		tw.tween_property(btn, "position:x", base_x - 7.0, 0.04)
		tw.tween_property(btn, "position:x", base_x + 7.0, 0.05)
		tw.tween_property(btn, "position:x", base_x, 0.04)


func _begin_selected_negotiation(risky: bool) -> void:
	var sel := state.get_selected_npc()
	if sel.is_empty():
		return
	if risky:
		if not state.can_bold_haggle_with(sel):
			_shake_locked_button(btn_risky, state.get_bold_lock_reason(sel))
			return
	else:
		if not state.can_negotiate_with(sel):
			var req_lv := state.get_npc_index(String(sel.get("npc_id", "")))
			_shake_locked_button(btn_safe, "🔒 CLEAR LEVEL %d FIRST" % maxi(req_lv, 1))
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
	last_npc_played = npc
	last_risky_played = risky
	_switch_screen(Screen.NEGOTIATION)
	result_overlay.visible = false
	judgement_icon.visible = false
	judgement_label.text = "READY!"
	judgement_label.add_theme_color_override("font_color", COL_CREAM)
	_spoken_pattern.clear()
	npc_speech_label.text = "..."
	if npc_bubble_wrap != null:
		npc_bubble_wrap.visible = true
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
	_displayed_score = 0.0
	_target_score = 0
	if score_hud_box != null:
		score_hud_box.visible = not is_tutorial_mode
		score_hud_box.modulate.a = 1.0
	if score_hud_label != null:
		score_hud_label.text = "SCORE  000,000"
	if combo_hud_label != null:
		combo_hud_label.visible = false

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
	elif manager.phase == NegotiationManager.Phase.NPC_TURN and beat_in_bar == 3:
		manager.play_turnaround_cue()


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
	if npc_bubble_wrap != null:
		npc_bubble_wrap.visible = true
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


func _format_score(val: int, pad_zero: bool = false) -> String:
	var n: int = maxi(val, 0)
	var raw: String = ("%06d" % n) if pad_zero else str(n)
	var out: String = ""
	var count: int = 0
	for i in range(raw.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = raw[i] + out
		count += 1
	return out


func _spawn_score_pop(text_str: String, col: Color) -> void:
	if neg_hud == null or is_tutorial_mode or text_str == "":
		return
	if _score_pop_tween != null and _score_pop_tween.is_valid():
		_score_pop_tween.kill()
		_score_pop_tween = null
	if not is_instance_valid(_active_score_pop):
		_active_score_pop = Label.new()
		_active_score_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if judgement_font != null:
			_active_score_pop.add_theme_font_override("font", judgement_font)
		_active_score_pop.add_theme_font_size_override("font_size", 22)
		_active_score_pop.add_theme_color_override("font_outline_color", Color("#241914"))
		_active_score_pop.add_theme_constant_override("outline_size", 5)
		_active_score_pop.size = Vector2(260, 34)
		_active_score_pop.pivot_offset = Vector2(130, 17)
		_active_score_pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		neg_hud.add_child(_active_score_pop)
	_active_score_pop.text = text_str
	_active_score_pop.add_theme_color_override("font_color", col)
	_active_score_pop.position = Vector2(492, 364)
	_active_score_pop.scale = Vector2(1.18, 1.18)
	_active_score_pop.modulate.a = 1.0
	_active_score_pop.visible = true
	_score_pop_tween = create_tween()
	_score_pop_tween.set_parallel(true)
	_score_pop_tween.tween_property(_active_score_pop, "position:y", 342.0, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_score_pop_tween.tween_property(_active_score_pop, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_score_pop_tween.tween_property(_active_score_pop, "modulate:a", 0.0, 0.24).set_delay(0.24)


func _on_score_updated(total_score: int, delta_points: int, combo: int, multiplier: float, kind: String) -> void:
	_target_score = total_score
	if kind == "RESET":
		_displayed_score = float(total_score)
		if score_hud_label != null:
			score_hud_label.text = "SCORE  %s" % _format_score(total_score, true)
		if combo_hud_label != null:
			combo_hud_label.visible = false
			combo_hud_label.text = ""
		return

	if score_hud_label != null and delta_points > 0:
		score_hud_label.scale = Vector2(1.12, 1.12)
		var tw := create_tween()
		tw.tween_property(score_hud_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if combo_hud_label != null:
		if combo >= 2 and not is_tutorial_mode:
			combo_hud_label.visible = true
			var mult_tag := ("  (x%.2f)" % multiplier) if multiplier > 1.05 else ""
			combo_hud_label.text = "x%d COMBO%s" % [combo, mult_tag]
			var c_col := Color("#FFF3D4")
			if combo >= 15:
				c_col = Color("#FF7A45")
			elif combo >= 10:
				c_col = Color("#FFD447")
			elif combo >= 5:
				c_col = Color("#7ED6A7")
			combo_hud_label.add_theme_color_override("font_color", c_col)
			combo_hud_label.scale = Vector2(1.22, 1.22)
			var ctw := create_tween()
			ctw.tween_property(combo_hud_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			combo_hud_label.visible = false

	if delta_points > 0:
		match kind:
			"PERFECT":
				_spawn_score_pop("+%d" % delta_points, Color("#FFE066"))
			"GOOD":
				_spawn_score_pop("+%d" % delta_points, Color("#7ED6A7"))
			"HOLD_PERFECT":
				_spawn_score_pop("HOLD +%d!" % delta_points, Color("#FFD447"))
			"HOLD_OK":
				_spawn_score_pop("HOLD +%d" % delta_points, Color("#7ED6A7"))


func _on_hold_resolved(sound_key: String, status: String, bonus_points: int, haggle_val: float) -> void:
	if is_tutorial_mode and manager.haggle < 0.24:
		manager.haggle = 0.30
		haggle_val = 0.30
	_update_hud(haggle_val, manager.hearts)
	match status:
		"PERFECT":
			beat_bar.trigger_key_glow(sound_key, "PERFECT")
			sound_row.trigger_key_glow(sound_key)
			judgement_icon.visible = false
			judgement_label.text = "HOLD PERFECT!"
			judgement_label.add_theme_color_override("font_color", Color("#FFD447"))
			_pop_judgement()
			juice.trigger_perfect_feedback()
		"OK":
			beat_bar.trigger_key_glow(sound_key, "GOOD")
			sound_row.trigger_key_glow(sound_key)
			judgement_icon.visible = false
			judgement_label.text = "HOLD OK"
			judgement_label.add_theme_color_override("font_color", Color("#7ED6A7"))
			_pop_judgement()
		"DROP", "DROPPED":
			beat_bar.trigger_key_glow(sound_key, "MISS")
			var m_tex: Texture2D = _feedback_tex.get("MISS", null) as Texture2D
			judgement_icon.texture = m_tex
			judgement_icon.visible = (m_tex != null)
			judgement_label.text = "HOLD DROP!"
			judgement_label.add_theme_color_override("font_color", Color("#FF6B6B"))
			_pop_judgement()
			juice.trigger_miss_feedback()
			if haggle_val > 0.18:
				npc_mood_label.text = "Confused ?"
				npc_shape.set_mood("bingung")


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
			judgement_label.text = "" if p_tex != null else "PERFECT!"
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


func _on_npc_rejected(_reject_line: String, next_bpm: float) -> void:
	npc_shape.trigger_rejection_drama()
	juice.trigger_miss_feedback()
	npc_mood_label.text = "REJECTED!"
	npc_speech_label.text = ""
	if npc_bubble_wrap != null:
		npc_bubble_wrap.visible = false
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
		if result_col_divider != null:
			result_col_divider.visible = false
		if result_score_wrap != null:
			result_score_wrap.visible = false
		result_title.text = "TUTORIAL COMPLETE!"
		result_title.add_theme_color_override("font_color", COL_ORANGE)
		result_body.visible = true
		result_body.text = "You mastered vocal rhythm & the DEAL BAR!\nNow go win over all 4 traders in the Bazaar."
		result_primary_btn.text = "ENTER BAZAAR"
		result_primary_btn.pressed.connect(func(): _switch_screen(Screen.MARKETPLACE))
		result_secondary_btn.visible = true
		result_secondary_btn.text = "Back to Menu"
		result_secondary_btn.pressed.connect(func(): _switch_screen(Screen.TITLE))
		return

	var summary := manager.get_score_summary()
	var final_score: int = int(summary.get("score", 0))
	var rank_str: String = String(summary.get("rank", "C"))
	var is_new_best := false
	if won:
		is_new_best = state.record_score(String(last_npc_played.get("npc_id", "")), last_risky_played, summary)
	if result_score_wrap != null:
		result_score_wrap.visible = true
		result_score_label.text = _format_score(final_score, false)
		result_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if won else HORIZONTAL_ALIGNMENT_CENTER
		if result_new_best_pill != null:
			result_new_best_pill.visible = (won and is_new_best)
		if result_rank_box != null:
			result_rank_box.visible = won
		var sc_eb := result_new_best_pill.get_parent() as HBoxContainer if result_new_best_pill != null else null
		if sc_eb != null:
			sc_eb.alignment = BoxContainer.ALIGNMENT_BEGIN if won else BoxContainer.ALIGNMENT_CENTER
		if won:
			result_rank_label.text = rank_str
			var r_col := Color("#8E5A4B")
			match rank_str:
				"S":
					r_col = Color("#E6B830")
				"A":
					r_col = Color("#4E9A62")
				"B":
					r_col = Color("#DF6B35")
			result_rank_label.add_theme_color_override("font_color", r_col)
			if result_rank_box != null:
				var rb_sb := result_rank_box.get_theme_stylebox("panel") as StyleBoxFlat
				if rb_sb != null:
					rb_sb.border_color = r_col
		if result_stat_perfect != null:
			result_stat_perfect.text = str(int(summary.get("perfect", 0)))
		if result_stat_good != null:
			result_stat_good.text = str(int(summary.get("good", 0)))
		if result_stat_miss != null:
			result_stat_miss.text = str(int(summary.get("miss", 0)))
		if result_stat_combo != null:
			result_stat_combo.text = str(int(summary.get("max_combo", 0)))
		var drops: int = int(summary.get("hold_drop", 0))
		if result_drop_label != null:
			result_drop_label.visible = (drops > 0)
			result_drop_label.text = "HOLD DROPS: %d" % drops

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
		if result_col_divider != null:
			result_col_divider.visible = true
		result_reward_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
		result_reward_name.text = state.get_item_name(rew_id)

		var new_s := String(outcome["unlocked_sound"])
		if new_s != "":
			if result_unlock_pill != null:
				result_unlock_pill.visible = true
				result_unlock_label.text = "Voice [%s] \"%s\" Unlocked!" % [new_s, state.get_sound_vowel(new_s)]
			result_body.visible = false
		else:
			if result_unlock_pill != null:
				result_unlock_pill.visible = false
			result_body.visible = false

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
		if result_col_divider != null:
			result_col_divider.visible = false
		if result_unlock_pill != null:
			result_unlock_pill.visible = false
		npc_mood_label.text = "NO DEAL"
		npc_shape.set_mood("gasetuju")
		result_title.text = "NEGOTIATION FAILED"
		result_title.add_theme_color_override("font_color", Color("#C93B3B"))
		result_body.visible = true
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

	if credits_overlay != null and credits_overlay.visible:
		if event.keycode == KEY_ESCAPE or (_credits_from_ending and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
			_play_ui_click()
			_close_credits()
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
		# Outro comic runs strictly on its automatic sequence (no manual skip or key-advance)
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
