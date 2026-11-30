extends "res://scripts/RegionalShooter.gd"

const ART := preload("res://scripts/LlanoActorArt.gd")


func _ready() -> void:
	animated.sprite_frames = ART.frames(get_parent(), 6)
	animated.scale = Vector2.ONE * 1.47
	animated.position.y = _foot_offset() - 19.0 * animated.scale.y
	super()


func _play_pose(clip: StringName) -> void:
	super(&"recover" if exposed_left > 0.0 and locked_shot == Vector2.ZERO else clip)
