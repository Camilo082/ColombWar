extends Camera2D

const Player = preload("res://scripts/Player.gd")

@export var target: Node2D
@export var horizontal_follow: float = 16.0
@export var vertical_follow: float = 7.0
@export var look_ahead: float = 48.0
@export var vertical_travel: float = 20.0
@export var shake_enabled: bool = true
@export_range(0.0, 10.0, 0.5) var shake_strength: float = 2.0
@export_range(0.05, 0.50, 0.01) var shake_duration: float = 0.13

const COMBAT_FRAME := Vector2(960, 540)

var scene_zoom := Vector2.ONE
var duel_framing := false
var coffee_framing := false
var follow_position: Vector2
var baseline: Vector2
var look_offset: float = 0.0
var shake_left: float = 0.0
var crew: Array[Node2D] = []


func _ready() -> void:
	scene_zoom = zoom
	_reframe()
	get_viewport().size_changed.connect(_reframe)
	baseline = global_position - target.global_position
	follow_position = _clamp_center(global_position)
	track(target)


func _reframe() -> void:
	var extent := get_viewport_rect().size
	# Expand the UI, but cap the world visible along either axis.
	var aspect_scale := maxf(extent.x / COMBAT_FRAME.x, extent.y / COMBAT_FRAME.y)
	zoom = scene_zoom * maxf(1.0, aspect_scale)
	if not duel_framing and not coffee_framing:
		zoom *= 1.06
	follow_position = _clamp_center(global_position)
	global_position = follow_position.round()
	force_update_scroll()

func track(member: Node2D) -> void:
	crew.append(member)
	member.connect(&"damaged", _on_damage)
	member.connect(&"repositioned", _snap_to_target)


func _physics_process(delta: float) -> void:
	if coffee_framing:
		_frame_coffee(delta)
	elif duel_framing:
		var min_x := INF
		var max_x := -INF
		for member in crew:
			if member.health > 0:
				min_x = minf(min_x, member.position.x)
				max_x = maxf(max_x, member.position.x)
		var extent := get_viewport_rect().size
		var span := max_x - min_x if min_x != INF else 0.0
		var target_zoom := minf(extent.y / 415.0, extent.x / maxf(745.0, span + 150.0))
		zoom = zoom.lerp(Vector2.ONE * target_zoom, 1.0 - exp(-9.0 * delta))
	var speed_ratio := 0.0
	var alive := 0
	for member in crew:
		if member.health > 0:
			speed_ratio += member.velocity.x / maxf(1.0, member.move_speed)
			alive += 1
	speed_ratio /= maxi(1, alive)
	var horizontal_weight := 1.0 - exp(-horizontal_follow * delta)
	look_offset = lerpf(look_offset, clampf(speed_ratio, -1.0, 1.0) * look_ahead, horizontal_weight)
	var crew_center := _crew_center()
	var desired := crew_center + Vector2(baseline.x + look_offset, baseline.y)
	if duel_framing:
		desired.x = crew_center.x
	if coffee_framing:
		desired = crew_center - Vector2(0, 30.0 + 32.0 / zoom.y)
	else:
		var bottom_center := float(limit_bottom) - get_viewport_rect().size.y / (2.0 * zoom.y)
		desired.y = clampf(desired.y, bottom_center - vertical_travel, bottom_center)
		if not duel_framing and get_parent().has_node("R9Entrada"):
			# The connector reaches the original floor at x=0. Blend the vertical
			# framing before it ends so it also stays continuous for split crews.
			var entrance_weight := 1.0 - smoothstep(-280.0, 40.0, crew_center.x)
			desired.y = lerpf(desired.y, crew_center.y - 110.0, entrance_weight)
	desired = _clamp_center(desired)
	follow_position.x = lerpf(follow_position.x, desired.x, horizontal_weight)
	follow_position.y = lerpf(follow_position.y, desired.y, 1.0 - exp(-vertical_follow * delta))
	shake_left = maxf(0.0, shake_left - delta)
	var shake := Vector2.ZERO
	if shake_enabled and Campaign.camera_shake and shake_left > 0.0:
		var phase := (shake_duration - shake_left) * 88.0
		shake = Vector2(sin(phase), sin(phase * 0.72) * 0.55) * shake_strength * (shake_left / shake_duration)
	global_position = _clamp_center(follow_position + shake).round()


func _frame_coffee(delta: float) -> void:
	var center := _crew_center()
	var spread := Vector2.ZERO
	var lowest := -INF
	var highest := INF
	for member in crew:
		if member.health > 0:
			spread.x = maxf(spread.x, absf(member.position.x - center.x) * 2.0)
			highest = minf(highest, member.position.y)
			lowest = maxf(lowest, member.position.y)
	spread.y = lowest - highest if highest != INF else 0.0
	var extent := get_viewport_rect().size
	var width := 415.0 if crew.size() == 2 else 580.0
	var next := minf(extent.x / maxf(width, spread.x + 180.0), (extent.y - 98.0) / (spread.y + 120.0))
	var speed := 16.0 if next < zoom.x else 5.0
	zoom = zoom.lerp(Vector2.ONE * next, 1.0 - exp(-speed * delta))


func _clamp_center(value: Vector2) -> Vector2:
	var half := get_viewport_rect().size / (2.0 * zoom)
	var limits_center := Vector2(limit_left + limit_right, limit_top + limit_bottom) * 0.5
	var minimum := (Vector2(limit_left, limit_top) + half).min(limits_center)
	var maximum := (Vector2(limit_right, limit_bottom) - half).max(limits_center)
	return value.clamp(minimum, maximum)


func shake_near(at: Vector2) -> void:
	if shake_enabled and Campaign.camera_shake and get_screen_center_position().distance_to(at) < 370.0:
		shake_left = maxf(shake_left, shake_duration * 0.65)


func _on_damage() -> void:
	if shake_enabled and Campaign.camera_shake:
		shake_left = shake_duration * 0.45


func _snap_to_target() -> void:
	look_offset = 0.0
	shake_left = 0.0
	if crew.size() > 1:
		return
	follow_position = _clamp_center(_crew_center() + baseline)
	global_position = follow_position.round()
	force_update_scroll()


func _crew_center() -> Vector2:
	var min_pos := Vector2(INF, INF)
	var max_pos := Vector2(-INF, -INF)
	for member in crew:
		if member.health > 0:
			min_pos = min_pos.min(member.global_position)
			max_pos = max_pos.max(member.global_position)
	return target.global_position if min_pos.x == INF else (min_pos + max_pos) * 0.5
