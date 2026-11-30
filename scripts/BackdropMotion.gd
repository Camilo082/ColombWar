extends Node2D

@export_range(0.0, 1.0, 0.01) var depth: float = 0.26

@onready var origin_x: float = position.x


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		var left := camera.get_screen_center_position().x - get_viewport_rect().size.x * 0.5
		position.x = origin_x + floorf(left * depth)
