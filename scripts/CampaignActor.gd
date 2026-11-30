extends AnimatableBody2D

const WORLD_MASK := 1

@export var patrol_speed: float = 85.0
@export var patrol_limit: float = 240.0
@export var settle_on_terrain := false
@export_flags_2d_physics var terrain_support_mask := 8
@export_flags_2d_physics var ground_probe_mask := WORLD_MASK
@export var ground_probe_offset := Vector2(20.0, 20.0)
@export var ground_probe_depth := 10.0

var direction := -1.0
var terrain_fall_speed := 0.0
var foot_support: Node2D
var support_position := Vector2.ZERO

@onready var patrol_origin_x: float = global_position.x


func _try_ground_step(step: Vector2) -> bool:
	if absf(global_position.x + step.x - patrol_origin_x) > patrol_limit:
		return false
	if test_move(global_transform, step) or not _has_ground_ahead(step):
		return false
	global_position += step
	return true


func _foot_offset() -> float:
	var collider := $CollisionShape2D as CollisionShape2D
	return collider.position.y + (collider.shape as RectangleShape2D).size.y * 0.5


func _settle_feet(delta: float) -> void:
	if is_instance_valid(foot_support):
		global_position += foot_support.global_position - support_position
	terrain_fall_speed = minf(680.0, terrain_fall_speed + 1150.0 * delta)
	var toe := global_position + Vector2.DOWN * _foot_offset()
	var travel := terrain_fall_speed * delta
	var query := PhysicsRayQueryParameters2D.create(
		toe - Vector2(0, 6), toe + Vector2(0, travel + 0.5), terrain_support_mask, [get_rid()]
	)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y > -0.8:
		foot_support = null
		global_position.y += travel
		return
	foot_support = hit.collider
	support_position = foot_support.global_position
	global_position.y = float(hit.position.y) - _foot_offset()
	terrain_fall_speed = 0.0


func _has_ground_ahead(step: Vector2) -> bool:
	if settle_on_terrain and not is_instance_valid(foot_support):
		return false
	var heading := signf(step.x) if not is_zero_approx(step.x) else direction
	var start := global_position + step + Vector2(heading * ground_probe_offset.x, ground_probe_offset.y)
	var query := PhysicsRayQueryParameters2D.create(
		start, start + Vector2.DOWN * ground_probe_depth, ground_probe_mask, [get_rid()]
	)
	var surface = get_world_2d().direct_space_state.intersect_ray(query).get("collider")
	return surface is StaticBody2D or surface is AnimatableBody2D and not surface.has_method(&"take_projectile_hit")
