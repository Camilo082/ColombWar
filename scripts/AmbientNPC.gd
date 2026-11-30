extends "res://scripts/CampaignActor.gd"

enum Routine { IDLE, PATROL }

@export var routine: Routine = Routine.IDLE
@export_range(0.0, 5.0, 0.05) var turn_pause := 0.4

var pause_left := 0.0

@onready var animation: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	direction = -1.0 if animation.flip_h else 1.0
	_play_pose(&"idle")


func _physics_process(delta: float) -> void:
	if settle_on_terrain:
		_settle_feet(delta)
	if routine != Routine.PATROL:
		return
	if pause_left > 0.0:
		pause_left = maxf(0.0, pause_left - delta)
		return
	if _try_ground_step(Vector2(direction * patrol_speed * delta, 0.0)):
		animation.flip_h = direction < 0.0
		_play_pose(&"walk")
	else:
		direction *= -1.0
		pause_left = turn_pause
		_play_pose(&"idle")


func _play_pose(pose: StringName) -> void:
	var frames := animation.sprite_frames
	if frames == null or not frames.has_animation(pose) or frames.get_frame_count(pose) == 0:
		return
	if animation.animation != pose or not animation.is_playing():
		animation.play(pose)
