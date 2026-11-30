extends "res://scripts/ShooterEnemy.gd"

enum Tactic { JUMPER, ELEVATED, COVER, GRENADIER }

const GRENADE_SCENE := preload("res://scenes/Grenade.tscn")
const DETECTION_RANGE: float = 310.0

@export var tactic: Tactic = Tactic.JUMPER
@export var patrol_radius: float = 110.0
@export var cover_offset: float = 70.0

var vertical_collision := KinematicCollision2D.new()
var fall_speed: float = 0.0
var throw_warning: float = 0.0
var jump_cooldown: float = 0.0

@onready var origin_x: float = global_position.x
var target: Player
var visible_target := false


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	sense_refresh -= delta
	reaction_left = maxf(0.0, reaction_left - delta)
	if sense_refresh <= 0.0:
		sense_refresh = 0.12
		target = Player.closest_to(self) as Player
		var visible := _visible_target([target], DETECTION_RANGE, 158.0, visible_target) != null
		if visible and not visible_target:
			reaction_left = reaction_time
		visible_target = visible
	if not is_instance_valid(target) or absf(target.global_position.x - global_position.x) > 880.0:
		brain = Brain.IDLE
		throw_warning = 0.0
		return
	var offset := target.global_position - global_position
	var aware := visible_target and target.health > 0
	var home := origin_x - global_position.x
	var heading := signf(offset.x) if aware else signf(home) if return_home and absf(home) > 4.0 else direction
	if aware:
		_remember_target(target)
	else:
		lost_left = maxf(0.0, lost_left - delta)
		if lost_left <= 0.0 and absf(home) <= 4.0:
			return_home = false
		if lost_left > 0.0:
			heading = _search_heading()
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	jump_cooldown = maxf(0.0, jump_cooldown - delta)

	if tactic == Tactic.COVER and aware and shot_cooldown > 0.25:
		var to_cover := origin_x + cover_offset - global_position.x
		heading = signf(to_cover) if absf(to_cover) > 4.0 else 0.0
	elif aware and absf(offset.x) < (150.0 if tactic == Tactic.GRENADIER else 38.0):
		heading = 0.0

	stagger_left = maxf(0.0, stagger_left - delta)
	if reaction_left > 0.0 or stagger_left > 0.0:
		heading = 0.0
	var grounded := test_move(global_transform, Vector2(0.0, 2.0))
	var step := Vector2(heading * patrol_speed * skill_movement_multiplier() * delta, 0.0)
	if grounded and tactic == Tactic.JUMPER and aware and heading != 0.0 and jump_cooldown <= 0.0 and absf(offset.x) > 42.0 and absf(offset.x) < 150.0 and _has_ground_ahead(step):
		fall_speed = -330.0
		jump_cooldown = 1.45
	if step.x != 0.0:
		_move_horizontal(step, grounded, aware)

	_move_vertical(delta, grounded)

	sprite.flip_h = (offset.x if aware else direction) < 0.0
	visual_state = Visual.CHASE if aware and reaction_left <= 0 else Visual.ALERT if aware else Visual.PATROL
	brain = Brain.CHASE if aware else Brain.RETURN if return_home else Brain.PATROL
	if stagger_left > 0.0:
		brain = Brain.HURT
	elif reaction_left > 0.0:
		brain = Brain.ALERT
	if aware and reaction_left <= 0.0 and stagger_left <= 0.0:
		_attack(delta, offset)
	else:
		throw_warning = 0.0

	for body in contact.get_overlapping_bodies():
		if body == target:
			target.take_contact_damage(self)
			break


func _move_horizontal(step: Vector2, grounded: bool, aware: bool) -> void:
	var inside := absf(global_position.x + step.x - origin_x) <= patrol_radius
	var safe_surface := not grounded or _has_ground_ahead(step)
	if inside and safe_surface and not test_move(global_transform, step):
		global_position += step
	elif not aware:
		return_home = false
		direction = -signf(step.x)


func _move_vertical(delta: float, grounded: bool) -> void:
	if grounded and fall_speed >= 0.0:
		fall_speed = 0.0
		return
	fall_speed += 980.0 * delta
	var motion := Vector2(0.0, fall_speed * delta)
	if test_move(global_transform, motion, vertical_collision):
		global_position += vertical_collision.get_travel()
		fall_speed = 0.0
	else:
		global_position += motion


func _can_see_target() -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, WORLD_MASK, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == target


func _attack(delta: float, offset: Vector2) -> void:
	if tactic == Tactic.GRENADIER:
		var windup := _warning_duration(0.55, 0.48)
		if shot_cooldown > 0.0 or absf(offset.x) < 65.0 or absf(offset.x) > DETECTION_RANGE:
			throw_warning = 0.0
			return
		if throw_warning == 0.0 and not _reserve_attack(target, windup):
			return
		throw_warning += delta
		visual_state = Visual.ATTACK
		if throw_warning < windup:
			return
		throw_warning = 0.0
		if not _can_see_target():
			return
		show_attack()
		var grenade = GRENADE_SCENE.instantiate()
		get_parent().add_child(grenade)
		grenade.blast_radius = 64.0
		grenade.launch(global_position + Vector2(signf(offset.x) * 23.0, -18.0), Vector2(clampf(offset.x * 1.05, -300.0, 300.0), -305.0), get_rid(), true)
		throw_warning = 0.0
		shot_cooldown = _attack_recovery(2.35, 1.9)
	elif tactic != Tactic.JUMPER:
		var windup := _warning_duration(0.26, 0.24)
		if shot_cooldown > 0.0 or absf(offset.x) < 56.0 or absf(offset.y) >= 52.0:
			throw_warning = 0.0
			return
		if throw_warning == 0.0 and not _reserve_attack(target, windup):
			return
		throw_warning += delta
		visual_state = Visual.ALERT
		if throw_warning < windup:
			return
		throw_warning = 0.0
		if not _can_see_target():
			return
		var aim := -1.0 if offset.x < 0.0 else 1.0
		_launch_round(global_position + Vector2(SHOT_OFFSET.x * aim, SHOT_OFFSET.y),
			Vector2(aim, clampf((offset.y - SHOT_OFFSET.y) / absf(offset.x), -0.32, 0.32)))
		shot_cooldown = _attack_recovery(1.8, 1.4) + float(posmod(roundi(origin_x), 7)) * 0.052
