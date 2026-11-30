extends "res://scripts/AmbientNPC.gd"

const ART := preload("res://scripts/CafeCivilArt.gd")
@export_range(0, 2) var occupation: int


func _ready() -> void:
	animation.sprite_frames = ART.frames(get_parent(), occupation)
	animation.scale = Vector2.ONE
	animation.position.y = _foot_offset() - 31.0
	settle_on_terrain = true
	terrain_support_mask = 9
	if occupation != 1:
		routine = Routine.PATROL
		patrol_limit = 62.0
		patrol_speed = 26.0 if occupation == 0 else 42.0
	super()


