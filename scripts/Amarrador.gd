extends "res://scripts/Guardagujas.gd"


func blocks_projectile(from: Vector2) -> bool:
	return hit_points > 0 and stagger_left <= 0.0 and melee_state == Melee.WINDUP \
		and (from.x - global_position.x) * melee_heading > 0.0
