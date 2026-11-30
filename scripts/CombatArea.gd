extends RefCounted

const CombatEffect := preload("res://scripts/CombatEffect.gd")


static func damage(space: PhysicsDirectSpaceState2D, at: Vector2, radius: float, amount: int, excluded: Array[RID] = [], owner_slot: int = -1, damage_scale: float = 1.0, solid_cover := false) -> int:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = 2
	query.exclude = excluded
	var seen: Dictionary = {}
	var hits := 0
	for hit in space.intersect_shape(query, 32):
		var target = hit["collider"]
		if seen.has(target):
			continue
		seen[target] = true
		if solid_cover:
			var sight := PhysicsRayQueryParameters2D.create(at, target.global_position, 1, excluded)
			var obstruction := space.intersect_ray(sight)
			if not obstruction.is_empty() and obstruction.collider != target:
				continue
		if target.has_method(&"take_projectile_hit"):
			CombatEffect.enemy_hit(target, scaled_points(target, amount, damage_scale), target.global_position)
			hits += 1
		elif owner_slot >= 0 and target.has_method(&"apply_rival_hit"):
			if target.call(&"apply_rival_hit", owner_slot, scaled_points(target, amount, damage_scale)) == true:
				hits += 1
	return hits


static func scaled_points(target: Node, amount: int, multiplier: float) -> int:
	if multiplier == 1.0:
		return amount
	var remainder := int(target.get_meta(&"bonus_damage_quarters", 0))
	var quarters := roundi(amount * multiplier * 4.0) + remainder
	target.set_meta(&"bonus_damage_quarters", quarters % 4)
	return quarters >> 2
