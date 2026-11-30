extends "res://scripts/Enemy.gd"


func _patrol_heading() -> float:
	if not is_instance_valid(detected_player) and not return_home:
		return 0.0
	return super()


func blocks_projectile(from: Vector2) -> bool:
	var front := -1.0 if sprite.flip_h else 1.0
	return stagger_left <= 0.0 and melee_state != Melee.RECOVER and (from.x - global_position.x) * front > 0.0


func _process(delta: float) -> void:
	super(delta)
	$Shield.position.x = -21.0 if sprite.flip_h else 21.0
