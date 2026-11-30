extends Node2D

var band: Rect2
var summit := false


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(band.position.x) + 719
	var soil := Color("#514c43") if summit else Color("#625744")
	var shade := Color("#373b32")
	var area := Rect2(band.position, Vector2(band.size.x, 560.0 - band.position.y))
	draw_rect(area, shade)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 53)), soil)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 3)), Color("#8b8c70"))
	for step in 8:
		var y := area.position.y + 37 + step * 12
		draw_rect(Rect2(area.position.x, y, area.size.x, 12),
			shade.darkened(0.015 * step).lerp(soil, maxf(0.47 - step * 0.08, 0)))
	for stone in range(0, floori(area.size.x) - 18, 15):
		var x := area.position.x + stone + rng.randi_range(0, 9)
		var y := area.position.y + rng.randi_range(5, 88)
		var width := rng.randi_range(5, 20)
		var height := rng.randi_range(3, 9)
		var color := soil.lightened(rng.randf_range(-0.2, 0.21))
		draw_colored_polygon(PackedVector2Array([Vector2(x, y + height), Vector2(x + 2, y + 1),
			Vector2(x + width - 3, y), Vector2(x + width, y + height - 1)]), color)
		draw_rect(Rect2(x + 3, y + 1, maxi(2, width - 7), 1), color.lightened(0.30))
	for x in range(9, int(area.size.x) - 10, 28):
		var edge := area.position + Vector2(x, 2)
		draw_line(edge, edge + Vector2(rng.randi_range(2, 11), rng.randi_range(2, 8)),
			Color("#626b52"), 2)
