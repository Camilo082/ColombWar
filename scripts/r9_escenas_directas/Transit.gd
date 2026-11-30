extends Node
## Links distinct, intact areas without a visible seam or an invented ramp.
@export var room_stride: float = 8000.0
@export var entries: PackedVector2Array
@export var exits: PackedVector2Array
@export var district_names: PackedStringArray
@export var checkpoint_names: PackedStringArray
var busy := false
var stage: Node
var shade: ColorRect
var title: Label

func _ready() -> void:
	stage = get_parent()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	shade = ColorRect.new()
	shade.color = Color(0.035, 0.04, 0.055, 0.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title = Label.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#f4d59b"))
	title.modulate.a = 0.0
	layer.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_configure_crew.call_deferred()

func _configure_crew() -> void:
	for member in stage.get("crew"):
		if is_instance_valid(member) and member is CharacterBody2D:
			member.floor_max_angle = deg_to_rad(67.0)
			member.floor_snap_length = 9.0

func _physics_process(_delta: float) -> void:
	if busy or not stage.is_node_ready() or bool(stage.get("completed")) or (LanSession.playing and not LanSession.is_host()):
		return
	var members: Array = stage.get("crew")
	var leader: Node2D
	for member in members:
		if is_instance_valid(member) and float(member.get("health")) > 0.0:
			leader = member
			break
	if not is_instance_valid(leader) or entries.size() < 2:
		return
	var current := clampi(floori(leader.global_position.x / room_stride), 0, entries.size() - 1)
	if current >= entries.size() - 1:
		return
	var exit_position := exits[current]
	if leader.global_position.x < exit_position.x - 42.0 or absf(leader.global_position.y - exit_position.y) > 96.0:
		return
	for member in members:
		if is_instance_valid(member) and float(member.get("health")) > 0.0:
			if absf(member.global_position.x - exit_position.x) > 290.0 or absf(member.global_position.y - exit_position.y) > 180.0:
				return
	_transfer(current + 1, members)

func _transfer(index: int, members: Array) -> void:
	busy = true
	title.text = district_names[index]
	var fade := create_tween().set_parallel(true)
	fade.tween_property(shade, "color:a", 1.0, 0.18)
	fade.tween_property(title, "modulate:a", 1.0, 0.18)
	await fade.finished
	if not is_instance_valid(stage):
		return
	var marker := stage.get_node_or_null(NodePath(checkpoint_names[index])) as Marker2D
	for i in range(members.size()):
		var member = members[i]
		if is_instance_valid(member) and float(member.get("health")) > 0.0:
			member.global_position = entries[index] + Vector2(i * 24.0, 0.0)
			member.velocity = Vector2.ZERO
			if marker != null:
				member.respawn_point = marker
	stage.get_node("LevelCamera").call("_snap_to_target")
	stage.call("save_checkpoint")
	var open := create_tween().set_parallel(true)
	open.tween_property(shade, "color:a", 0.0, 0.30)
	open.tween_property(title, "modulate:a", 0.0, 0.30)
	await open.finished
	busy = false
