extends "res://scripts/BogothamBackdrop.gd"

const WIDTH := 19100


func _draw() -> void:
	var sky := PackedVector2Array([Vector2(-1100, -80), Vector2(WIDTH + 1100, -80),
		Vector2(WIDTH + 1100, 558), Vector2(-1100, 558)])
	draw_polygon(sky, PackedColorArray([Color("#302e3b"), Color("#252630"),
		Color("#877660"), Color("#685f59")]))
	for x in [1420]:
		for band in range(9, 0, -1):
			draw_circle(Vector2(x, 211), 30 + band * 13, Color(0.72, 0.43, 0.28, 0.020))
		draw_circle(Vector2(x, 211), 37, Color("#978067"))
	for ridge in 4:
		var silhouette := PackedVector2Array([Vector2(-1100, 563)])
		for x in range(-1100, WIDTH + 1190, 26):
			var western := 1.0 - smoothstep(1400, 6100, x)
			var crown := sin(x * 0.0032 + ridge) * (16 + 49 * western)
			crown += sin(x * 0.007 + ridge) * 11 * western
			var height := 237 + ridge * 42 + crown + sin(x * 0.043) * 2.6
			silhouette.append(Vector2(x, roundf(minf(508, height))))
		silhouette.append(Vector2(WIDTH + 1190, 563))
		draw_colored_polygon(silhouette, [Color("#625e63"), Color("#55575a"),
			Color("#51564b"), Color("#42483b")][ridge])
	for band in range(-1, 12):
		draw_texture_rect(haze, Rect2(band * 1840, 97 + posmod(band * 29, 49),
			2051, 318), false, Color("#ad9f91"))
