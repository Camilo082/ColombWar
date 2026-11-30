extends "res://scripts/LevelCamera.gd"

var base_zoom := 1.0


func _ready() -> void:
	super._ready()
	_snap_to_target()


func _reframe() -> void:
	var extent := get_viewport_rect().size
	base_zoom = maxf(extent.x / COMBAT_FRAME.x, extent.y / COMBAT_FRAME.y)
	zoom = Vector2.ONE * base_zoom
	follow_position = _clamp_center(global_position)
	global_position = follow_position.round()
	force_update_scroll()


func _physics_process(delta: float) -> void:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var speed: float = 0.0
	var alive: int = 0
	for member in crew:
		if is_instance_valid(member) and float(member.get("health")) > 0:
			low = low.min(member.global_position)
			high = high.max(member.global_position)
			if member is CharacterBody2D:
				speed += (member as CharacterBody2D).velocity.x
			alive += 1
	if alive == 0:
		return
	var span := high - low
	var extent := get_viewport_rect().size
	var target_zoom := base_zoom
	if alive > 1:
		target_zoom = clampf(minf(extent.x / (span.x + 240.0), extent.y / (span.y + 200.0)), base_zoom * 0.55, base_zoom)
	var zoom_rate := 16.0 if target_zoom < zoom.x else 5.0
	zoom = zoom.lerp(Vector2.ONE * target_zoom, 1.0 - exp(-zoom_rate * delta))
	look_offset = lerpf(look_offset, clampf(speed / float(alive) / 260.0, -1.0, 1.0) * 52.0, 1.0 - exp(-5.0 * delta))
	var desired := _clamp_center((low + high) * 0.5 + Vector2(look_offset, -125.0))
	var diff := desired - follow_position
	if absf(diff.x) > 42.0:
		follow_position.x += (diff.x - signf(diff.x) * 42.0) * (1.0 - exp(-10.0 * delta))
	if absf(diff.y) > 58.0:
		follow_position.y += (diff.y - signf(diff.y) * 58.0) * (1.0 - exp(-5.0 * delta))
	follow_position = _clamp_center(follow_position)
	shake_left = maxf(0.0, shake_left - delta)
	var shake := Vector2.ZERO
	if shake_enabled and Campaign.camera_shake and shake_left > 0.0:
		var phase := (shake_duration - shake_left) * 88.0
		shake = Vector2(sin(phase), sin(phase * 0.72) * 0.55) * shake_strength * (shake_left / shake_duration)
	global_position = _clamp_center(follow_position + shake).round()


func _snap_to_target() -> void:
	look_offset = 0.0
	shake_left = 0.0
	if not is_instance_valid(target):
		return
	if crew.size() > 1:
		# A single respawn should not move a camera already showing another player.
		var extent := get_viewport_rect().size / zoom
		var view := Rect2(get_screen_center_position() - extent * 0.5, extent)
		for member in crew:
			if is_instance_valid(member) and member.health > 0 and view.has_point(member.global_position):
				return
	follow_position = _clamp_center(_crew_center() - Vector2(0.0, 125.0))
	global_position = follow_position.round()
	force_update_scroll()
