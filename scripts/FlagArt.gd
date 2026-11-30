extends Polygon2D

var age: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not get_viewport_rect().grow(85.0).has_point(get_global_transform_with_canvas().origin):
		return
	age = fposmod(age + delta, TAU)
	var tail := roundf(sin(age * 4.0) * 3.0)
	polygon = PackedVector2Array([
		Vector2(3, -104), Vector2(49, -104 + tail), Vector2(39, -91 + tail),
		Vector2(49, -77 + tail), Vector2(3, -78)
	])
