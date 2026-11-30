extends "res://scripts/Cableador.gd"

const ART := preload("res://scripts/CafeMachineArt.gd")


func _ready() -> void:
	animated.sprite_frames = ART.frames(get_parent(), 0)
	animated.scale = Vector2.ONE
	animated.position.y = _foot_offset() - 33.0
	super()

