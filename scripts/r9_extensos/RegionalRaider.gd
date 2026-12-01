extends "res://scripts/ShooterEnemy.gd"

@export_enum("Rondador", "Ariete", "Vigía", "Bastión") var role := 0


func _ready() -> void:
	if role == 0:
		visual_frames = load("res://assets/enemy/r10/RondadorFrames.tres") as SpriteFrames
	else:
		visual_sheet = load("res://assets/enemy/r9_originales/ruta_%d.png" % role) as Texture2D
	detection_range = [324.0, 360.0, 368.0, 278.0][role]
	patrol_speed = [101.0, 115.0, 85.0, 80.0][role]
	hit_points = [2, 3, 2, 4][role]
	attack_range = [38.0, 37.0, 34.0, 46.0][role]
	can_fire = role == 2
	charge_attack = role == 1
	armored_advance = role == 3
	attack_cooldown = 1.18
	aim_time = 0.38
	retreat_distance = 90.0
	melee_windup = 0.30
	melee_recovery = 0.72
	super()


func _patrol_heading() -> float:
	if can_fire and locked_shot == Vector2.ZERO and is_instance_valid(detected_player):
		var gap := detected_player.global_position - global_position
		if absf(gap.x) > 245.0 and absf(gap.y) < 70.0:
			visual_state = Visual.CHASE
			return signf(gap.x) * chase_speed_scale
	return super()
