extends Node2D

const Player = preload("res://scripts/Player.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")
const SPEED: float = 350.0
const LIFETIME: float = 1.4
const WORLD_MASK: int = 1
const HALF_LENGTH: float = 6.0

var direction: float = 1.0
var slope: float = 0.0
var launch_clearance := Vector2.INF
var shooter_rid: RID
var time_left: float = LIFETIME
var ray := PhysicsRayQueryParameters2D.new()


func _physics_process(delta: float) -> void:
	var heading := Vector2(direction, slope).normalized()
	var next_position := global_position + heading * SPEED * delta
	var tip := next_position + heading * HALF_LENGTH
	ray.from = global_position if launch_clearance == Vector2.INF else launch_clearance
	launch_clearance = Vector2.INF
	ray.to = tip
	ray.collision_mask = WORLD_MASK
	ray.exclude = [shooter_rid]
	ray.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var player := hit["collider"] as Player
		if player != null:
			var source: Node
			for actor in get_tree().get_nodes_in_group(&"aim_targets"):
				if actor.get_rid() == shooter_rid:
					source = actor
					break
			player.take_contact_damage(source)
		else:
			CombatEffect.burst(get_parent(), hit["position"], Color("#c7b4a8"), 4, 10.0)
			Sound.play(&"impact")
		queue_free()
		return

	global_position = next_position
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
