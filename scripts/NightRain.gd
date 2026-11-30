extends Node2D

const DROP_COUNT: int = 64

var elapsed: float = 0.0


func _process(delta: float) -> void:
	elapsed = fposmod(elapsed + delta, 2048.0)
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	for index in range(DROP_COUNT / 4 * (1 + DisplayPreferences.detail("particles"))):
		var near := index % 3 == 0
		var speed := (365.0 if near else 210.0) + float(index % 4) * 24.0
		var x := fposmod(float(index * 149) - elapsed * 38.0, view.x + 12.0)
		var y := fposmod(float(index * 83) + elapsed * speed, view.y + 14.0)
		var start := Vector2(floorf(x), floorf(y))
		draw_line(start, start + (Vector2(-5, 17) if near else Vector2(-3, 9)),
			Color(0.59, 0.76, 0.93, 0.28 if near else 0.15), 1.0)
