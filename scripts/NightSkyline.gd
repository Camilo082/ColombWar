extends Node2D

@export var distant: bool = false
@export var depth: float = 0.24


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		var screen_left := camera.get_screen_center_position().x - get_viewport_rect().size.x * 0.5
		position.x = floorf(screen_left * depth)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 871 if distant else 213
	var x := -180
	while x < 9400:
		var width := rng.randi_range(115, 268)
		var y := rng.randi_range(182, 325) if distant else rng.randi_range(220, 357)
		var facade := Color(0.08, 0.14, 0.23) if distant else Color(0.12, 0.22, 0.31)
		if rng.randi_range(0, 2) == 0:
			facade = facade.lightened(0.09)
		draw_rect(Rect2(x, y, width, 444 - y), facade)
		draw_rect(Rect2(x - 5, y, width + 10, 6), facade.lightened(0.16))
		if not distant:
			draw_rect(Rect2(x + 12, y - 10, 30, 10), facade)
		for window_x in range(x + 17, x + width - 10, 28 if distant else 38):
			for window_y in range(y + 22, 424, 29 if distant else 38):
				var lit := rng.randi_range(0, 4) == 0
				var color := Color(0.49, 0.41, 0.25) if distant else Color(0.75, 0.56, 0.30)
				if not lit:
					color = facade.darkened(0.25)
				draw_rect(Rect2(window_x, window_y, 10 if distant else 16, 12 if distant else 18), color)
		x += width + rng.randi_range(21, 66)
