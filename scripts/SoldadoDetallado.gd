extends "res://scripts/ShooterEnemy.gd"

@onready var animated: AnimatedSprite2D = $AnimatedSprite2D
@onready var muzzle: Marker2D = $MuzzlePoint
var previous_x: float
var defeated_pending := false
var preparing := false
@export var campaign_collision := false
@export var show_aim_cue := false
var aim_cue: Polygon2D
var aim_glint: Polygon2D


func _ready() -> void:
	super()
	sprite.hide()
	add_to_group(&"formation_units")
	if campaign_collision:
		var body := $CollisionShape2D as CollisionShape2D
		var shape := RectangleShape2D.new()
		shape.size = Vector2(36, 48)
		body.shape = shape
		body.position = Vector2.ZERO
	previous_x = global_position.x
	animated.animation_finished.connect(_on_animation_finished)
	animated.play(&"idle")
	if show_aim_cue and can_fire:
		aim_cue = Polygon2D.new()
		aim_cue.name = "AimCue"
		aim_cue.z_index = 4
		aim_cue.position = Vector2(0, -45)
		aim_cue.color = Color("#311d2b")
		aim_cue.polygon = PackedVector2Array([Vector2(-15, -7), Vector2(3, -7), Vector2(3, -11), Vector2(17, 0), Vector2(3, 11), Vector2(3, 7), Vector2(-15, 7)])
		aim_cue.hide()
		add_child(aim_cue)
		aim_glint = Polygon2D.new()
		aim_glint.polygon = PackedVector2Array([Vector2(-12, -4), Vector2(6, -4), Vector2(6, -6), Vector2(12, 0), Vector2(6, 6), Vector2(6, 4), Vector2(-12, 4)])
		aim_cue.add_child(aim_glint)


func _process(delta: float) -> void:
	var moving := absf(global_position.x - previous_x) > 6.0 * delta
	visual_attack_time = maxf(0.0, visual_attack_time - delta)
	previous_x = global_position.x
	if defeated_pending:
		return

	animated.flip_h = sprite.flip_h
	var ordered := Engine.get_physics_frames() < int(get_meta(&"order_until", 0))
	animated.modulate = Color("#ffe2a8") if ordered or melee_state == Melee.WINDUP else Color.WHITE
	if visual_attack_time > 0.0 and not can_fire:
		animated.modulate = Color("#ffbd76")
	muzzle.position.x = absf(muzzle.position.x) * (-1.0 if animated.flip_h else 1.0)
	if animated.is_playing() and animated.animation == &"hit":
		return
	if locked_shot != Vector2.ZERO:
		if not preparing:
			preparing = true
			animated.stop()
			animated.play(&"shoot")
		elif animated.frame >= 2:
			animated.pause()
			animated.frame = 2
		return
	if preparing:
		preparing = false
		animated.stop()
	elif animated.is_playing() and animated.animation == &"shoot":
		return
	if moving and is_instance_valid(detected_player):
		_play_pose(&"run")
	elif moving:
		_play_pose(&"walk")
	else:
		_play_pose(&"idle")


func _physics_process(delta: float) -> void:
	if not defeated_pending:
		super(delta)
	if aim_cue != null:
		aim_cue.visible = not defeated_pending and awake and locked_shot != Vector2.ZERO
		if aim_cue.visible:
			aim_cue.scale.x = signf(locked_shot.x)
			var progress := 1.0 - clampf(shot_cooldown / _warning_duration(aim_time, aim_time - 0.04), 0.0, 1.0)
			aim_glint.color = Color("#f7ac55").lerp(Color("#fff2aa"), progress)


func _patrol_heading() -> float:
	if not can_fire:
		return super()
	if locked_shot != Vector2.ZERO:
		return 0.0
	if is_instance_valid(detected_player):
		var gap := detected_player.global_position.x - global_position.x
		if absf(gap) > 100.0 and absf(global_position.x + signf(gap) * 5.0 - patrol_origin_x) < patrol_limit:
			return signf(gap) * 1.35
		if absf(gap) >= retreat_distance:
			return 0.0
	return super()


func _muzzle_position(heading: float) -> Vector2:
	muzzle.position.x = absf(muzzle.position.x) * heading
	return muzzle.global_position


func _aim_slope(gap: Vector2, heading: float) -> float:
	var from_tip := global_position + gap - _muzzle_position(heading)
	return clampf(from_tip.y / maxf(1.0, absf(from_tip.x)), -0.35, 0.35)


func _launch_round(origin: Vector2, heading: Vector2) -> void:
	preparing = false
	animated.flip_h = heading.x < 0.0
	animated.stop()
	animated.play(&"shoot")
	# The prepared pose precedes the actual shot. The recovery follows at native speed.
	animated.frame = 3
	super(origin, heading)
	CombatEffect.burst(get_parent(), origin, Color("#ffd674"), 4, 9.0)


func take_projectile_hit(damage: int) -> void:
	if defeated_pending or damage <= 0:
		return
	hit_points -= damage
	brain = Brain.HURT
	stagger_left = 0.12
	locked_shot = Vector2.ZERO
	preparing = false
	animated.stop()
	if hit_points > 0:
		animated.play(&"hit")
		return
	defeated_pending = true
	brain = Brain.DEAD
	remove_from_group(&"aim_targets")
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	animated.play(&"die")


func _play_pose(animation: StringName) -> void:
	if animated.animation != animation or not animated.is_playing():
		animated.play(animation)


func _on_animation_finished() -> void:
	if defeated_pending:
		defeated.emit()
		queue_free()

