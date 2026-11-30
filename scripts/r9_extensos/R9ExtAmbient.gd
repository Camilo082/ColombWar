extends Node2D
@export_range(1, 7) var region: int = 1
var elapsed: float = 0.0
func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var extent := get_viewport_rect().size / camera.zoom
	var origin := camera.get_screen_center_position() - extent * 0.5
	var rain := region == 4
	var amount := 75 if rain else 20
	for j in range(amount):
		var seed_x := float(j * 173 + 53)
		var seed_y := float(j * 103 + 37)
		var speed := 420.0 if rain else 13.0 + float(j % 5) * 3.0
		var local := Vector2(fposmod(seed_x - elapsed * (80.0 if rain else 8.0), extent.x), fposmod(seed_y + elapsed * speed, extent.y))
		var p := to_local(origin + local)
		if rain:
			draw_line(p, p + Vector2(-4, 17), Color(0.56, 0.76, 0.96, 0.21), 1.0)
		else:
			var col := Color(1.0, 0.86, 0.56, 0.25) if region != 6 else Color(0.65, 0.94, 0.58, 0.25)
			draw_rect(Rect2(p, Vector2(2, 2)), col)
