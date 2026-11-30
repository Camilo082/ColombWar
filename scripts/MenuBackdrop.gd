extends Control


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.11, 0.17))
	var ridge := PackedVector2Array([Vector2(0, size.y)])
	for index in range(9):
		ridge.append(Vector2(size.x * index / 8.0, size.y * (0.48 + 0.075 * sin(index * 1.63))))
	ridge.append(Vector2(size.x, size.y))
	draw_colored_polygon(ridge, Color(0.085, 0.18, 0.23))
	for index in range(24):
		var x := size.x * index / 23.0
		var h := float(30 + index * 53 % 125)
		draw_rect(Rect2(x, size.y - h, 29.0 + index % 3 * 8.0, h), Color(0.10, 0.22, 0.27))
		if index % 3 == 0:
			draw_rect(Rect2(x + 7, size.y - h + 13, 5, 7), Color(0.42, 0.36, 0.26))
	draw_rect(Rect2(0.0, size.y - 5.0, size.x, 5.0), Color(0.81, 0.61, 0.35))
