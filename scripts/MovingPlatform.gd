extends AnimatableBody2D

@export var travel: Vector2 = Vector2(190.0, 0.0)
@export var trip_duration: float = 2.5

var elapsed: float = 0.0

@onready var start_position: Vector2 = position


func _physics_process(delta: float) -> void:
	elapsed = fposmod(elapsed + delta, trip_duration * 2.0)
	var phase := pingpong(elapsed / trip_duration, 1.0)
	position = start_position + travel * smoothstep(0.0, 1.0, phase)
