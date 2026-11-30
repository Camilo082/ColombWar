extends Node2D

const CombatEffect = preload("res://scripts/CombatEffect.gd")
const GRAVITY: float = 760.0

var velocity: Vector2
var thrower: RID
var hostile: bool = false
var fuse: float = 1.05
var blast_radius: float = 76.0
var damage: int = 3
var settled: bool = false
var ray := PhysicsRayQueryParameters2D.new()
var owner_slot: int = -1


func launch(origin: Vector2, impulse: Vector2, owner_rid: RID, enemy_throw: bool = false) -> void:
	global_position = origin
	velocity = impulse
	thrower = owner_rid
	hostile = enemy_throw
	ray.exclude = [thrower]
	if not hostile and owner_slot < 0:
		var exclusions := ray.exclude
		for member in get_tree().get_nodes_in_group(&"crew"):
			if member.get_rid() != thrower:
				exclusions.append(member.get_rid())
		ray.exclude = exclusions
	ray.collision_mask = 1
	if hostile:
		$Shell.color = Color(1.0, 0.49, 0.30)


func _physics_process(delta: float) -> void:
	if not settled:
		velocity.y += GRAVITY * delta
		var next := global_position + velocity * delta
		ray.from = global_position
		ray.to = next
		# Rising grenades pass through the underside of one-way platforms.
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or _passes_one_way(hit):
			global_position = next
		else:
			var normal: Vector2 = hit["normal"]
			global_position = hit["position"] + normal * 2.0
			if normal.y < -0.7 and absf(velocity.y) < 160.0:
				settled = true
			else:
				velocity = velocity.bounce(normal) * 0.42
		rotation += delta * 8.0

	fuse -= delta
	if hostile:
		$Shell.color = Color("#ffc484") if fmod(fuse, 0.20) < 0.09 else Color("#ff653f")
	if fuse <= 0.0:
		_explode()


func _passes_one_way(hit: Dictionary) -> bool:
	var body := hit["collider"] as CollisionObject2D
	if body == null or velocity.y >= 0.0:
		return false
	var owner_id := body.shape_find_owner(hit["shape"])
	var shape_node := body.shape_owner_get_owner(owner_id) as CollisionShape2D
	return shape_node != null and shape_node.one_way_collision


func _explode() -> void:
	var circle := CircleShape2D.new()
	circle.radius = blast_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 1 if hostile else 2
	query.exclude = [thrower]
	var affected: Dictionary = {}
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var target = hit["collider"]
		if affected.has(target):
			continue
		affected[target] = true
		if hostile and target.has_method(&"take_contact_damage"):
			var source: Node
			for actor in get_tree().get_nodes_in_group(&"aim_targets"):
				if actor.get_rid() == thrower:
					source = actor
					break
			target.call(&"take_contact_damage", source)
		elif not hostile and target.has_method(&"take_projectile_hit"):
			target.call(&"take_projectile_hit", damage)
		elif owner_slot >= 0 and target.has_method(&"apply_rival_hit"):
			target.call(&"apply_rival_hit", owner_slot, damage)
	CombatEffect.explosion(get_parent(), global_position, blast_radius)
	queue_free()
