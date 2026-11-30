extends "res://scripts/AmbientNPC.gd"

const ART := preload("res://scripts/LlanoActorArt.gd")
@export_range(0, 4) var occupation: int


func _ready() -> void:
	animation.sprite_frames = ART.frames(get_parent(), occupation)
	animation.scale = Vector2.ONE * 1.44
	animation.position.y = -3.38
	settle_on_terrain = true
	terrain_support_mask = 9
	if occupation < 2:
		routine = Routine.PATROL
		patrol_limit = 45
		patrol_speed = 32 if occupation == 0 else 21
	super()
