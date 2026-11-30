extends "res://scripts/SoldadoDetallado.gd"

@export var paired_shots := false

var follow_up := false
var exposed_left := 0.0
var shot_facing_left := false


func _physics_process(delta: float) -> void:
	exposed_left = maxf(0.0, exposed_left - delta)
	super(delta)
	if not awake or not is_instance_valid(detected_player):
		follow_up = false
		locked_shot = Vector2.ZERO


func _launch_round(origin: Vector2, heading: Vector2) -> void:
	shot_facing_left = heading.x < 0.0
	super(origin, heading)
	follow_up = paired_shots and not follow_up
	if not follow_up:
		exposed_left = 0.65 if paired_shots else 0.95


func _next_shot_delay() -> float:
	if follow_up:
		return aim_time + 0.18
	return super()


func _patrol_heading() -> float:
	if exposed_left > 0.0 or follow_up:
		return 0.0
	# The Congress sentry holds his post while the railway inspector uses the platform.
	if not paired_shots and is_instance_valid(detected_player):
		return 0.0
	return super()


func _process(delta: float) -> void:
	super(delta)
	if defeated_pending:
		return
	if animated.animation == &"shoot" and animated.is_playing() and animated.frame >= 3:
		animated.flip_h = shot_facing_left
	if exposed_left > 0.0:
		animated.flip_h = shot_facing_left
		if animated.animation != &"hit":
			animated.modulate = Color("#b2d5da")


func take_projectile_hit(damage: int) -> void:
	if damage <= 0 or defeated_pending:
		return
	var vulnerable := exposed_left > 0.0
	follow_up = false
	exposed_left = 0.0
	shot_cooldown = maxf(shot_cooldown, aim_time + 0.25)
	super(damage + int(vulnerable))
