class_name JuiceController
extends Node

var stage_root: Control
var npc_visual: Control
var player_visual: Control
var red_flash: ColorRect

var _shake_time: float = 0.0
var _shake_intensity: float = 9.0
var _stage_base_pos: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func bind_targets(stage: Control, npc_node: Control, player_node: Control, flash_rect: ColorRect) -> void:
	stage_root = stage
	npc_visual = npc_node
	player_visual = player_node
	red_flash = flash_rect
	if stage_root:
		_stage_base_pos = stage_root.position


func _process(delta: float) -> void:
	if _shake_time > 0.0 and stage_root:
		_shake_time = maxf(_shake_time - delta, 0.0)
		var factor := _shake_time / 0.10
		stage_root.position = _stage_base_pos + Vector2(
			_rng.randf_range(-_shake_intensity, _shake_intensity) * factor,
			_rng.randf_range(-_shake_intensity, _shake_intensity) * factor
		)
		if _shake_time <= 0.0:
			stage_root.position = _stage_base_pos


func pulse_beat() -> void:
	_bounce_node(npc_visual)
	_bounce_node(player_visual)


func _bounce_node(node: Control) -> void:
	if node == null:
		return
	node.pivot_offset = node.size * 0.5
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector2(0.96, 1.08), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func vocal_tilt(is_npc: bool) -> void:
	var node := npc_visual if is_npc else player_visual
	if node == null:
		return
	node.pivot_offset = node.size * 0.5
	var angle := deg_to_rad(-6.0 if is_npc else 6.0)
	var tw := create_tween()
	tw.tween_property(node, "rotation", angle, 0.05).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "rotation", 0.0, 0.14).set_trans(Tween.TRANS_SINE)


func trigger_miss_feedback() -> void:
	_shake_time = 0.10
	if red_flash:
		red_flash.color = Color(0.9, 0.15, 0.12, 0.34)
		var tw := create_tween()
		tw.tween_property(red_flash, "color:a", 0.0, 0.18)
	if npc_visual:
		npc_visual.pivot_offset = npc_visual.size * 0.5
		var tw2 := create_tween()
		tw2.tween_property(npc_visual, "rotation", deg_to_rad(8.0), 0.05)
		tw2.tween_property(npc_visual, "rotation", deg_to_rad(-8.0), 0.07)
		tw2.tween_property(npc_visual, "rotation", 0.0, 0.07)


func trigger_perfect_feedback() -> void:
	if player_visual:
		player_visual.pivot_offset = player_visual.size * 0.5
		var tw := create_tween()
		tw.tween_property(player_visual, "scale", Vector2(1.12, 1.12), 0.06)
		tw.tween_property(player_visual, "scale", Vector2.ONE, 0.14)
