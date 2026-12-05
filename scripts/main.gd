extends Control

enum Screen { TITLE, MARKETPLACE, NEGOTIATION, ENDING }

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
var market_screen: Control
var neg_screen: Control
var ending_screen: Control
var pause_overlay: Control
var settings_overlay: Control
var howto_overlay: Control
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
	state.load_data("res://data/npcs.json")

	clock = RhythmClock.new()
	add_child(clock)
	manager = NegotiationManager.new()
	add_child(manager)
	juice = JuiceController.new()
	add_child(juice)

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
	_build_marketplace_screen()
	_build_negotiation_screen()
	_build_ending_screen()
	_build_pause_overlay()
	_build_settings_overlay()
	_build_howto_overlay()
	_build_tutorial_spotlight()

	_apply_bus_volume("Music", 0.80)
	_apply_bus_volume("SFX", 0.80)
	_switch_screen(Screen.TITLE)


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
	# Matches Figma wireframe "tiscren": Top LOGO box + centered card with PLAY / SETTINGS / QUIT
	title_screen = Control.new()
	title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_screen)

	# Top-center LOGO card
	var logo_card := PanelContainer.new()
	logo_card.position = Vector2(340, 74)
	logo_card.size = Vector2(600, 185)
	logo_card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_UMBER, 18))
	title_screen.add_child(logo_card)

	var lv := VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 8)
	logo_card.add_child(lv)

	var title := Label.new()
	title.text = "PROJECT: ECHOES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", COL_UMBER)
	lv.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Back to Basic  •  Rhythm-Based Negotiation"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", COL_INK)
	lv.add_child(subtitle)

	# Centered 4-button menu card (PLAY / TUTORIAL / SETTINGS / QUIT)
	var menu_card := PanelContainer.new()
	menu_card.position = Vector2(440, 286)
	menu_card.size = Vector2(400, 368)
	menu_card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_UMBER, 18))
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
	play_btn.pressed.connect(func(): _switch_screen(Screen.MARKETPLACE))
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
	card.offset_left = -240
	card.offset_right = 240
	card.offset_top = -225
	card.offset_bottom = 225
	card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_UMBER, 18))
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
	div.color = COL_UMBER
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
	m_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	s_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	settings_to_market_btn.text = "KEMBALI KE PASAR"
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
	card.offset_left = -240
	card.offset_right = 240
	card.offset_top = -220
	card.offset_bottom = 220
	card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_UMBER, 18))
	pause_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	card.add_child(vbox)

	var header := Label.new()
	header.text = "PAUSED"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 34)
	header.add_theme_color_override("font_color", COL_UMBER)
	vbox.add_child(header)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(160, 3)
	div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	div.color = COL_UMBER
	vbox.add_child(div)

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


func _open_settings(from_ingame: bool) -> void:
	settings_to_market_btn.visible = from_ingame
	settings_overlay.visible = true


func _build_marketplace_screen() -> void:
	# 1-character-per-page Marketplace over connected 4-panel panoramic background
	market_screen = Control.new()
	market_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(market_screen)

	# TOP HUD BAR (compact, breathing room for panoramic BG)
	var hud_card := PanelContainer.new()
	hud_card.position = Vector2(28, 18)
	hud_card.size = Vector2(1224, 58)
	var hud_style := _make_card_style(Color(0.965, 0.937, 0.886, 0.94), COL_UMBER, 14)
	hud_style.content_margin_top = 8
	hud_style.content_margin_bottom = 8
	hud_card.add_theme_stylebox_override("panel", hud_style)
	market_screen.add_child(hud_card)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	hud_card.add_child(top_bar)

	var back_menu_btn := Button.new()
	back_menu_btn.text = "◀ MENU"
	back_menu_btn.custom_minimum_size = Vector2(96, 34)
	back_menu_btn.add_theme_font_size_override("font_size", 14)
	_style_button(back_menu_btn, Color("#8E5A4B"), Color("#A66B5A"))
	back_menu_btn.pressed.connect(func(): _switch_screen(Screen.TITLE))
	top_bar.add_child(back_menu_btn)

	market_item_label = Label.new()
	market_item_label.add_theme_font_size_override("font_size", 17)
	market_item_label.add_theme_color_override("font_color", COL_UMBER)
	top_bar.add_child(market_item_label)

	var vsep := ColorRect.new()
	vsep.custom_minimum_size = Vector2(2, 26)
	vsep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vsep.color = Color(0.41, 0.29, 0.20, 0.35)
	top_bar.add_child(vsep)

	market_sounds_box = HBoxContainer.new()
	market_sounds_box.add_theme_constant_override("separation", 6)
	market_sounds_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(market_sounds_box)

	# Page indicator dots (1..4) in top-right
	var dots_row := HBoxContainer.new()
	dots_row.add_theme_constant_override("separation", 8)
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(dots_row)

	market_page_dots.clear()
	for i in range(state.npcs.size()):
		var dot := Button.new()
		dot.custom_minimum_size = Vector2(34, 34)
		dot.text = str(i + 1)
		dot.add_theme_font_size_override("font_size", 14)
		var idx := i
		dot.pressed.connect(func():
			var dir := signi(idx - state.selected_npc_index)
			state.selected_npc_index = idx
			_refresh_marketplace(dir)
		)
		dots_row.add_child(dot)
		market_page_dots.append(dot)

	var help_btn := Button.new()
	help_btn.text = "?"
	help_btn.custom_minimum_size = Vector2(38, 34)
	help_btn.add_theme_font_size_override("font_size", 17)
	_style_button(help_btn, COL_TEAL, COL_TEAL_HOVER)
	help_btn.pressed.connect(func(): _start_playable_tutorial())
	top_bar.add_child(help_btn)

	# LEFT / RIGHT PAGE ARROWS
	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.position = Vector2(24, 326)
	prev_btn.size = Vector2(54, 72)
	prev_btn.add_theme_font_size_override("font_size", 24)
	_style_button(prev_btn, Color(0.23, 0.16, 0.12, 0.88), COL_ORANGE)
	prev_btn.pressed.connect(func():
		state.select_prev()
		_refresh_marketplace(-1)
	)
	market_screen.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.position = Vector2(1202, 326)
	next_btn.size = Vector2(54, 72)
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
	market_hero_name.add_theme_font_size_override("font_size", 22)
	market_hero_name.add_theme_color_override("font_color", COL_CREAM)
	np_v.add_child(market_hero_name)

	market_hero_status = Label.new()
	market_hero_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_hero_status.add_theme_font_size_override("font_size", 14)
	np_v.add_child(market_hero_status)

	# RIGHT SIDE INFO & ACTION CARD (Rule of Thirds focal balance — enlarged for bigger item showcases)
	var panel := PanelContainer.new()
	panel.position = Vector2(652, 128)
	panel.size = Vector2(524, 484)
	var p_style := _make_card_style(Color(0.965, 0.937, 0.886, 0.95), COL_UMBER, 18)
	p_style.content_margin_left = 26
	p_style.content_margin_right = 26
	p_style.content_margin_top = 22
	p_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", p_style)
	market_screen.add_child(panel)

	var p_vbox := VBoxContainer.new()
	p_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_theme_constant_override("separation", 14)
	panel.add_child(p_vbox)

	market_stage_label = Label.new()
	market_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_stage_label.add_theme_font_size_override("font_size", 13)
	market_stage_label.add_theme_color_override("font_color", COL_TEAL)
	p_vbox.add_child(market_stage_label)

	panel_npc_title = Label.new()
	panel_npc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_npc_title.add_theme_font_size_override("font_size", 28)
	panel_npc_title.add_theme_color_override("font_color", COL_UMBER)
	p_vbox.add_child(panel_npc_title)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(220, 2)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	divider.color = Color(0.41, 0.29, 0.20, 0.30)
	p_vbox.add_child(divider)

	# Visual Barter Row: Asking for [box] -> Offering [box]
	var trade_row := HBoxContainer.new()
	trade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	trade_row.add_theme_constant_override("separation", 20)
	p_vbox.add_child(trade_row)

	var ask_col := VBoxContainer.new()
	ask_col.alignment = BoxContainer.ALIGNMENT_CENTER
	ask_col.add_theme_constant_override("separation", 4)
	trade_row.add_child(ask_col)

	var ask_hdr := Label.new()
	ask_hdr.text = "Asking for"
	ask_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask_hdr.add_theme_font_size_override("font_size", 13)
	ask_hdr.add_theme_color_override("font_color", COL_INK)
	ask_col.add_child(ask_hdr)

	var ask_frame := PanelContainer.new()
	ask_frame.custom_minimum_size = Vector2(136, 122)
	var af_style := _make_card_style(Color("#EFE7DA"), COL_UMBER, 10)
	af_style.set_border_width_all(2)
	af_style.set_content_margin_all(2)
	ask_frame.add_theme_stylebox_override("panel", af_style)
	ask_col.add_child(ask_frame)

	market_ask_box = ItemSlotWidget.new()
	market_ask_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_ask_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ask_frame.add_child(market_ask_box)

	market_ask_name = Label.new()
	market_ask_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_ask_name.add_theme_font_size_override("font_size", 15)
	market_ask_name.add_theme_color_override("font_color", COL_UMBER)
	ask_col.add_child(market_ask_name)

	var arrow_lbl := Label.new()
	arrow_lbl.text = "→"
	arrow_lbl.add_theme_font_size_override("font_size", 32)
	arrow_lbl.add_theme_color_override("font_color", COL_ORANGE)
	trade_row.add_child(arrow_lbl)

	var off_col := VBoxContainer.new()
	off_col.alignment = BoxContainer.ALIGNMENT_CENTER
	off_col.add_theme_constant_override("separation", 4)
	trade_row.add_child(off_col)

	var off_hdr := Label.new()
	off_hdr.text = "Offering"
	off_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_hdr.add_theme_font_size_override("font_size", 13)
	off_hdr.add_theme_color_override("font_color", COL_INK)
	off_col.add_child(off_hdr)

	var off_frame := PanelContainer.new()
	off_frame.custom_minimum_size = Vector2(136, 122)
	off_frame.add_theme_stylebox_override("panel", af_style.duplicate())
	off_col.add_child(off_frame)

	market_offer_box = ItemSlotWidget.new()
	market_offer_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_offer_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	off_frame.add_child(market_offer_box)

	market_offer_name = Label.new()
	market_offer_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_offer_name.add_theme_font_size_override("font_size", 14)
	market_offer_name.add_theme_color_override("font_color", COL_UMBER)
	off_col.add_child(market_offer_name)

	# Stacked Action Buttons (clear primary vs secondary hierarchy)
	btn_safe = Button.new()
	btn_safe.custom_minimum_size = Vector2(410, 54)
	btn_safe.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_safe.add_theme_font_size_override("font_size", 17)
	_style_button(btn_safe, COL_TEAL, COL_TEAL_HOVER)
	btn_safe.pressed.connect(func(): _begin_selected_negotiation(false))
	p_vbox.add_child(btn_safe)

	btn_risky = Button.new()
	btn_risky.custom_minimum_size = Vector2(410, 50)
	btn_risky.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_risky.add_theme_font_size_override("font_size", 15)
	_style_button(btn_risky, COL_ORANGE, COL_ORANGE_HOVER)
	btn_risky.pressed.connect(func(): _begin_selected_negotiation(true))
	p_vbox.add_child(btn_risky)

	var nav_hint := Label.new()
	nav_hint.text = "← / →  Ganti Pedagang    •    Enter  Mulai Negosiasi"
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_hint.add_theme_font_size_override("font_size", 12)
	nav_hint.add_theme_color_override("font_color", Color("#7A6858"))
	p_vbox.add_child(nav_hint)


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

	# Top-right MENU button (pinned to neg_hud)
	menu_btn = Button.new()
	menu_btn.text = "MENU"
	menu_btn.position = Vector2(1168, 14)
	menu_btn.size = Vector2(96, 38)
	menu_btn.add_theme_font_size_override("font_size", 15)
	_style_button(menu_btn, COL_TEAL, COL_TEAL_HOVER)
	menu_btn.pressed.connect(func():
		pause_overlay.visible = true
		manager.set_paused(true)
	)
	neg_hud.add_child(menu_btn)

	# Top-center BAR NEGO + Warning Pill (pinned to neg_hud)
	bar_lbl = Label.new()
	bar_lbl.text = "BAR NEGO"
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
	player_card_panel.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_UMBER, 14))
	neg_stage.add_child(player_card_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	player_card_panel.add_child(pv)

	var p_hdr := Label.new()
	p_hdr.text = "PLAYER"
	p_hdr.add_theme_font_size_override("font_size", 20)
	p_hdr.add_theme_color_override("font_color", COL_UMBER)
	pv.add_child(p_hdr)

	var items_row := HBoxContainer.new()
	items_row.add_theme_constant_override("separation", 16)
	pv.add_child(items_row)

	# Barang dibawa
	var c_col := VBoxContainer.new()
	c_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_row.add_child(c_col)
	var c_lbl := Label.new()
	c_lbl.text = "Barang dibawa"
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.add_theme_font_size_override("font_size", 13)
	c_lbl.add_theme_color_override("font_color", COL_INK)
	c_col.add_child(c_lbl)
	carried_item_box = ItemSlotWidget.new()
	carried_item_box.custom_minimum_size = Vector2(144, 118)
	carried_item_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c_col.add_child(carried_item_box)
	carried_item_name = Label.new()
	carried_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	carried_item_name.add_theme_font_size_override("font_size", 14)
	carried_item_name.add_theme_color_override("font_color", COL_INK)
	c_col.add_child(carried_item_name)

	# Barang diminta (reward target)
	var w_col := VBoxContainer.new()
	w_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_row.add_child(w_col)
	var w_lbl := Label.new()
	w_lbl.text = "Barang diminta"
	w_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w_lbl.add_theme_font_size_override("font_size", 13)
	w_lbl.add_theme_color_override("font_color", COL_INK)
	w_col.add_child(w_lbl)
	wanted_item_box = ItemSlotWidget.new()
	wanted_item_box.custom_minimum_size = Vector2(144, 118)
	wanted_item_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w_col.add_child(wanted_item_box)
	wanted_item_name = Label.new()
	wanted_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wanted_item_name.add_theme_font_size_override("font_size", 13)
	wanted_item_name.add_theme_color_override("font_color", COL_INK)
	w_col.add_child(wanted_item_name)

	round_label = Label.new()
	round_label.text = "Ronde 1/2"
	round_label.add_theme_font_size_override("font_size", 17)
	round_label.add_theme_color_override("font_color", COL_UMBER)
	pv.add_child(round_label)

	var suara_lbl := Label.new()
	suara_lbl.text = "Suara (A / S / D / F)"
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
	judgement_label.text = "SIAP!"
	neg_hud.add_child(judgement_label)

	# RIGHT-CENTER NPC SHOWCASE (no background card — positioned cleanly away from center gap)
	npc_frame_panel = PanelContainer.new()
	npc_frame_panel.position = Vector2(756, 122)
	npc_frame_panel.size = Vector2(394, 376)
	npc_frame_panel.pivot_offset = npc_frame_panel.size * 0.5
	npc_frame_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	neg_stage.add_child(npc_frame_panel)

	var npc_inner := Control.new()
	npc_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	npc_frame_panel.add_child(npc_inner)

	npc_shape = CharacterShape.new()
	npc_shape.position = Vector2(18, 22)
	npc_shape.size = Vector2(356, 348)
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

	# Mood pill top-right near NPC portrait ("Normal")
	var mood_pill := PanelContainer.new()
	mood_pill.position = Vector2(282, 8)
	mood_pill.size = Vector2(118, 32)
	var mp_style := _make_card_style(COL_CREAM, COL_UMBER, 14)
	mp_style.content_margin_top = 2
	mp_style.content_margin_bottom = 2
	mood_pill.add_theme_stylebox_override("panel", mp_style)
	npc_inner.add_child(mood_pill)

	npc_mood_label = Label.new()
	npc_mood_label.text = "Normal"
	npc_mood_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	npc_mood_label.add_theme_font_size_override("font_size", 14)
	npc_mood_label.add_theme_color_override("font_color", COL_INK)
	mood_pill.add_child(npc_mood_label)

	# Speech bubble coming from the NPC's mouth — ONLY for NPC spoken words/vocals
	var bubble_wrap := Control.new()
	bubble_wrap.position = Vector2(562, 178)
	bubble_wrap.size = Vector2(204, 108)
	neg_stage.add_child(bubble_wrap)

	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([
		Vector2(170, 44),
		Vector2(204, 56),
		Vector2(170, 68)
	])
	tail.color = COL_UMBER
	bubble_wrap.add_child(tail)

	var tail_inner := Polygon2D.new()
	tail_inner.polygon = PackedVector2Array([
		Vector2(166, 47),
		Vector2(197, 56),
		Vector2(166, 65)
	])
	tail_inner.color = COL_CREAM
	bubble_wrap.add_child(tail_inner)

	var speech_bubble := PanelContainer.new()
	speech_bubble.position = Vector2(0, 0)
	speech_bubble.size = Vector2(174, 108)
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
	npc_name_label.position = Vector2(756, 500)
	npc_name_label.size = Vector2(394, 26)
	npc_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	npc_name_label.add_theme_font_size_override("font_size", 18)
	npc_name_label.add_theme_color_override("font_color", COL_CREAM)
	neg_stage.add_child(npc_name_label)

	# BOTTOM HUD: TMPT BEAT & shortcut hint (fade/slide cleanly away during NPC Solo Zoom!)
	beat_bar = BeatBar.new()
	beat_bar.position = Vector2(140, 530)
	beat_bar.size = Vector2(1000, 142)
	beat_bar.setup(manager, clock, state)
	neg_hud.add_child(beat_bar)

	shortcut_lbl = Label.new()
	shortcut_lbl.position = Vector2(140, 676)
	shortcut_lbl.size = Vector2(560, 20)
	shortcut_lbl.text = "[A / S / D / F] Vokal   •   [R] Ulang Instan   •   [ESC] Menu"
	shortcut_lbl.add_theme_font_size_override("font_size", 13)
	shortcut_lbl.add_theme_color_override("font_color", Color("#E8DEC3"))
	neg_hud.add_child(shortcut_lbl)

	red_flash = ColorRect.new()
	red_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	red_flash.color = Color(0.9, 0.15, 0.12, 0.0)
	red_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	neg_screen.add_child(red_flash)

	juice.bind_targets(neg_stage, npc_shape, player_card_panel, red_flash, neg_hud)

	# Result Popup Overlay (centered card with visual reward item showcase on win)
	result_overlay = PanelContainer.new()
	result_overlay.position = Vector2(360, 140)
	result_overlay.size = Vector2(560, 395)
	result_overlay.visible = false
	result_overlay.add_theme_stylebox_override("panel", _make_card_style())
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
	rew_hdr.text = "ITEM DIPEROLEH"
	rew_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rew_hdr.add_theme_font_size_override("font_size", 13)
	rew_hdr.add_theme_color_override("font_color", COL_TEAL)
	result_reward_wrap.add_child(rew_hdr)

	var rew_frame := PanelContainer.new()
	rew_frame.custom_minimum_size = Vector2(140, 126)
	rew_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rf_style := _make_card_style(Color("#EFE7DA"), COL_UMBER, 10)
	rf_style.set_border_width_all(3)
	rf_style.set_content_margin_all(2)
	rew_frame.add_theme_stylebox_override("panel", rf_style)
	result_reward_wrap.add_child(rew_frame)

	result_reward_box = ItemSlotWidget.new()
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


func _build_ending_screen() -> void:
	ending_screen = Control.new()
	ending_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ending_screen)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -350
	card.offset_right = 350
	card.offset_top = -180
	card.offset_bottom = 180
	card.add_theme_stylebox_override("panel", _make_card_style())
	ending_screen.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(vbox)

	var badge := Label.new()
	badge.text = "★  THE FIRST VOICE DIPEROLEH!  ★"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 36)
	badge.add_theme_color_override("font_color", COL_ORANGE)
	vbox.add_child(badge)

	var desc := Label.new()
	desc.text = "Keempat pedagang takluk oleh irama vokalmu.\nManusia kembali menemukan suara pertamanya!"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 19)
	desc.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(desc)

	var again_btn := Button.new()
	again_btn.text = "MAIN LAGI"
	again_btn.custom_minimum_size = Vector2(220, 54)
	again_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again_btn.add_theme_font_size_override("font_size", 22)
	_style_button(again_btn, COL_ORANGE, COL_ORANGE_HOVER)
	again_btn.pressed.connect(func():
		state.reset_progress()
		_switch_screen(Screen.MARKETPLACE)
	)
	vbox.add_child(again_btn)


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
		"display_name": "Elder Trader (Latihan)",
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
		"TUTORIAL LANGSUNG  •  TAHAP 1 / 6",
		"Kenali Kartu PLAYER & Vokal",
		"Di kiri adalah infomu: Barang dibawa, Barang diminta, ronde aktif, dan tombol vokal yang sudah terbuka ([A]).",
		Rect2(134, 112, 354, 390),
		Vector2(520, 210),
		"LANJUT ▶",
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
				"TUTORIAL LANGSUNG  •  TAHAP 2 / 6",
				"Dengarkan Suara Pedagang",
				"Di kanan adalah Elder Trader. Saat gilirannya, ia menyanyikan pola vokal lewat suara & bubble chat. Dengarkan iramanya pelan-pelan!",
				Rect2(666, 122, 576, 408),
				Vector2(160, 210),
				"DENGARKAN NPC ▶",
				false,
				false
			)
		TutStage.INTRO_NPC:
			tut_stage = TutStage.LISTEN_NPC
			tutorial_spotlight.show_coach(
				"TUTORIAL LANGSUNG  •  TAHAP 2 / 6",
				"Dengarkan Pola Suara NPC...",
				"Perhatikan pola vokal AA di bubble chat. Not [A] milikmu akan meluncur pelan dari kanan!",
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
				"TUTORIAL LANGSUNG  •  TAHAP 5 / 6",
				"Ronde 2: Dengarkan Pola [A] & [S]!",
				"Suara baru [S] (UU) kini terbuka! Dengarkan polanya dulu, lalu tirukan — waktu akan berhenti sebentar saat not [S] pertama tiba.",
				Rect2(),
				Vector2(410, 118),
				"",
				false,
				true
			)
			manager.set_paused(false)


func _process(delta: float) -> void:
	# Cinematic FNF NPC Solo Camera + HUD Reveal
	if current_screen == Screen.NEGOTIATION and neg_stage != null:
		var want_solo: bool = (not is_tutorial_mode) and (manager.phase == NegotiationManager.Phase.NPC_TURN)
		var target_solo := 1.0 if want_solo else 0.0
		var speed := 7.0 if want_solo else 13.0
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
				"TUTORIAL LANGSUNG  •  TAHAP 3 / 6",
				"STOP! Tekan Tombol [A] Sekarang",
				"Lihat lingkaran oranye [A] sudah tepat di garis target zona kuning (PERFECT)!\nTekan tombol [A] di keyboardmu sekarang!",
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
				"TUTORIAL LANGSUNG  •  TAHAP 3 / 6",
				"Bagus! Coba Tekan [A] Sekali Lagi",
				"Tepat seperti tadi — saat lingkaran [A] masuk zona kuning, tekan [A]! Setelah ini coba 2 ketukan sisanya tanpa berhenti.",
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
				"TUTORIAL LANGSUNG  •  TAHAP 6 / 6",
				"STOP! Ini Suara Baru [S] (UU)",
				"Kotak biru [S] sudah tepat di garis target!\nTekan tombol [S] di keyboardmu sekarang!",
				Rect2(138, 520, 310, 148),
				Vector2(476, 330),
				"",
				true,
				false
			)


func _switch_screen(target: Screen) -> void:
	current_screen = target
	title_screen.visible = (target == Screen.TITLE)
	market_screen.visible = (target == Screen.MARKETPLACE)
	neg_screen.visible = (target == Screen.NEGOTIATION)
	ending_screen.visible = (target == Screen.ENDING)
	backdrop.set_darkened(target == Screen.NEGOTIATION)
	backdrop.set_show_crowd(target == Screen.NEGOTIATION)
	if target == Screen.TITLE or target == Screen.ENDING:
		backdrop.set_boss_atmosphere(false)

	if target == Screen.MARKETPLACE:
		manager.stop_negotiation()
		backdrop.reset_stage_camera()
		_refresh_marketplace(0)
	elif target != Screen.NEGOTIATION:
		backdrop.reset_stage_camera()


func _refresh_marketplace(slide_dir: int = 0) -> void:
	backdrop.set_bg_index(state.selected_npc_index, false)
	if slide_dir != 0:
		market_hero_shape.trigger_slide(slide_dir)
	market_item_label.text = "Barang dibawa: %s" % state.get_item_name(state.current_item_id)

	for child in market_sounds_box.get_children():
		child.queue_free()
	for k in ["A", "S", "D", "F"]:
		var lbl := Label.new()
		var unlocked := state.unlocked_sounds.has(k)
		lbl.text = (" %s:%s " % [k, state.get_sound_vowel(k)]) if unlocked else " ? "
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", state.get_sound_color(k) if unlocked else Color(0.55, 0.50, 0.45))
		market_sounds_box.add_child(lbl)

	# Update top-right page indicator buttons (1..4)
	for i in range(market_page_dots.size()):
		var dot := market_page_dots[i]
		var npc_i: Dictionary = state.npcs[i]
		var is_cur := (i == state.selected_npc_index)
		var is_done := state.is_npc_completed(String(npc_i["npc_id"]))
		if is_cur:
			_style_button(dot, COL_ORANGE, COL_ORANGE_HOVER)
		elif is_done:
			_style_button(dot, Color("#5E9E6B"), Color("#6EB37B"))
		else:
			_style_button(dot, Color("#8E8072"), Color("#A19385"))

	var sel := state.get_selected_npc()
	if sel.is_empty():
		return

	var npc_id := String(sel["npc_id"])
	var is_boss := (npc_id == "tribal_leader")
	backdrop.set_boss_atmosphere(is_boss, 0.28)
	var np_style := _make_card_style(
		Color(0.05, 0.10, 0.08, 0.94) if is_boss else Color(0.18, 0.13, 0.10, 0.90),
		Color("#D8A63A") if is_boss else COL_UMBER,
		14
	)
	np_style.set_border_width_all(4 if is_boss else 3)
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
		market_hero_status.text = "✓ BARTER SELESAI  (Bisa Diulang)"
		market_hero_status.add_theme_color_override("font_color", Color("#6FCF97"))
	elif can_trade:
		market_hero_status.text = "● SIAP DITAWAR"
		market_hero_status.add_theme_color_override("font_color", Color("#FFE066"))
	else:
		market_hero_status.text = "🔒 BUTUH: %s" % state.get_item_name(req_id)
		market_hero_status.add_theme_color_override("font_color", Color("#D2C4B4"))

	# Right side trade card
	market_stage_label.text = "PEDAGANG %d / %d  •  %s  •  %d BPM" % [
		state.selected_npc_index + 1,
		state.npcs.size(),
		String(sel.get("stage", "")).to_upper(),
		base_bpm
	]
	panel_npc_title.text = String(sel["display_name"])

	market_ask_box.set_item(state.get_item_texture(req_id), state.get_item_color(req_id), false)
	market_ask_name.text = state.get_item_name(req_id)
	market_offer_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
	market_offer_name.text = state.get_item_name(rew_id)

	btn_safe.disabled = not can_trade
	btn_safe.text = "EASY HAGGLE  (%d BPM, %d Ronde)" % [base_bpm, round_count]

	if state.has_reached_ending:
		btn_risky.disabled = not can_trade
		btn_risky.text = "BOLD HAGGLE  (%d BPM, %d Ronde, +Bonus)" % [base_bpm + bonus_bpm, maxi(round_count - 1, 1)]
	else:
		btn_risky.disabled = true
		btn_risky.text = "🔒 BOLD HAGGLE  (Tamatkan game dulu)"


func _begin_selected_negotiation(risky: bool) -> void:
	var sel := state.get_selected_npc()
	if sel.is_empty() or not state.can_negotiate_with(sel):
		return
	last_npc_played = sel
	last_risky_played = risky
	_start_negotiation(sel, risky)


func _start_negotiation(npc: Dictionary, risky: bool) -> void:
	_switch_screen(Screen.NEGOTIATION)
	result_overlay.visible = false
	judgement_icon.visible = false
	judgement_label.text = "SIAP!"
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
	sound_row.queue_redraw()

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
	beat_bar.show_elder_hint = (String(npc["npc_id"]) == "elder_trader")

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
	backdrop.pulse_beat_bop(0.028 if is_strong else 0.012, 1.0 if is_strong else 0.55)
	if is_strong:
		juice.hud_bop(0.016 if manager.is_last_stand else 0.010)
	if manager.phase == NegotiationManager.Phase.COUNT_IN:
		judgement_label.text = "SIAP... %d!" % (beat_in_bar + 1)
		judgement_label.add_theme_color_override("font_color", COL_CREAM)


func _on_neg_state_changed(phase_name: String, round_idx: int, total_rounds: int) -> void:
	var prefix := "LAST" if manager.is_last_stand else "Ronde"
	round_label.text = "%s %d/%d  (%d BPM)" % [prefix, round_idx + 1, total_rounds, int(manager.active_bpm)]
	match phase_name:
		"COUNT_IN":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(false)
			judgement_label.text = "SIAP!"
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
					sound_row.queue_redraw()
				manager.set_paused(true)
				tutorial_spotlight.show_coach(
					"TUTORIAL LANGSUNG  •  TAHAP 4 / 6",
					"Kenali BAR NEGO (DEAL vs NO DEAL)",
					"Keren! Setiap PERFECT mendorong jarum ke zona DEAL (hijau) agar cepat menang. Hindari MISS agar jarum tidak jatuh & bertahan lama di NO DEAL (merah)!",
					Rect2(132, 8, 1018, 102),
					Vector2(410, 150),
					"COBA SUARA [S] ▶",
					false,
					false
				)
		"PLAYER_TURN":
			if npc_receptors != null:
				npc_receptors.set_npc_turn_active(false)
			if manager.haggle < 0.82 and manager.haggle > 0.18:
				npc_mood_label.text = "Mendengar"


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
					sub = "SALAH TOMBOL"
				"EARLY":
					sub = "TERLALU CEPAT"
				"LATE":
					sub = "TERLALU LAMBAT"
				"EXTRA":
					sub = "BUKAN WAKTUNYA"
				"MISSED":
					sub = "TERLEWAT"
			judgement_label.text = sub if m_tex != null else ("MISS!\n(%s)" % sub)
			judgement_label.add_theme_color_override("font_color", Color("#FF6B6B"))
			_pop_judgement()
			juice.trigger_miss_feedback()
			if haggle_val > 0.18:
				npc_mood_label.text = "Bingung ?"
				npc_shape.set_mood("bingung")


func _on_npc_rejected(reject_line: String, next_bpm: float) -> void:
	npc_shape.trigger_rejection_drama()
	juice.trigger_miss_feedback()
	npc_mood_label.text = "MENOLAK!"
	npc_speech_label.text = reject_line
	judgement_icon.visible = false
	judgement_label.text = "NPC MENOLAK! BABAK TERAKHIR (%d BPM)" % int(next_bpm)
	judgement_label.add_theme_color_override("font_color", Color("#FF6B6B"))
	_update_hud(manager.haggle, manager.hearts)


func _on_last_stand_started(total_rounds: int, next_bpm: float) -> void:
	backdrop.last_stand_fx = true
	round_label.text = "LAST 1/%d  (%d BPM)" % [total_rounds, int(next_bpm)]
	judgement_icon.visible = false
	judgement_label.text = "TAWARAN TERAKHIR!"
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
		npc_mood_label.text = "SIAP!"
		npc_shape.set_mood("setuju")
		result_reward_wrap.visible = false
		result_title.text = "TUTORIAL SELESAI!"
		result_title.add_theme_color_override("font_color", COL_ORANGE)
		result_body.text = "Kamu sudah menguasai irama vokal & BAR NEGO!\nSekarang saatnya menaklukkan 4 pedagang di Pasar Purba."
		result_primary_btn.text = "MULAI PETUALANGAN"
		result_primary_btn.pressed.connect(func(): _switch_screen(Screen.MARKETPLACE))
		result_secondary_btn.visible = true
		result_secondary_btn.text = "Kembali ke Menu"
		result_secondary_btn.pressed.connect(func(): _switch_screen(Screen.TITLE))
		return

	if won:
		npc_mood_label.text = "DEAL!"
		npc_shape.set_mood("setuju")
		npc_shape.trigger_deal_spark()
		var outcome := state.complete_npc(last_npc_played)
		_last_won_is_ending = bool(outcome["is_ending"])
		var rew_id := String(outcome["reward_item"])
		result_title.text = "DEAL CEPAT!" if quick_deal else "BARTER BERHASIL!"
		result_title.add_theme_color_override("font_color", COL_ORANGE)

		result_reward_wrap.visible = true
		result_reward_box.set_item(state.get_item_texture(rew_id), state.get_item_color(rew_id), true)
		result_reward_name.text = state.get_item_name(rew_id)

		var new_s := String(outcome["unlocked_sound"])
		if new_s != "":
			result_body.text = "Suara Baru Terbuka: [%s] \"%s\"" % [new_s, state.get_sound_vowel(new_s)]
		elif bool(outcome.get("was_replay", false)):
			result_body.text = "Latihan ulang berhasil! Progres tetap aman."
		else:
			result_body.text = "Barter selesai!"

		result_primary_btn.text = "LIHAT ENDING" if _last_won_is_ending else "Lanjut ke Pasar"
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
		result_title.text = "NEGOSIASI GAGAL"
		result_title.add_theme_color_override("font_color", Color("#C93B3B"))
		result_body.text = "Kesabaran pedagang habis!\nTekan [R] untuk langsung mengulang."

		result_primary_btn.text = "Ulang Instan (R)"
		result_primary_btn.pressed.connect(func(): _start_negotiation(last_npc_played, last_risky_played))
		result_secondary_btn.visible = true
		result_secondary_btn.text = "Kembali ke Pasar"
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
					"TUTORIAL LANGSUNG  •  TAHAP 3 / 6",
					"Mantap! Lanjutkan 2 Ketukan [A] Lagi!",
					"Tekan [A] tepat saat 2 lingkaran berikutnya menyentuh zona kuning/hijau.",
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
					"TUTORIAL LANGSUNG  •  TAHAP 6 / 6",
					"Sempurna! Selesaikan 1 Not Terakhir!",
					"Tekan [A] untuk menuntaskan tutorial ini!",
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
