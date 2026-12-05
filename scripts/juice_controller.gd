class_name JuiceController
extends Node

var stage_root: Control
var hud_root: Control
var npc_visual: Control
var player_visual: Control
var red_flash: ColorRect

var _shake_time: float = 0.0
var _shake_intensity: float = 9.0
var _stage_base_pos: Vector2 = Vector2.ZERO
var _hud_base_pos: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func bind_targets(stage: Control, npc_node: Control, player_node: Control, flash_rect: ColorRect, hud_node: Control = null) -> void:
	stage_root = stage
	hud_root = hud_node
	npc_visual = npc_node
	player_visual = player_node
	red_flash = flash_rect
	if stage_root:
		_stage_base_pos = stage_root.position
	if hud_root:
		_hud_base_pos = hud_root.position


func _process(delta: float) -> void:
	if _shake_time > 0.0 and stage_root:
		_shake_time = maxf(_shake_time - delta, 0.0)
		var factor := _shake_time / 0.10
		var j_off := Vector2(
			_rng.randf_range(-_shake_intensity, _shake_intensity) * factor,
			_rng.randf_range(-_shake_intensity, _shake_intensity) * factor
		)
		stage_root.position = _stage_base_pos + j_off
		if hud_root:
			hud_root.position = _hud_base_pos + j_off * 0.55
		if _shake_time <= 0.0:
			stage_root.position = _stage_base_pos
			if hud_root:
				hud_root.position = _hud_base_pos


func pulse_beat() -> void:
	_bounce_node(npc_visual)
	_bounce_node(player_visual)


func _bounce_node(node: Control) -> void:
	if node == null:
		return
	node.pivot_offset = node.size * 0.5
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector2(0.99, 1.022), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func vocal_tilt(is_npc: bool, sound_key: String = "A") -> void:
	var node := npc_visual if is_npc else player_visual
	if node == null:
		return
	node.pivot_offset = node.size * 0.5
	var target_rot := 0.0
	var target_scale := Vector2.ONE
	var side := 1.0 if not is_npc else -1.0
	match sound_key:
		"A":
			target_rot = deg_to_rad(-2.6)
			target_scale = Vector2(1.024, 0.982)
		"S":
			target_scale = Vector2(1.032, 0.968)
		"D":
			target_scale = Vector2(0.974, 1.034)
		"F":
			target_rot = deg_to_rad(2.6 * side)
			target_scale = Vector2(1.022, 0.986)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "rotation", target_rot, 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", target_scale, 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(node, "rotation", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)


func hud_bop(amount: float = 0.005) -> void:
	if hud_root == null:
		return
	hud_root.pivot_offset = hud_root.size * 0.5
	hud_root.scale = Vector2(1.0 + amount, 1.0 + amount)
	var tw := create_tween()
	tw.tween_property(hud_root, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func trigger_miss_feedback() -> void:
	_shake_time = 0.08
	if red_flash:
		red_flash.color = Color(0.9, 0.15, 0.12, 0.34)
		var tw := create_tween()
		tw.tween_property(red_flash, "color:a", 0.0, 0.18)
	if npc_visual:
		npc_visual.pivot_offset = npc_visual.size * 0.5
		var tw2 := create_tween()
		tw2.tween_property(npc_visual, "rotation", deg_to_rad(5.0), 0.05)
		tw2.tween_property(npc_visual, "rotation", deg_to_rad(-5.0), 0.07)
		tw2.tween_property(npc_visual, "rotation", 0.0, 0.07)


func trigger_perfect_feedback() -> void:
	if player_visual:
		player_visual.pivot_offset = player_visual.size * 0.5
		var tw := create_tween()
		tw.tween_property(player_visual, "scale", Vector2(1.04, 1.04), 0.06)
		tw.tween_property(player_visual, "scale", Vector2.ONE, 0.14)
