extends "res://scripts/BogothamDistrict.gd"

const LIME := Color("#a49b80")
const TERRA := Color("#72534c")
const LEAF := Color("#4b6451")
const WOOD_OLD := Color("#695a4c")
const JADE := Color("#547069")
const DIRT := Color("#61554e")


func _draw() -> void:
	rng.seed = 6181 + kind
	match kind:
		0: _pueblo()
		1: _cultivo()
		2: _cocora()
		3: _finca()
		4: _alto()


func _pueblo() -> void:
	var x := 0
	while x < span:
		var width := mini(rng.randi_range(178, 265), span - x)
		if width < 65:
			_wall(x, 345, width, 99, LIME, true)
		else:
			_house(x, width - 6, rng.randi_range(231, 285), 444)
		x += width
	_sign(118, 383, 167, "SALENTO · CALLE REAL")
	_sign(1530, 373, 179, "CAFÉ Y AMASIJOS")
	_sign(2420, 370, 163, "SALIDA AL CAMINO")


func _house(x: int, width: int, top: int, foot: int) -> void:
	var hue: Color = [JADE, Color("#65474b"), Color("#566971")][rng.randi_range(0, 2)]
	_wall(x, top, width, foot - top, LIME)
	_roof(x, top, width, 30, TERRA)
	_wall(x, foot - 39, width, 39, hue.darkened(0.24), true)
	for beam in [x + 6, x + width - 12]:
		_block(beam, top + 11, 7, foot - top - 11, hue)
		_block(beam + 1, top + 11, 2, foot - top - 11, hue.lightened(0.28))
	var veranda := top + 61
	_block(x + 10, veranda, width - 20, 6, hue)
	_rail(x + 12, veranda - 15, width - 24, hue)
	for col in range(x + 24, x + width - 42, 56):
		_window(col, top + 18, 27, 38, rng.randf() < 0.56)
		_block(col + 3, top + 27, 8, 18, hue.darkened(0.33))
		_block(col - 6, veranda + 5, 6, 10, hue.darkened(0.32))
	_door(x + width / 2 - 17, foot - 57, 34, 57, hue.darkened(0.22))
	_window(x + 24, foot - 79, 32, 35, true)
	if width > 140:
		_window(x + width - 53, foot - 79, 29, 34, false)
		_lamp(x + width - 21, foot - 91)


func _cultivo() -> void:
	for bench in 4:
		var contour := PackedVector2Array([Vector2(0, 444)])
		for x in range(0, span + 1, 25):
			contour.append(Vector2(x, 248 + 40 * bench + sin(x * 0.004 + bench * 0.3) * 35))
		contour.append(Vector2(span, 444))
		draw_colored_polygon(contour, Color("#526453").darkened(0.08 * bench))
		for x in range(9 + bench * 11, span - 28, 79 - bench * 4):
			var y := 253 + 40 * bench + sin(x * 0.004 + bench * 0.3) * 35
			_coffee(x, mini(roundi(y), 437), 11 + bench * 3, bench == 3)
	for x in [138, 911, 1930, 2885]:
		_fence(x, 444, 149)
	_sign(384, 379, 168, "LOTE DE RECOLECCIÓN")


func _coffee(x: int, y: int, scale_px: int, fruit: bool) -> void:
	_block(x - 1, y - scale_px / 2, 3, scale_px / 2, WOOD_OLD)
	for leaf in 14:
		var px := x + rng.randi_range(-scale_px, scale_px)
		var py := y - rng.randi_range(scale_px / 3, scale_px)
		var tint := LEAF.lightened(rng.randf_range(-0.23, 0.10))
		_block(px, py, 8, 4, tint)
		if fruit and leaf % 4 == 0:
			_block(px + 3, py + 1, 3, 2, Color("#955c54"))


func _fence(at: int, foot: int, width: int) -> void:
	draw_line(Vector2(at, foot - 24), Vector2(at + width, foot - 26), WOOD_OLD.darkened(0.23), 3)
	draw_line(Vector2(at, foot - 16), Vector2(at + width, foot - 18), WOOD_OLD, 2)
	for post in range(at, at + width + 1, 28):
		_block(post - 2, foot - 33, 5, 33, WOOD_OLD)
		_block(post - 2, foot - 33, 2, 14, WOOD_OLD.lightened(0.34))


func _cocora() -> void:
	for x in range(55, span - 25, 85):
		var y := rng.randi_range(356, 437)
		_palm(x, y, rng.randi_range(102, 290), x % 3 == 0)
	for x in [110, 1290, 2640, 3040]:
		_fence(x, 444, 170)
	_sign(174, 379, 178, "VALLE DEL COCORA")
	_sign(2140, 391, 148, "RÍO QUINDÍO")


func _palm(x: int, y: int, height: int, near: bool) -> void:
	var trunk := Color("#7b8473") if near else Color("#66796d")
	var pivot := Vector2(x + rng.randi_range(-16, 16), y - height)
	var base := Vector2(x, y)
	draw_line(base, pivot, trunk.darkened(0.21), 5 if near else 3)
	draw_line(base + Vector2(-2, 0), pivot + Vector2(-2, 0), trunk, 2)
	for mark in range(18, height, 15):
		var point := base.lerp(pivot, float(mark) / height)
		_block(point.x - 2, point.y, 4, 1, trunk.darkened(0.25))
	for root_index in 8:
		var at := base + Vector2(rng.randi_range(-13, 13), rng.randi_range(-3, 3))
		_block(at.x, at.y, rng.randi_range(3, 7), 2, LEAF.darkened(0.18))
	var frond_dark := LEAF.darkened(0.43 if near else 0.26)
	var frond_light := LEAF.lightened(0.16 if near else 0.06)
	for arm in 10:
		var side := -1.0 if arm % 2 else 1.0
		var reach := rng.randi_range(21, 47)
		var elevation := rng.randi_range(-24, 6)
		var drop := rng.randi_range(6, 25)
		var elbow := pivot + Vector2(side * reach * 0.48, elevation)
		var tip := pivot + Vector2(side * reach, elevation + drop)
		draw_polyline(PackedVector2Array([pivot, elbow, tip]), frond_dark, 2)
		for leaflet in range(1, 12):
			var t := float(leaflet) / 12.0
			var point := pivot.lerp(elbow, t * 2.0) if t < 0.5 else elbow.lerp(tip, (t - 0.5) * 2.0)
			var spread := (1.0 - t) * 10.0 + 2.0
			draw_line(point, point + Vector2(side * 5, spread + 2), frond_dark, 2)
			draw_line(point, point + Vector2(side * 3, -spread * 0.55), frond_light, 1)
	_block(pivot.x - 2, pivot.y - 4, 5, 11, LEAF.darkened(0.34))
	for berry in 5:
		_block(pivot.x - 6 + berry * 3, pivot.y + berry % 3 * 2, 2, 2, Color("#7e7461"))


func _finca() -> void:
	for x in range(65, span - 170, 472):
		_house(x, 346, rng.randi_range(195, 239), 444)
		var rail_x := x + 347
		_rail(rail_x, 385, 125, WOOD_OLD)
		_fence(rail_x, 444, 119)
		for rack in 3:
			_block(x + 57 + rack * 74, 395, 63, 39, WOOD_OLD.darkened(0.1))
			for slat in 8:
				_block(x + 60 + rack * 74 + slat * 7, 398, 4, 18, WOOD_OLD.lightened(0.18))
	_sign(335, 373, 190, "BENEFICIADERO")
	_sign(1260, 375, 178, "PATIO DE SECADO")
	_sign(2210, 373, 159, "SALA DE TOLVAS")


func _alto() -> void:
	var segments := [[0, 444], [460, 410], [1060, 378], [1660, 346],
		[2260, 314], [2760, 282], [4360, 282]]
	for step in range(segments.size() - 1):
		var x: int = segments[step][0]
		var foot: int = segments[step][1]
		var end: int = segments[step + 1][0]
		var top := foot - 87 - posmod(step * 73, 62)
		_wall(x, top, end - x, foot - top, Color("#58635a"), true)
		for shade in range(x + 24, end - 36, 108):
			_coffee(shade, foot - rng.randi_range(45, 76), 28, false)
		if step < 5:
			_fence(x + 90, foot, 172)
	_house(2975, 516, 118, 282)
	_sign(3235, 242, 182, "MOLINO DE LA CUMBRE")
