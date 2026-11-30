extends "res://scripts/RegionalShooter.gd"


func _aim_slope(_gap: Vector2, _heading: float) -> float:
	return 0.0


func _patrol_heading() -> float:
	if exposed_left > 0.55:
		return 0.58 if shot_facing_left else -0.58
	return super()


func _play_pose(clip: StringName) -> void:
	super(&"recover" if exposed_left > 0.0 and locked_shot == Vector2.ZERO else clip)
