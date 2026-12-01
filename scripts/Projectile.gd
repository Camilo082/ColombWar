extends Node2D

const CombatEffect = preload("res://scripts/CombatEffect.gd")
const CombatArea = preload("res://scripts/CombatArea.gd")
const TRAIL := preload("res://assets/player/weapons/hd/trail.png")
const IMPACT := preload("res://assets/player/weapons/hd/impact.png")
const SPEED: float = 620.0
const LIFETIME: float = 1.5
const WORLD_MASK: int = 1
const ENEMY_MASK: int = 1 << 1
const HALF_LENGTH: float = 7.0

var direction: float = 1.0
var vertical_speed: float = 0.0
var damage: int = 1
var damage_scale: float = 1.0
var light_target_bonus := 1.0
var falloff_start := 0.0
var distance_flown := 0.0
var weapon_ink := Color.WHITE
var time_left: float = LIFETIME
var speed: float = SPEED
var plasma_impact := false
var chain_jumps := 0
var slow_seconds := 0.0
var pierce_left: int = 0
var explosive_radius: float = 0.0
var excluded: Array[RID] = []
var per_target_limit: int = 0
var volley: Dictionary = {}
var owner_slot: int = -1
var source_player: Node
var hit_recorded: bool = false
var muzzle_origin := Vector2.INF
var ray := PhysicsRayQueryParameters2D.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$Body.self_modulate = weapon_ink.lightened(0.36)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		if explosive_radius > 0.0:
			_explode(global_position)
		else:
			queue_free()
		return

	var motion := Vector2(direction * speed, vertical_speed * speed / SPEED)
	var next_position := global_position + motion * delta
	var leading_edge := next_position + motion.normalized() * HALF_LENGTH * scale.x
	ray.from = global_position if muzzle_origin == Vector2.INF else muzzle_origin
	muzzle_origin = Vector2.INF
	ray.to = leading_edge
	ray.collision_mask = ENEMY_MASK | WORLD_MASK
	ray.exclude = excluded
	ray.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		if explosive_radius > 0.0:
			_explode(hit["position"], hit["normal"])
			return
		_impact_flash(hit["position"], hit["normal"])
		if plasma_impact:
			CombatEffect.burst(get_parent(), hit["position"], weapon_ink, 11, 26.0, true)
			Sound.play(&"plasma_impact")
		var enemy := hit["collider"] as CollisionObject2D
		if enemy != null and enemy.has_method(&"blocks_projectile") and enemy.call(&"blocks_projectile", ray.from):
			CombatEffect.burst(get_parent(), hit["position"], Color(0.57, 0.85, 1), 5, 12.0)
			Sound.play(&"impact")
			queue_free()
			return
		if enemy != null and enemy.has_method(&"take_projectile_hit"):
			var times: int = volley.get(hit["rid"], 0)
			if per_target_limit == 0 or times < per_target_limit:
				var can_chain := enemy.is_in_group(&"aim_targets")
				var impact_scale := damage_scale
				if light_target_bonus > 1.0 and enemy.has_method(&"takes_campaign_round_bonus") and enemy.call(&"takes_campaign_round_bonus"):
					impact_scale *= light_target_bonus
				CombatEffect.enemy_hit(enemy, CombatArea.scaled_points(enemy, damage, impact_scale), hit["position"])
				_apply_special_hit(enemy, hit["position"], can_chain)
				_record_hit()
				if per_target_limit > 0:
					volley[hit["rid"]] = times + 1
			if pierce_left > 0:
				pierce_left -= 1
				excluded.append(hit["rid"])
				global_position = next_position
				return
		elif enemy != null and owner_slot >= 0 and enemy.has_method(&"apply_rival_hit"):
			var impact_distance := distance_flown + global_position.distance_to(hit["position"])
			var falloff := 1.0 if falloff_start <= 0.0 else lerpf(1.0, 0.46, smoothstep(falloff_start, falloff_start + 86.0, impact_distance))
			if enemy.call(&"apply_rival_hit", owner_slot, damage, false, damage_scale * falloff):
				_record_hit()
				if slow_seconds > 0.0 and enemy.has_method(&"apply_rival_slow"):
					enemy.call(&"apply_rival_slow", slow_seconds, hit["position"].x, false, false)
		else:
			var dust := Color("#c7b4a8").lerp(weapon_ink, 0.18)
			CombatEffect.burst(get_parent(), hit["position"], dust, 4, 11.0)
			Sound.play(&"impact")
		queue_free()
		return

	if falloff_start > 0.0:
		distance_flown += motion.length() * delta
	global_position = next_position


func _explode(at: Vector2, normal := Vector2.ZERO) -> void:
	if CombatArea.damage(get_world_2d().direct_space_state, at + normal * 2.0, explosive_radius, damage, excluded, owner_slot, damage_scale, true) > 0:
		_record_hit()
	CombatEffect.explosion(get_parent(), at, explosive_radius)
	queue_free()


func _record_hit() -> void:
	if not hit_recorded and is_instance_valid(source_player):
		hit_recorded = true
		if owner_slot >= 0:
			if volley.has(&"accuracy_hit"):
				return
			volley[&"accuracy_hit"] = true
		source_player.shots_hit += 1


func _draw() -> void:
	var length := clampf(speed * 0.042, 18.0, 32.0)
	var ink := weapon_ink.lightened(0.24)
	draw_texture_rect(TRAIL, Rect2(-length - 4, -3, length, 6), false, Color(ink, 0.32))
	draw_texture_rect(TRAIL, Rect2(-length * 0.56 - 4, -1, length * 0.56, 2), false, Color(ink, 0.55))


func _impact_flash(at: Vector2, normal: Vector2) -> void:
	var spark := Sprite2D.new()
	spark.texture = IMPACT
	spark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spark.z_index = 4
	spark.rotation = normal.angle()
	var reduced: bool = DisplayPreferences.values.reduced_flashes
	spark.modulate = Color(weapon_ink.lightened(0.42), 0.32 if reduced else 0.74)
	spark.scale = Vector2.ONE * 0.62
	get_parent().add_child(spark)
	spark.global_position = at
	var fade := spark.create_tween().set_parallel()
	fade.tween_property(spark, "scale", Vector2.ONE * (0.87 if reduced else 1.22), 0.10)
	fade.tween_property(spark, "modulate:a", 0.0, 0.10)
	fade.chain().tween_callback(spark.queue_free)


func _apply_special_hit(target: CollisionObject2D, at: Vector2, can_chain: bool) -> void:
	if slow_seconds > 0.0 and target.has_method(&"apply_skill_slow"):
		target.call(&"apply_skill_slow", slow_seconds)
		CombatEffect.burst(get_parent(), at, weapon_ink, 8, 21.0, true)
	if chain_jumps == 0 or not can_chain:
		return
	var visited := [target]
	var enemies := get_tree().get_nodes_in_group(&"aim_targets")
	var sight_excluded: Array[RID] = excluded.duplicate()
	sight_excluded.append(target.get_rid())
	for enemy: CollisionObject2D in enemies:
		sight_excluded.append(enemy.get_rid())
	for jump in chain_jumps:
		var next: CollisionObject2D
		var nearest := 132.0 * 132.0
		for candidate in enemies:
			if candidate in visited or candidate.is_queued_for_deletion() or candidate.get("hit_points") <= 0:
				continue
			var distance: float = at.distance_squared_to(candidate.global_position)
			if distance >= nearest:
				continue
			var sight := PhysicsRayQueryParameters2D.create(at, candidate.global_position, WORLD_MASK, sight_excluded)
			if not get_world_2d().direct_space_state.intersect_ray(sight).is_empty():
				continue
			if candidate.has_method(&"blocks_projectile") and candidate.call(&"blocks_projectile", at):
				continue
			next = candidate
			nearest = distance
		if next == null:
			break
		visited.append(next)
		var destination := next.global_position
		_show_arc(at, destination)
		CombatEffect.enemy_hit(next, CombatArea.scaled_points(next, maxi(1, damage - 1), damage_scale), destination)
		at = destination


func _show_arc(start: Vector2, finish: Vector2) -> void:
	var arc := Line2D.new()
	arc.width = 2.0
	arc.default_color = weapon_ink.lightened(0.35)
	arc.z_index = 5
	get_parent().add_child(arc)
	var side := (finish - start).normalized().orthogonal() * 7.0
	arc.points = PackedVector2Array([arc.to_local(start), arc.to_local(start.lerp(finish, 0.32) + side),
		arc.to_local(start.lerp(finish, 0.66) - side), arc.to_local(finish)])
	var fade := arc.create_tween()
	fade.tween_property(arc, "modulate:a", 0.0, 0.16)
	fade.tween_callback(arc.queue_free)
