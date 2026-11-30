extends "res://scripts/LevelCamera.gd"
## The camera never displays two unrelated paintings at once.
@export var room_stride: float = 8000.0
@export var room_rects: Array[Rect2] = []
var active_room: int = -1
var base_zoom: float = 1.0
var transition_layer: CanvasLayer
var shade: ColorRect
var reveal: Tween

func _ready() -> void:
	if is_instance_valid(target) and not room_rects.is_empty():
		_set_room(_room_at(target.global_position.x))
	position_smoothing_enabled = false
	super()
	transition_layer = CanvasLayer.new()
	transition_layer.layer = 101
	add_child(transition_layer)
	shade = ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.035, 0.04, 0.055, 0.0)
	transition_layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_snap_to_target()

func _room_at(x: float) -> int:
	return clampi(floori(x / room_stride), 0, maxi(0, room_rects.size() - 1))

func _leader() -> Node2D:
	if is_instance_valid(target) and float(target.get("health")) > 0.0:
		return target
	for member in crew:
		if is_instance_valid(member) and float(member.get("health")) > 0.0:
			return member
	return target

func _set_room(index: int) -> void:
	if room_rects.is_empty():
		return
	active_room = clampi(index, 0, room_rects.size() - 1)
	var bounds: Rect2 = room_rects[active_room]
	limit_left = ceili(bounds.position.x)
	limit_top = ceili(bounds.position.y)
	limit_right = floori(bounds.end.x)
	limit_bottom = floori(bounds.end.y)

func _fit_zoom() -> float:
	var viewport_size := get_viewport_rect().size
	var world_size := Vector2(maxi(1, limit_right - limit_left), maxi(1, limit_bottom - limit_top))
	return maxf(viewport_size.x / world_size.x, viewport_size.y / world_size.y)

func _reframe() -> void:
	var extent := get_viewport_rect().size
	base_zoom = maxf(extent.x / COMBAT_FRAME.x, extent.y / COMBAT_FRAME.y)
	zoom = Vector2.ONE * maxf(base_zoom, _fit_zoom())
	follow_position = _clamp_center(global_position)
	global_position = follow_position.round()
	force_update_scroll()

func _snap_to_target() -> void:
	var leader := _leader()
	if not is_instance_valid(leader) or room_rects.is_empty():
		return
	var next := _room_at(leader.global_position.x)
	var changed := next != active_room
	_set_room(next)
	_reframe()
	look_offset = 0.0
	shake_left = 0.0
	follow_position = _clamp_center(leader.global_position + Vector2(45.0, -120.0))
	global_position = follow_position.round()
	force_update_scroll()
	# Remote players do not run the host's transition controller. Mask the network teleport.
	if changed and is_instance_valid(shade) and LanSession.playing and not LanSession.is_host():
		if reveal != null:
			reveal.kill()
		shade.color.a = 1.0
		reveal = create_tween()
		reveal.tween_property(shade, "color:a", 0.0, 0.28)

func _physics_process(delta: float) -> void:
	var leader := _leader()
	if not is_instance_valid(leader) or room_rects.is_empty():
		return
	if _room_at(leader.global_position.x) != active_room:
		_snap_to_target()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var speed: float = 0.0
	var count: int = 0
	for member in crew:
		if not is_instance_valid(member) or float(member.get("health")) <= 0.0 or _room_at(member.global_position.x) != active_room:
			continue
		low = low.min(member.global_position)
		high = high.max(member.global_position)
		if member is CharacterBody2D:
			speed += (member as CharacterBody2D).velocity.x
		count += 1
	if count == 0:
		return
	var span := high - low
	var extent := get_viewport_rect().size
	var desired_zoom := base_zoom
	if count > 1:
		desired_zoom = clampf(minf(extent.x / (span.x + 240.0), extent.y / (span.y + 200.0)), base_zoom * 0.66, base_zoom)
	desired_zoom = maxf(desired_zoom, _fit_zoom())
	zoom = zoom.lerp(Vector2.ONE * desired_zoom, 1.0 - exp(-6.0 * delta))
	look_offset = lerpf(look_offset, clampf(speed / (260.0 * count), -1.0, 1.0) * 60.0, 1.0 - exp(-5.0 * delta))
	var desired := _clamp_center((low + high) * 0.5 + Vector2(look_offset, -120.0))
	var diff := desired - follow_position
	if absf(diff.x) > 30.0:
		follow_position.x += (diff.x - signf(diff.x) * 30.0) * (1.0 - exp(-10.0 * delta))
	if absf(diff.y) > 75.0:
		follow_position.y += (diff.y - signf(diff.y) * 75.0) * (1.0 - exp(-5.0 * delta))
	follow_position = _clamp_center(follow_position)
	shake_left = maxf(0.0, shake_left - delta)
	var shake := Vector2.ZERO
	if shake_enabled and Campaign.camera_shake and shake_left > 0.0:
		var phase := (shake_duration - shake_left) * 88.0
		shake = Vector2(sin(phase), sin(phase * 0.72) * 0.55) * shake_strength * (shake_left / shake_duration)
	global_position = _clamp_center(follow_position + shake).round()
