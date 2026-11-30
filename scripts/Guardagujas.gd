extends "res://scripts/Enemy.gd"

const WARNING_COLOR := Color("#ffd093")
const RECOVERY_COLOR := Color("#b7d1d4")

@onready var animated: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	super()
	sprite.hide()
	animated.flip_h = sprite.flip_h
	animated.animation_finished.connect(_finish_defeat)
	animated.play(&"idle")


# La pose visible se actualiza con el mismo reloj que el daño del ataque.
func _process(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if hit_points <= 0:
		return
	var previous_x := global_position.x
	visual_attack_time = maxf(0.0, visual_attack_time - delta)
	super(delta)
	animated.flip_h = melee_heading < 0.0 if melee_state != Melee.READY else sprite.flip_h
	if stagger_left > 0.0:
		_show_pose(&"hit", Color("#e3a899"))
	elif visual_attack_time > 0.0:
		_show_pose(&"strike")
	elif melee_state == Melee.WINDUP:
		_show_pose(&"windup", WARNING_COLOR)
	elif melee_state == Melee.RECOVER:
		_show_pose(&"recover", RECOVERY_COLOR)
	else:
		_show_pose(&"walk" if absf(global_position.x - previous_x) > 0.05 else &"idle")


func show_attack() -> void:
	super()
	_show_pose(&"strike")


func take_projectile_hit(damage: int) -> void:
	if damage <= 0 or hit_points <= 0:
		return
	if melee_state == Melee.RECOVER and visual_attack_time <= 0.0:
		damage += 1
	if damage < hit_points:
		super(damage)
		_show_pose(&"hit", Color("#e3a899"))
		return
	hit_points = 0
	brain = Brain.DEAD
	remove_from_group(&"aim_targets")
	set_deferred(&"collision_layer", 0)
	set_deferred(&"collision_mask", 0)
	_show_pose(&"die")


func _show_pose(clip: StringName, tint := Color.WHITE) -> void:
	animated.modulate = tint
	if animated.animation != clip or not animated.is_playing():
		animated.play(clip)


func _finish_defeat() -> void:
	if hit_points <= 0:
		defeated.emit()
		queue_free()
