extends "res://scripts/ShooterEnemy.gd"

const HEIGHT: float = 29.0
const TRAVEL: float = 90.0
const WINDUP: float = 0.42

var clock: float = 0.0
var windup_left: float = 0.0
var target: Player
var sees := false
var firing_direction: float = -1.0

@onready var origin: Vector2 = global_position
@onready var warning: Polygon2D = $Warning


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	sense_refresh -= delta
	if sense_refresh <= 0.0:
		sense_refresh = 0.12
		target = Player.closest_to(self) as Player
		sees = _visible_target([target], 275.0, 85.0, sees) != null
	if not is_instance_valid(target) or target.health <= 0 or absf(target.global_position.x - global_position.x) > 780.0:
		windup_left = 0.0
		warning.hide()
		brain = Brain.IDLE
		return
	clock = fposmod(clock + delta, TAU * 2.0)
	var desired := origin + Vector2(-sin(clock) * TRAVEL, sin(clock * 2.0) * HEIGHT)
	var step := global_position.direction_to(desired) * minf(global_position.distance_to(desired), patrol_speed * skill_movement_multiplier() * delta)
	var steady_aim := campaign_level == 3 and difficulty_tier > 0 and windup_left > 0.0
	if not steady_aim and not test_move(global_transform, step):
		global_position += step
	var target_offset := target.global_position - global_position
	var in_range := sees and absf(target_offset.x) >= 62.0
	stagger_left = maxf(0.0, stagger_left - delta)
	if stagger_left > 0.0:
		windup_left = 0.0
		warning.hide()
		brain = Brain.HURT
		return
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	visual_state = Visual.ALERT if in_range else Visual.PATROL
	brain = Brain.ALERT if in_range else Brain.PATROL
	if windup_left > 0.0:
		windup_left = maxf(0.0, windup_left - delta)
		visual_state = Visual.ATTACK
		if windup_left <= 0.0:
			warning.hide()
			if in_range and _has_line_of_sight(target):
				_fire_flying()
	elif in_range and shot_cooldown <= 0.0 and _reserve_attack(target, _warning_duration(WINDUP, 0.38)):
		firing_direction = -1.0 if target_offset.x < 0.0 else 1.0
		sprite.flip_h = firing_direction < 0.0
		warning.position.x = firing_direction * 25.0
		warning.show()
		windup_left = _warning_duration(WINDUP, 0.38)
	for body in contact.get_overlapping_bodies():
		if body is Player:
			body.take_contact_damage(self)


func _fire_flying() -> void:
	var projectile := ENEMY_PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.direction = firing_direction
	projectile.shooter_rid = get_rid()
	projectile.launch_clearance = global_position
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector2(firing_direction * 24.0, -9.0)
	show_attack()
	shot_cooldown = _attack_recovery(1.8, 1.4)
	Sound.play(&"machine")
