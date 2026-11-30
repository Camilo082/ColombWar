extends "res://scripts/Cableador.gd"

const ART := preload("res://scripts/LlanoActorArt.gd")


func _ready() -> void:
	animated.sprite_frames = ART.frames(get_parent(), 5)
	animated.scale = Vector2.ONE * 1.47
	animated.position.y = _foot_offset() - 19.0 * animated.scale.y
	super()
