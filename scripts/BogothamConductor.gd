extends "res://scripts/RegionalShooter.gd"

const CharacterArt := preload("res://scripts/BogothamActorArt.gd")


func _ready() -> void:
	animated.sprite_frames = CharacterArt.frames(6)
	animated.scale = Vector2.ONE * 1.42
	animated.position.y = _foot_offset() - 19.0 * animated.scale.y
	super()
