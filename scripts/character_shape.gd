class_name CharacterShape
extends Control

const NPC_SPRITES := {
	"elder_trader": {
		"normal": "res://assets/drive/ASSET/NPC/SCAVENGER/WajahNormal.png",
		"bingung": "res://assets/drive/ASSET/NPC/SCAVENGER/CONTOHbingung.png",
		"gasetuju": "res://assets/drive/ASSET/NPC/SCAVENGER/CONTOHgaSetuju.png",
		"setuju": "res://assets/drive/ASSET/NPC/SCAVENGER/CONTOHsetuju.png",
		"crop_center": false,
	},
	"farmer": {
		"normal": "res://assets/drive/ASSET/NPC/FARMER/wajahNormal.png",
		"bingung": "res://assets/drive/ASSET/NPC/FARMER/CONTOHbingung.png",
		"gasetuju": "res://assets/drive/ASSET/NPC/FARMER/CONTOHgaSetuju.png",
		"setuju": "res://assets/drive/ASSET/NPC/FARMER/CONTOHsetuju.png",
		"crop_center": true,
		"scale_boost": 1.121,
	},
	"blacksmith": {
		"normal": "res://assets/drive/ASSET/NPC/BLACKSMITH/wajahNormal.png",
		"bingung": "res://assets/drive/ASSET/NPC/BLACKSMITH/contohBingung.png",
		"gasetuju": "res://assets/drive/ASSET/NPC/BLACKSMITH/contohGaSetuju.png",
		"setuju": "res://assets/drive/ASSET/NPC/BLACKSMITH/contohSetuju.png",
		"crop_center": false,
	},
	"tribal_leader": {
		"normal": "res://assets/drive/ASSET/NPC/LEADER/wajahNormal.png",
		"bingung": "res://assets/drive/ASSET/NPC/LEADER/wajahBingung.png",
		"gasetuju": "res://assets/drive/ASSET/NPC/LEADER/wajahGasetuju.png",
		"setuju": "res://assets/drive/ASSET/NPC/LEADER/wajahSetuju.png",
		"crop_center": false,
		"src_rect": Rect2(82.0, 0.0, 1348.0, 1080.0),
		"scale_boost": 1.28,
	},
}

var character_id: String = "player"
var accent_color: Color = Color("#C85A32")
var display_label: String = ""
var is_completed: bool = false
var is_selected: bool = false
var dimmed: bool = false
var is_locked_silhouette: bool = false
var mood: String = "normal" # normal | bingung | gasetuju | setuju

var sweat_intensity: float = 0.0
var confuse_timer: float = 0.0
var deal_timer: float = 0.0
var reject_drama_timer: float = 0.0
var enable_card_fx: bool = true

var _idle_time: float = 0.0
var _slide_offset_x: float = 0.0
var _pose_timer: float = 0.0
var _pose_duration: float = 0.26
var _pose_rot: float = 0.0
var _pose_offset: Vector2 = Vector2.ZERO
var _pose_scale: Vector2 = Vector2.ONE
var _afterimages: Array[Dictionary] = []
var _last_pose_ms: int = 0
var _textures: Dictionary = {}
var _crop_center: bool = false
var _src_rect: Rect2 = Rect2()
var _scale_boost: float = 1.0
static var _smoke_tex: Texture2D = null


static func _ensure_smoke_tex() -> void:
	if _smoke_tex != null:
		return
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.36), Color(1.0, 1.0, 1.0, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.width = 96
	gtex.height = 96
	_smoke_tex = gtex


func setup(id: String, color: Color, label_text: String = "") -> void:
	character_id = id
	accent_color = color
	display_label = label_text
	mood = "normal"
	_textures.clear()
	_crop_center = false
	_src_rect = Rect2()
	_scale_boost = 1.0

	if NPC_SPRITES.has(id):
		var cfg: Dictionary = NPC_SPRITES[id]
		_crop_center = bool(cfg.get("crop_center", false))
		_src_rect = cfg.get("src_rect", Rect2())
		_scale_boost = float(cfg.get("scale_boost", 1.0))
		for key in ["normal", "bingung", "gasetuju", "setuju"]:
			var p := String(cfg.get(key, ""))
			if p != "" and ResourceLoader.exists(p):
				_textures[key] = load(p) as Texture2D
	queue_redraw()


func trigger_slide(direction: int) -> void:
	# direction: +1 when going next (slides in from right), -1 when going prev (slides in from left)
	_slide_offset_x = float(direction) * 90.0
	queue_redraw()


func set_mood(new_mood: String) -> void:
	if mood != new_mood:
		mood = new_mood
		queue_redraw()


func trigger_vocal(_text: String, color: Color, sound_key: String = "A", hold_sec: float = 0.26, leave_afterimage: bool = true) -> void:
	_pose_duration = maxf(hold_sec, 0.22)
	_pose_timer = _pose_duration
	match sound_key:
		"A": # Left lean (Olive)
			_pose_rot = deg_to_rad(-4.2)
			_pose_offset = Vector2(-10.0, 1.0)
			_pose_scale = Vector2(1.028, 0.978)
		"S": # Down crouch (Slate Blue)
			_pose_rot = deg_to_rad(-1.0)
			_pose_offset = Vector2(0.0, 8.0)
			_pose_scale = Vector2(1.038, 0.962)
		"D": # Up stretch (Terracotta)
			_pose_rot = deg_to_rad(1.0)
			_pose_offset = Vector2(0.0, -9.0)
			_pose_scale = Vector2(0.968, 1.042)
		"F": # Right lean (Ochre Gold)
			_pose_rot = deg_to_rad(4.2)
			_pose_offset = Vector2(10.0, -1.0)
			_pose_scale = Vector2(1.024, 0.986)
		_:
			_pose_rot = deg_to_rad(-2.5)
			_pose_offset = Vector2(-6.0, 0.0)
			_pose_scale = Vector2(1.02, 0.985)

	var now := Time.get_ticks_msec()
	if leave_afterimage and (now - _last_pose_ms) < 900:
		_afterimages.append({
			"t": 0.24,
			"max_t": 0.24,
			"rot": _pose_rot * 1.15,
			"off": _pose_offset * 1.35,
			"scl": _pose_scale,
			"col": color,
		})
		if _afterimages.size() > 3:
			_afterimages.pop_front()
	_last_pose_ms = now
	queue_redraw()


func trigger_confused() -> void:
	set_mood("bingung")


func trigger_deal_spark() -> void:
	set_mood("setuju")


func trigger_rejection_drama() -> void:
	set_mood("gasetuju")
	reject_drama_timer = 2.4
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_idle_time += delta
	if _pose_timer > 0.0:
		_pose_timer = maxf(_pose_timer - delta, 0.0)
	for i in range(_afterimages.size() - 1, -1, -1):
		_afterimages[i]["t"] = float(_afterimages[i]["t"]) - delta
		if float(_afterimages[i]["t"]) <= 0.0:
			_afterimages.remove_at(i)
	if reject_drama_timer > 0.0:
		reject_drama_timer = maxf(reject_drama_timer - delta, 0.0)
	if absf(_slide_offset_x) > 0.4:
		_slide_offset_x = lerpf(_slide_offset_x, 0.0, clampf(delta * 11.0, 0.0, 1.0))
	else:
		_slide_offset_x = 0.0
	queue_redraw()


func _get_active_texture() -> Texture2D:
	if _textures.is_empty():
		return null
	if _textures.has(mood) and _textures[mood] != null:
		return _textures[mood]
	return _textures.get("normal", null)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var cx := w * 0.5

	# Selection highlight frame + top downward arrow (Figma MARKETPLACE note)
	if is_selected:
		draw_rect(Rect2(4, 14, w - 8, h - 18), Color(0.95, 0.78, 0.35, 0.16), true)
		draw_rect(Rect2(4, 14, w - 8, h - 18), Color(0.95, 0.78, 0.35, 0.95), false, 3.0)
		draw_polygon(PackedVector2Array([
			Vector2(cx - 12.0, 0.0),
			Vector2(cx + 12.0, 0.0),
			Vector2(cx, 12.0)
		]), PackedColorArray([Color("#FFE066")]))

	var tex := _get_active_texture()
	var tint := Color.WHITE
	if is_locked_silhouette:
		tint = Color(0.02, 0.02, 0.02, 0.94)
	elif dimmed:
		tint = Color(0.42, 0.39, 0.37, 1.0)

	var top_pad := 18.0 if is_selected else 8.0
	var bot_pad := 26.0 if display_label != "" else 0.0

	if tex != null:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var src := Rect2(0, 0, tw, th)
		if _src_rect.size.x > 0.0 and _src_rect.size.y > 0.0 and _src_rect.end.x <= tw and _src_rect.end.y <= th:
			src = _src_rect
		elif _crop_center and tw > th * 1.15:
			var crop_w := th * 1.02
			src = Rect2((tw - crop_w) * 0.5, 0.0, crop_w, th)

		var avail_w := maxf(w - 16.0, 32.0)
		var avail_h := maxf(h - top_pad - bot_pad, 32.0)
		var drama_boost := 1.0
		var shake_x := 0.0
		if reject_drama_timer > 0.0:
			var intensity := clampf(reject_drama_timer / 2.4, 0.0, 1.0)
			drama_boost = 1.0 + 0.10 * intensity
			shake_x = sin(reject_drama_timer * 38.0) * 9.0 * intensity
			tint = tint.lerp(Color(1.0, 0.62, 0.56, 1.0), 0.45 * intensity)

		var scale_f := minf(avail_w / maxf(src.size.x, 1.0), avail_h / maxf(src.size.y, 1.0)) * _scale_boost * drama_boost
		var draw_w := src.size.x * scale_f
		var draw_h := src.size.y * scale_f

		# Subtle alive idle motion + FNF 4-Direction Singing Pose blend
		var breath := sin(_idle_time * 1.85)
		var sway := sin(_idle_time * 1.15)
		var pose_t := clampf(_pose_timer / maxf(_pose_duration, 0.01), 0.0, 1.0)
		var pose_ease := sin(pose_t * PI * 0.5) if pose_t > 0.0 else 0.0
		var idle_scale := Vector2(1.0 - 0.006 * breath, 1.0 + 0.015 * breath).lerp(_pose_scale, pose_ease)
		var idle_rot := lerpf(deg_to_rad(0.85 * sway), _pose_rot, pose_ease)
		var idle_bob_y := -2.5 * breath
		var pivot := Vector2(w * 0.5 + shake_x + _slide_offset_x, top_pad + avail_h) + _pose_offset * pose_ease

		# Soft eerie mist/smoke ONLY around Tribal Leader (Frog Boss) when unlocked
		if character_id == "tribal_leader" and not dimmed and not is_locked_silhouette:
			_ensure_smoke_tex()
			var boss_pulse := 0.5 + 0.5 * sin(_idle_time * 1.7)
			var local_cx := w * 0.5 + _slide_offset_x * 0.85
			var local_cy := top_pad + avail_h * 0.55
			var mist_r := minf(avail_w, avail_h) * 0.50

			# 1. Soft misty shadow cloud around Tribal Leader (lighter, not overly dark)
			draw_texture_rect(
				_smoke_tex,
				Rect2(local_cx - mist_r * 1.10, local_cy - mist_r * 1.00, mist_r * 2.2, mist_r * 2.1),
				false,
				Color(0.08, 0.13, 0.12, 0.28 + 0.06 * boss_pulse)
			)

			# 2. Rising soft grey-emerald smoke wisps behind Tribal Leader
			for i in range(10):
				var fi := float(i)
				var cyc := fposmod(_idle_time * (0.20 + fmod(fi * 0.041, 0.14)) + fi * 0.16, 1.0)
				var sx := w * (0.16 + 0.68 * fmod(fi * 0.31 + 0.08, 1.0)) + sin(_idle_time * 1.3 + fi * 2.1) * 18.0 + _slide_offset_x * 0.7
				var sy := top_pad + avail_h * (1.00 - cyc * 0.82)
				var fade := sin(cyc * PI)
				var sw := (120.0 + cyc * 90.0) * (0.85 + fmod(fi * 0.19, 0.38))
				var sh := sw * 0.68
				var scol := Color(0.14, 0.20, 0.19, 0.24 * fade) if (i % 3 != 0) else Color(0.26, 0.34, 0.29, 0.20 * fade)
				draw_texture_rect(_smoke_tex, Rect2(sx - sw * 0.5, sy - sh * 0.5, sw, sh), false, scol)

		var local_dst := Rect2(-draw_w * 0.5, -draw_h, draw_w, draw_h)

		# FNF Paper-Cutout Afterimage Ghost Trails during energetic vocal runs
		for gh in _afterimages:
			var gt := clampf(float(gh["t"]) / maxf(float(gh["max_t"]), 0.01), 0.0, 1.0)
			var g_col: Color = gh["col"]
			var g_piv := Vector2(w * 0.5 + shake_x + _slide_offset_x, top_pad + avail_h) + Vector2(gh["off"])
			draw_set_transform(g_piv, float(gh["rot"]), Vector2(gh["scl"]))
			draw_texture_rect_region(tex, local_dst, src, Color(g_col.r, g_col.g, g_col.b, 0.34 * gt))

		# 2.5D Paper Diorama Drop Shadow behind character cutout
		if not dimmed and not is_locked_silhouette:
			draw_set_transform(pivot + Vector2(8.0, 10.0 + idle_bob_y), idle_rot, idle_scale)
			draw_texture_rect_region(tex, local_dst, src, Color(0.08, 0.05, 0.04, 0.26))

		draw_set_transform(pivot + Vector2(0.0, idle_bob_y), idle_rot, idle_scale)
		draw_texture_rect_region(tex, local_dst, src, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 3. Foreground low-lying soft mist wisps & subtle embers curling across Tribal Leader's base
		if character_id == "tribal_leader" and not dimmed and not is_locked_silhouette:
			for k in range(6):
				var fk := float(k)
				var cyc2 := fposmod(_idle_time * (0.17 + fk * 0.025) + fk * 0.19, 1.0)
				var mx := w * (0.14 + 0.72 * fmod(fk * 0.23 + cyc2 * 0.35, 1.0)) + _slide_offset_x * 0.8
				var my := top_pad + avail_h * (0.96 - 0.10 * sin(cyc2 * PI))
				var mw := 155.0 + fk * 22.0
				var mh := 66.0
				draw_texture_rect(_smoke_tex, Rect2(mx - mw * 0.5, my - mh * 0.5, mw, mh), false, Color(0.16, 0.22, 0.20, 0.22 * sin(cyc2 * PI)))
			for g in range(6):
				var fg := float(g)
				var gcyc := fposmod(_idle_time * (0.16 + fg * 0.03) + fg * 0.27, 1.0)
				var gx := w * (0.18 + 0.64 * fmod(fg * 0.33 + 0.11, 1.0)) + sin(_idle_time * 1.6 + fg * 2.4) * 16.0
				var gy := top_pad + avail_h * (0.92 - gcyc * 0.78)
				var ga := sin(gcyc * PI) * 0.52
				draw_circle(Vector2(gx, gy), 3.4, Color(0.95, 0.78, 0.28, ga * 0.30))
				draw_circle(Vector2(gx, gy), 1.4, Color(1.0, 0.94, 0.68, ga))
	else:
		# Simple wireframe box placeholder for missing artist assets
		var box := Rect2(20.0, top_pad + 8.0, w - 40.0, h - top_pad - bot_pad - 12.0)
		var fill_col := Color("#D8CFC2") * tint
		var line_col := Color("#694B33") * tint
		draw_rect(box, fill_col, true)
		draw_rect(box, line_col, false, 2.0)
		draw_line(box.position, box.end, Color(line_col.r, line_col.g, line_col.b, 0.35), 1.5)
		draw_line(Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), Color(line_col.r, line_col.g, line_col.b, 0.35), 1.5)
		var ph_font := ThemeDB.fallback_font
		draw_string(ph_font, Vector2(box.position.x, box.position.y + box.size.y * 0.5 + 5.0), "PLACEHOLDER", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 14, line_col)

	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if display_label != "":
		var name_col := Color("#FFE066") if is_selected else (Color("#3B281E") if not dimmed else Color("#4A3E35"))
		draw_string(font, Vector2(0, h - 5), display_label, HORIZONTAL_ALIGNMENT_CENTER, w, 16, name_col)
