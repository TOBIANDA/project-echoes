class_name TutorialSpotlight
extends Control

signal continue_pressed
signal skip_pressed

var highlight_rect: Rect2 = Rect2()
var banner_only: bool = false
var _pulse: float = 0.0

var card: PanelContainer
var step_lbl: Label
var title_lbl: Label
var body_lbl: Label
var action_btn: Button
var skip_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	card = PanelContainer.new()
	card.size = Vector2(460, 190)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#F6EFE2")
	sb.border_color = Color("#DF6B35")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	# Top row: Coach Title + SKIP button (no "INTERACTIVE TUTORIAL" prefix)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vbox.add_child(top_row)

	title_lbl = Label.new()
	title_lbl.custom_minimum_size = Vector2(326, 0)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color("#694B33"))
	top_row.add_child(title_lbl)

	skip_btn = Button.new()
	skip_btn.text = "SKIP"
	skip_btn.custom_minimum_size = Vector2(78, 28)
	skip_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	skip_btn.add_theme_font_size_override("font_size", 12)
	var sk := StyleBoxFlat.new()
	sk.bg_color = Color("#8E5A4B")
	sk.set_corner_radius_all(8)
	skip_btn.add_theme_stylebox_override("normal", sk)
	skip_btn.add_theme_color_override("font_color", Color.WHITE)
	skip_btn.pressed.connect(func(): skip_pressed.emit())
	top_row.add_child(skip_btn)

	body_lbl = Label.new()
	body_lbl.custom_minimum_size = Vector2(416, 0)
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 16)
	body_lbl.add_theme_color_override("font_color", Color("#3B281E"))
	vbox.add_child(body_lbl)

	# Bottom row: NEXT button on left (when visible) + STEP X / 6 pinned at bottom-right
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bot_row)

	action_btn = Button.new()
	action_btn.text = "NEXT ▶"
	action_btn.custom_minimum_size = Vector2(180, 40)
	action_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	action_btn.add_theme_font_size_override("font_size", 16)
	var ab := StyleBoxFlat.new()
	ab.bg_color = Color("#DF6B35")
	ab.border_color = Color("#694B33")
	ab.set_border_width_all(2)
	ab.set_corner_radius_all(10)
	action_btn.add_theme_stylebox_override("normal", ab)
	action_btn.add_theme_color_override("font_color", Color.WHITE)
	action_btn.pressed.connect(func(): continue_pressed.emit())
	bot_row.add_child(action_btn)

	step_lbl = Label.new()
	step_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	step_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	step_lbl.add_theme_font_size_override("font_size", 13)
	step_lbl.add_theme_color_override("font_color", Color("#2F5D62"))
	bot_row.add_child(step_lbl)


func show_coach(
	step_tag: String,
	title_text: String,
	body_text: String,
	spot_rect: Rect2,
	card_pos: Vector2,
	button_text: String = "NEXT ▶",
	wait_for_key: bool = false,
	is_banner_only: bool = false
) -> void:
	highlight_rect = spot_rect
	banner_only = is_banner_only
	var clean_step := step_tag.replace("INTERACTIVE TUTORIAL  •  ", "").strip_edges()
	step_lbl.text = clean_step
	title_lbl.text = title_text
	body_lbl.text = body_text
	card.position = card_pos
	card.custom_minimum_size = Vector2(460, 0)
	card.size = Vector2(460, 0)
	action_btn.visible = (not wait_for_key and not is_banner_only)
	action_btn.text = button_text
	mouse_filter = Control.MOUSE_FILTER_IGNORE if (wait_for_key or is_banner_only) else Control.MOUSE_FILTER_STOP
	visible = true
	card.reset_size()
	queue_redraw()


func hide_coach() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible:
		_pulse += delta * 5.0
		queue_redraw()


func _draw() -> void:
	if not visible or banner_only:
		return

	var vp := get_viewport_rect().size
	var w := vp.x
	var h := vp.y
	var dim := Color(0.06, 0.09, 0.11, 0.74)

	if highlight_rect.size.x <= 1.0 or highlight_rect.size.y <= 1.0:
		draw_rect(Rect2(0, 0, w, h), dim, true)
		return

	var r := highlight_rect
	# 4-quadrant cutout around the spotlighted UI area
	draw_rect(Rect2(0, 0, w, maxf(r.position.y, 0.0)), dim, true)
	draw_rect(Rect2(0, r.end.y, w, maxf(h - r.end.y, 0.0)), dim, true)
	draw_rect(Rect2(0, r.position.y, maxf(r.position.x, 0.0), r.size.y), dim, true)
	draw_rect(Rect2(r.end.x, r.position.y, maxf(w - r.end.x, 0.0), r.size.y), dim, true)

	# Pulsing golden spotlight frame
	var glow := 0.65 + 0.35 * sin(_pulse)
	var expand := 3.0 + 3.0 * (0.5 + 0.5 * sin(_pulse))
	var outer := Rect2(r.position - Vector2(expand, expand), r.size + Vector2(expand * 2.0, expand * 2.0))
	draw_rect(r, Color(1.0, 0.88, 0.35, 0.95), false, 3.5)
	draw_rect(outer, Color(1.0, 0.88, 0.35, glow * 0.55), false, 2.5)
