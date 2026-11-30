extends "res://scripts/Enemy.gd"

const EnemyProjectile = preload("res://scripts/EnemyProjectile.gd")
const ENEMY_PROJECTILE_SCENE: PackedScene = preload("res://scenes/EnemyProjectile.tscn")
const SHOT_INTERVAL: float = 1.5
const SHOT_OFFSET := Vector2(24.0, -10.0)

var shot_cooldown: float = 0.0
var had_target: bool = false
var locked_shot := Vector2.ZERO
@export_range(0.3, 5.0) var attack_cooldown := SHOT_INTERVAL
@export_range(0.26, 1.5) var aim_time := 0.30
@export var can_fire := true
@export var retreat_distance: float = 72.0
@export var firing_height: float = 44.0


func _uses_melee() -> bool:
	return not can_fire


func apply_campaign_difficulty(level: int, tier: int) -> void:
	super(level, tier)
	if can_fire and level == 1:
		retreat_distance += 13.0 * tier


func _patrol_heading() -> float:
	if not can_fire:
		return super()
	if locked_shot != Vector2.ZERO:
		return 0.0
	if is_instance_valid(detected_player) and detected_player.health > 0:
		var gap := detected_player.global_position.x - global_position.x
		if absf(gap) < retreat_distance and absf(gap) > 1.0:
			var retreat := Vector2(-signf(gap) * patrol_speed / 60.0, 0.0)
			if not test_move(global_transform, retreat) and _has_ground_ahead(retreat):
				return -signf(gap)
		return 0.0
	return super()


func _physics_process(delta: float) -> void:
	super(delta)
	if is_queued_for_deletion() or not awake or not can_fire:
		return

	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	if not is_instance_valid(detected_player) or detected_player.health <= 0:
		had_target = false
		locked_shot = Vector2.ZERO
		return
	if not had_target:
		var offset := float(posmod(roundi(patrol_origin_x), 9)) * 0.047
		shot_cooldown = maxf(shot_cooldown, 0.52 + offset)
		had_target = true

	var gap := detected_player.global_position - global_position
	if reaction_left > 0.0 or stagger_left > 0.0 or absf(gap.x) < 57.0 or absf(gap.y) > firing_height:
		locked_shot = Vector2.ZERO
		return
	var windup := _warning_duration(aim_time, aim_time - 0.04)
	if shot_cooldown <= windup and locked_shot == Vector2.ZERO and _reserve_attack(detected_player, windup):
		var aim := signf(gap.x)
		locked_shot = Vector2(aim, _aim_slope(gap, aim))
		shot_cooldown = maxf(shot_cooldown, _warning_duration(aim_time - 0.04, aim_time - 0.06))
	if locked_shot == Vector2.ZERO:
		return
	sprite.flip_h = locked_shot.x < 0.0
	visual_state = Visual.ALERT
	if shot_cooldown > 0.0:
		return
	var origin := _muzzle_position(locked_shot.x)
	var line := PhysicsRayQueryParameters2D.create(global_position,
		origin + locked_shot.normalized() * 42.0, WORLD_MASK, [get_rid()])
	var obstruction := get_world_2d().direct_space_state.intersect_ray(line)
	if obstruction.is_empty() and _has_line_of_sight(detected_player):
		_launch_round(origin, locked_shot)
	shot_cooldown = _next_shot_delay()
	locked_shot = Vector2.ZERO


func _next_shot_delay() -> float:
	return _attack_recovery(attack_cooldown, 0.82) + float(posmod(roundi(patrol_origin_x), 7)) * 0.045


func _muzzle_position(heading: float) -> Vector2:
	return global_position + Vector2(SHOT_OFFSET.x * heading, SHOT_OFFSET.y)


func _aim_slope(gap: Vector2, _heading: float) -> float:
	return clampf((gap.y - SHOT_OFFSET.y) / absf(gap.x), -0.35, 0.35)


func _launch_round(origin: Vector2, heading: Vector2) -> void:
	show_attack()
	Sound.play(&"machine")
	var projectile := ENEMY_PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.direction = heading.x
	projectile.slope = heading.y
	projectile.rotation = heading.angle()
	projectile.shooter_rid = get_rid()
	projectile.launch_clearance = global_position
	get_parent().add_child(projectile)
	projectile.global_position = origin

