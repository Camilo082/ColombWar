extends "res://scripts/RegionalShooter.gd"

const ART := preload("res://scripts/CafeMachineArt.gd")


func _ready() -> void:
	animated.sprite_frames = ART.frames(get_parent(), 1)
	animated.scale = Vector2.ONE
	animated.position.y = _foot_offset() - 33.0
	super()


func _play_pose(clip: StringName) -> void:
	super(&"recover" if exposed_left > 0.0 and locked_shot == Vector2.ZERO else clip)

