extends Node2D

const GROUND := 444
const TRACK := 17600
const PEAKS := [Vector2(0, 228), Vector2(587, 207), Vector2(1300, 153),
	Vector2(2120, 229), Vector2(3510, 192), Vector2(4750, 128), Vector2(5540, 193),
	Vector2(6650, 221), Vector2(7940, 186), Vector2(9080, 138), Vector2(10530, 201),
	Vector2(11415, 179), Vector2(12500, 138), Vector2(13420, 134), Vector2(14820, 63),
	Vector2(15317, 109), Vector2(16080, 40), Vector2(16710, 114), Vector2(17600, 142)]

var rng := RandomNumberGenerator.new()


var haze: ImageTexture


func _ready() -> void:
	var billows := FastNoiseLite.new()
	billows.seed = 41787
	billows.frequency = 0.025
	billows.fractal_octaves = 4
	var image := Image.create_empty(1024, 236, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		var gradient := smoothstep(0.0, 48.0, float(y)) * (1.0 - smoothstep(181.0, 235.0, float(y)))
		for x in image.get_width():
			var peak := billows.get_noise_2d(x * 0.70, y * 2.1)
			var density := smoothstep(-0.15, 0.48, peak + sin(y * 0.081 + x * 0.021) * 0.12)
			var value := 0.45 + maxf(peak, 0.0) * 0.21
			image.set_pixel(x, y, Color(value, value * 1.03, value * 1.13, gradient * density * 0.5 * minf(smoothstep(0.0, 108.0, x), 1.0 - smoothstep(915.0, 1023.0, x))))
	haze = ImageTexture.create_from_image(image)


func _draw() -> void:
	rng.seed = 17131
	var sky := PackedVector2Array([Vector2(-900, -50), Vector2(TRACK + 900, -50),
		Vector2(TRACK + 900, GROUND), Vector2(-900, GROUND)])
	draw_polygon(sky, PackedColorArray([Color("#222634"), Color("#222634"),
		Color("#596369"), Color("#596369")]))
	for ridge in range(3):
		var line := PackedVector2Array([Vector2(-900, GROUND), Vector2(-900, 215 + 55 * ridge)])
		for index in range(PEAKS.size() - 1):
			var point: Vector2 = PEAKS[index]
			var end: Vector2 = PEAKS[index + 1]
			for x in range(int(point.x), int(end.x), 17):
				var mix := smoothstep(point.x, end.x, float(x))
				var y := lerpf(point.y, end.y, mix) + 51 * ridge + sin(x * 0.019) * (5 + 2 * ridge)
				line.append(Vector2(x, roundf(y)))
		line.append(Vector2(TRACK + 900, 182 + ridge * 41))
		line.append(Vector2(TRACK + 900, GROUND))
		draw_colored_polygon(line, [Color("#4b545d"), Color("#3c454d"), Color("#323940")][ridge])
	for band in range(-1, 11):
		var texture_position := Vector2(band * 1840.0, 15 + posmod(band * 29, 31))
		draw_texture_rect(haze, Rect2(texture_position, Vector2(2051, 385)), false)
	for x in range(-100, 13750, 49):
		var y := rng.randi_range(277, 401)
		var width := rng.randi_range(30, 59)
		draw_rect(Rect2(x, y, width, GROUND - y), Color("#343a44"))
		draw_rect(Rect2(x + 2, y + 1, width - 2, 3), Color("#454854"))
		for floor_y in range(y + 10, 413, 12):
			if rng.randf() < 0.36:
				draw_rect(Rect2(x + 7 + rng.randi_range(0, 19), floor_y, 3, 2), Color("#907b70"))
