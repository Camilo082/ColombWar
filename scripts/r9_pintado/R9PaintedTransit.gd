extends Node
## Transfers the existing crew within the same campaign scene; no change to Player or combat.
@export var entries: PackedVector2Array
@export var exits: PackedVector2Array
@export var room_stride: float = 5000.0
@export var district_names: PackedStringArray
@export var arena_patrol_limit := 0.0
var busy := false
var shade: ColorRect
var notice: Label
var stage: Node
func _ready() -> void:
	stage = get_parent()
	_configure_terrain.call_deferred()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	shade = ColorRect.new()
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.04, 0.04, 0.06, 0.0)
	notice = Label.new()
	layer.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override(&"font_size", 22)
	notice.modulate.a = 0.0

func _configure_terrain() -> void:
	# The illustration's stair flights include ramps steeper than the default floor angle.
	for member in stage.crew:
		member.floor_max_angle = deg_to_rad(63.0)
		member.floor_snap_length = 8.0
	if arena_patrol_limit > 0.0 and is_instance_valid(stage.finish_enemy):
		stage.finish_enemy.patrol_radius = arena_patrol_limit

func _physics_process(_delta: float) -> void:
	if busy or not stage.is_node_ready() or bool(stage.get("completed")) or (LanSession.playing and not LanSession.is_host()):
		return
	var members: Array = stage.get("crew")
	if members.is_empty():
		return
	var leader: Node2D = members[0] as Node2D
	if not is_instance_valid(leader) or float(leader.get("health")) <= 0.0:
		return
	var room := clampi(floori(leader.global_position.x / room_stride), 0, entries.size() - 1)
	if room >= entries.size() - 1:
		return
	var exit := exits[room]
	if leader.global_position.x < exit.x - 42.0 or absf(leader.global_position.y - exit.y) > 115.0:
		return
	for member in members:
		if is_instance_valid(member) and float(member.get("health")) > 0.0 and (absf(member.global_position.x - exit.x) > 280.0 or absf(member.global_position.y - exit.y) > 185.0):
			return
	_transfer(room + 1, members)
func _transfer(index: int, members: Array) -> void:
	busy = true
	notice.text = district_names[index]
	var fade := create_tween().set_parallel(true)
	fade.tween_property(shade, "color:a", 1.0, 0.22)
	fade.tween_property(notice, "modulate:a", 1.0, 0.22)
	await fade.finished
	if not is_instance_valid(stage):
		return
	var checkpoint := stage.get_node_or_null("R9Checkpoint%d/SpawnPoint" % (index * 2 - 1)) as Marker2D
	for i in range(members.size()):
		var member = members[i]
		if is_instance_valid(member) and float(member.get("health")) > 0.0:
			member.global_position = entries[index] + Vector2(i * 24.0, 0)
			member.velocity = Vector2.ZERO
			if checkpoint != null:
				member.respawn_point = checkpoint
	var camera := stage.get_node("LevelCamera")
	camera.call(&"snap_to_target")
	stage.call(&"save_checkpoint")
	var reveal := create_tween().set_parallel(true)
	reveal.tween_property(shade, "color:a", 0.0, 0.3)
	reveal.tween_property(notice, "modulate:a", 0.0, 0.3)
	await reveal.finished
	busy = false
