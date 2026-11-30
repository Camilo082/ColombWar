extends "res://scripts/BogothamBackdrop.gd"

const WIDTH := 18000


func _draw() -> void:
	var horizon := PackedVector2Array([Vector2(-1200, -90), Vector2(WIDTH + 1200, -90),
		Vector2(WIDTH + 1200, 540), Vector2(-1200, 540)])
	draw_polygon(horizon, PackedColorArray([Color("#27343d"), Color("#27343d"),
		Color("#8b8c79"), Color("#8b8c79")]))
	for ridge in 4:
		var fill := PackedVector2Array([Vector2(-1200, 550)])
		for x in range(-1200, WIDTH + 1300, 21):
			var phase := x * 0.0029 + ridge * 0.74
			var slope := sin(phase) * 62 + sin(phase * 0.37 + 1.3) * 41
			var silhouette := sin(x * 0.021 + ridge) * 4.0 + sin(x * 0.07) * 2.5
			var summit := smoothstep(13700.0, 17100.0, x) * (60 - ridge * 3)
			fill.append(Vector2(x, roundf(182 + ridge * 46 + slope + silhouette - summit)))
		fill.append(Vector2(WIDTH + 1300, 550))
		draw_colored_polygon(fill, [Color("#626f6e"), Color("#536163"), Color("#455952"), Color("#374940")][ridge])
	for band in range(-1, 11):
		var where := Vector2(band * 1840.0, 98 + posmod(band * 31, 42))
		draw_texture_rect(haze, Rect2(where, Vector2(2051, 298)), false, Color("#a4b5a8"))
	for x in range(-180, WIDTH, 39):
		var foot := roundf(382 + 30 * sin(x * 0.005) + 27 * sin(x * 0.002))
		var height := 16 + posmod(x * 3, 31)
		var at := Vector2(x, foot)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-31, 38),
			at + Vector2(-20, -height / 2), at + Vector2(-11, -height),
			at + Vector2(8, -height - 3), at + Vector2(30, -height / 2), at + Vector2(39, 38)]),
			Color("#3a4e43"))
