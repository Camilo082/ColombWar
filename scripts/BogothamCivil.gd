extends "res://scripts/AmbientNPC.gd"

const CharacterArt := preload("res://scripts/BogothamActorArt.gd")
@export_range(0, 4) var occupation: int


func _ready() -> void:
	animation.sprite_frames = CharacterArt.frames(occupation)
	animation.position.y = -4.5
	animation.scale = Vector2.ONE * 1.5
	settle_on_terrain = true
	terrain_support_mask = 1
	if occupation == 2:
		routine = Routine.PATROL
		patrol_speed = 96.0
		patrol_limit = 77.0
	elif occupation == 4:
		routine = Routine.PATROL
		patrol_speed = 24.0
	super()
