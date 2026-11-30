extends "res://scripts/Enemy.gd"

enum Role { OFFICER, MARKSMAN, GRENADIER, CAVALRY }
enum State { PATROL, WINDUP, CHARGE, RECOVERY, DYING }
const BULLET := preload("res://scenes/EnemyProjectile.tscn")
const GRENADE := preload("res://scenes/Grenade.tscn")
const RANGES := [260.0, 392.0, 322.0, 290.0]
const MIN_GAP := [91.0, 126.0, 151.0, 105.0]
const PREPARE := [0.62, 0.69, 0.68, 0.74]
const RECOVERY := [1.68, 1.58, 2.24, 1.75]
@export var role: Role = Role.OFFICER
@export_range(100.0, 600.0, 10.0) var support_radius := 390.0
@export var muzzle_offset := Vector2(29, -17)
@onready var animation: AnimatedSprite2D = $AnimatedSprite2D
@onready var marker: Marker2D = $MuzzlePoint
@onready var cue: Label = $Warning
@onready var halt_x := global_position.x
var state := State.PATROL
var timer := 0.0
var direction_locked := 1.0
var aim_locked := Vector2.ZERO
var enemy_target: Player
var refresh := 0.0
var sees_target := false
var returning := false
var charge_speed := 0.0
var order_charge := 0
var foot_offsets: Dictionary = {}


func _ready() -> void:
	super()
	sprite.hide()
	add_to_group(&"formation_units")
	animation.sprite_frames = animation.sprite_frames.duplicate() as SpriteFrames
	animation.sprite_frames.set_animation_loop(&"attack", false)
	animation.sprite_frames.set_animation_loop(&"die", false)
	for clip in animation.sprite_frames.get_animation_names():
		var offsets := PackedFloat32Array()
		for index in animation.sprite_frames.get_frame_count(clip):
			var texture := animation.sprite_frames.get_frame_texture(clip, index)
			var bottom := texture.get_image().get_used_rect().end.y
			offsets.append(float(texture.get_height()) * 0.5 - bottom)
		foot_offsets[clip] = offsets
	animation.frame_changed.connect(_align_feet)
	animation.animation_changed.connect(_align_feet)
	animation.animation_finished.connect(_after_animation)
	_play(&"idle")


func _align_feet() -> void:
	if foot_offsets.has(animation.animation):
		animation.offset.y = foot_offsets[animation.animation][animation.frame]


func _process(_delta: float) -> void:
	if state == State.WINDUP:
		cue.modulate.a = 0.78 + 0.22 * sin(timer * 25.0)
		if role == Role.MARKSMAN and animation.frame >= 2:
			animation.pause()
			animation.frame = 2
	if state != State.DYING:
		var boosted := Engine.get_physics_frames() < int(get_meta(&"order_until", 0))
		animation.modulate = Color("#ffe0a2") if boosted else Color.WHITE


func _physics_process(delta: float) -> void:
	if state == State.DYING:
		return
	refresh -= delta
	if refresh <= 0.0:
		refresh = 0.12
		enemy_target = Player.closest_to(self) as Player
		var sees := _visible_target([enemy_target], RANGES[role], 155.0 if role == Role.MARKSMAN else 75.0, sees_target) != null
		if sees and not sees_target:
			reaction_left = reaction_time
		sees_target = sees
	reaction_left = maxf(0.0, reaction_left - delta)
	if not is_instance_valid(enemy_target) or enemy_target.health <= 0 or absf(enemy_target.global_position.x - global_position.x) > 850.0:
		cue.hide()
		if state in [State.CHARGE, State.WINDUP]:
			_recover()
		_play(&"idle")
		return
	timer -= delta
	lost_left = maxf(0.0, lost_left - delta)
	match state:
		State.PATROL:
			_patrol_or_prepare(delta)
		State.WINDUP:
			if not sees_target:
				_recover()
			elif timer <= 0.0:
				if _has_line_of_sight(enemy_target):
					_execute()
				else:
					_recover()
		State.CHARGE:
			_charge(delta)
		State.RECOVERY:
			if timer <= 0.0:
				state = State.PATROL


func _patrol_or_prepare(delta: float) -> void:
	var gap := enemy_target.global_position - global_position
	var aware: bool = sees_target and absf(gap.x) < RANGES[role] and absf(gap.y) < (155.0 if role == Role.MARKSMAN else 75.0)
	if aware:
		_remember_target(enemy_target)
		returning = true
		if reaction_left > 0.0:
			_face(signf(gap.x))
			_play_motion(&"idle")
			return
	var distance := absf(gap.x)
	if aware and distance > MIN_GAP[role] and (role != Role.CAVALRY or distance < 240.0):
		var is_order := role == Role.OFFICER and order_charge == 0
		if (role != Role.MARKSMAN or _can_see(enemy_target.global_position)) and (is_order or _reserve_attack(enemy_target, float(PREPARE[role]))):
			_prepare(gap)
			return
	var home := halt_x - global_position.x
	if absf(home) <= 4.0 and not aware and lost_left <= 0.0:
		returning = false
	var heading := signf(home) if returning and not aware else direction
	if not aware and lost_left > 0.0:
		heading = _search_heading()
	elif aware:
		heading = -signf(gap.x) if distance < MIN_GAP[role] else 0.0
	var speed := patrol_speed * (1.28 if Engine.get_physics_frames() < int(get_meta(&"order_until", 0)) else 1.0)
	if is_zero_approx(heading):
		_play_motion(&"idle")
		return
	var step := Vector2(heading * speed * skill_movement_multiplier() * delta, 0)
	if _walk(step):
		_face(heading)
		_play_motion(&"walk")
	else:
		direction = -heading
		returning = false
		_play_motion(&"idle")


func _walk(step: Vector2) -> bool:
	if absf(global_position.x + step.x - halt_x) > patrol_limit or test_move(global_transform, step):
		return false
	var probe := global_position + step + Vector2(signf(step.x) * (48.0 if role == Role.CAVALRY else 20.0), 19.0)
	var query := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0, 13), WORLD_MASK, [get_rid()])
	var surface = get_world_2d().direct_space_state.intersect_ray(query).get("collider")
	if not (surface is StaticBody2D or surface is AnimatableBody2D and not surface.has_method(&"take_projectile_hit")):
		return false
	global_position += step
	return true


func _face(heading: float) -> void:
	animation.flip_h = heading < 0.0
	marker.position = Vector2(muzzle_offset.x * heading, muzzle_offset.y)


func _can_see(target_at: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(marker.global_position, target_at, WORLD_MASK, [get_rid()])
	var obstacle = get_world_2d().direct_space_state.intersect_ray(ray).get("collider")
	return obstacle == null or obstacle == enemy_target


func _prepare(gap: Vector2) -> void:
	direction_locked = signf(gap.x)
	_face(direction_locked)
	aim_locked = enemy_target.global_position
	state = State.WINDUP
	timer = PREPARE[role]
	cue.text = ["¡FORMACIÓN!" if order_charge == 0 else "¡FUEGO!", "PRECISIÓN", "GRANADA", "¡CARGA!"][role]
	cue.show()
	_play(&"attack")


func _execute() -> void:
	cue.hide()
	if role == Role.MARKSMAN:
		animation.play(&"attack")
	match role:
		Role.CAVALRY:
			state = State.CHARGE
			timer = 0.58
			charge_speed = 95.0
			_play(&"attack", true)
			return
		Role.GRENADIER:
			if absf(global_position.x - enemy_target.global_position.x) >= 118.0:
				var grenade = GRENADE.instantiate()
				get_parent().add_child(grenade)
				grenade.fuse = 1.16
				grenade.blast_radius = 69.0
				var tip := marker.global_position
				grenade.launch(tip, Vector2(clampf((aim_locked.x - tip.x) * 1.15, -345.0, 345.0), -320.0), get_rid(), true)
		Role.OFFICER:
			if order_charge == 0:
				_issue_order()
				order_charge = 2
			else:
				order_charge -= 1
				_shoot()
		Role.MARKSMAN:
			_shoot()
	_recover()


func _issue_order() -> void:
	var until := Engine.get_physics_frames() + 150
	for ally in get_tree().get_nodes_in_group(&"formation_units"):
		if ally != self and ally.hit_points > 0 and ally.global_position.distance_squared_to(global_position) < support_radius * support_radius:
			ally.set_meta(&"order_until", until)
	CombatEffect.burst(get_parent(), global_position, Color("#f9c558"), 12, 94.0)


func _shoot() -> void:
	if not _can_see(aim_locked) or absf(enemy_target.global_position.x - global_position.x) < 73.0:
		return
	var projectile = BULLET.instantiate()
	var tip := marker.global_position
	var aim := aim_locked - tip
	projectile.direction = direction_locked
	projectile.slope = clampf(aim.y / maxf(1.0, absf(aim.x)), -0.58, 0.58)
	projectile.rotation = Vector2(projectile.direction, projectile.slope).angle()
	projectile.shooter_rid = get_rid()
	projectile.launch_clearance = global_position
	get_parent().add_child(projectile)
	projectile.global_position = tip
	CombatEffect.burst(get_parent(), tip, Color("#ffe19c"), 4, 11.0)
	Sound.play(&"shot")


func _charge(delta: float) -> void:
	charge_speed = move_toward(charge_speed, 315.0, 920.0 * delta)
	if timer <= 0.0 or not _walk(Vector2(direction_locked * charge_speed * skill_movement_multiplier() * delta, 0.0)):
		_recover()
		return
	for target in contact.get_overlapping_bodies():
		if target is Player and target.global_position.y > global_position.y - 37.0:
			target.take_contact_damage(self)
			_recover()
			return


func _recover() -> void:
	state = State.RECOVERY
	timer = RECOVERY[role]
	cue.hide()
	if not animation.is_playing():
		_play(&"idle")


func take_projectile_hit(damage: int) -> void:
	if state == State.DYING:
		return
	hit_points -= damage
	cue.hide()
	if hit_points > 0:
		_recover()
		_play(&"hit", true)
	else:
		state = State.DYING
		remove_from_group(&"aim_targets")
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
		_play(&"die", true)


func _play_motion(clip: StringName) -> void:
	if not (animation.animation == &"hit" and animation.is_playing()):
		_play(clip)


func _play(clip: StringName, restart := false) -> void:
	if restart:
		animation.stop()
	if restart or animation.animation != clip or not animation.is_playing():
		animation.play(clip)


func _after_animation() -> void:
	if state == State.DYING:
		defeated.emit()
		queue_free()
	elif state == State.RECOVERY:
		_play(&"idle")


