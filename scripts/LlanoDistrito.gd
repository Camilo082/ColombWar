extends "res://scripts/BogothamDistrict.gd"

const GREEN := Color("#535b45")
const GROUND := Color("#615947")
const POST := Color("#605143")
const OCHRE := Color("#a18b65")
const MUD := Color("#483f39")
const WATER := Color("#566763")
const STEEL := Color("#62665e")


func _draw() -> void:
	rng.seed = 716 + kind
	match kind:
		0: _sabana()
		1: _hato()
		2: _estero()
		3: _river()
		4: _industry()


func _grass(x: int, y: int, height: int, tint: Color) -> void:
	for blade in 7:
		var foot := Vector2(x + blade * 4 - 11, y)
		var origin := foot + Vector2(rng.randi_range(-12, 12), -rng.randi_range(height / 3, height))
		draw_line(foot, origin, tint.lightened(rng.randf_range(-0.22, 0.13)), 2)


func _moriche(x: int, base: int, height: int) -> void:
	var root := Vector2(x, base)
	var crown := root + Vector2(rng.randi_range(-8, 11), -height)
	draw_line(root, crown, POST.darkened(0.32), 8)
	draw_line(root + Vector2(-2, 0), crown + Vector2(-2, 0), OCHRE.darkened(0.26), 2)
	for ring in range(8, height, 13):
		var point := crown.lerp(root, float(ring) / height)
		_block(point.x - 3, point.y, 6, 1, MUD)
	for leaf in 12:
		var angle := -PI + leaf * TAU / 12.0
		var reach := rng.randi_range(20, 49)
		var tip := crown + Vector2(cos(angle) * reach, sin(angle) * reach * 0.46)
		var elbow := crown.lerp(tip, 0.58)
		var side := (tip - crown).normalized().orthogonal() * 6
		draw_colored_polygon(PackedVector2Array([crown, elbow + side, tip, elbow - side]),
			GREEN.lightened(rng.randf_range(-0.26, 0.12)))
		draw_line(crown, tip, GREEN.lightened(0.23), 1)
		for split in [0.35, 0.50, 0.65, 0.80]:
			var start := crown.lerp(tip, split)
			draw_line(start, start - side * 0.8, GREEN.darkened(0.33), 1)


func _plain(tint: Color, slope: int) -> void:
	var outline := PackedVector2Array([Vector2(0, 444)])
	for x in range(0, span, 26):
		outline.append(Vector2(x, slope + roundf(14 * sin(x * 0.009) + 5 * sin(x * 0.031))))
	outline.append(Vector2(span, slope))
	outline.append(Vector2(span, 444))
	draw_colored_polygon(outline, tint)


func _sabana() -> void:
	_plain(GROUND.darkened(0.24), 367)
	_plain(GREEN.darkened(0.31), 403)
	for x in range(8, span - 30, 54):
		_grass(x, rng.randi_range(407, 444), rng.randi_range(13, 32), GREEN)
	for x in [81, 450, 608, 1140, 1625, 1810, 2360, 2475, 3030, 3325]:
		var base := rng.randi_range(381, 439)
		_moriche(x, base, rng.randi_range(134, 226))
		_grass(x, base, 15, GREEN.darkened(0.12))
	_sign(199, 369, 139, "PIEDEMONTE")


func _hato() -> void:
	_plain(GREEN.darkened(0.24), 378)
	for x in [138, 825, 1600, 2350, 2875]:
		_ranch(x, rng.randi_range(229, 274), 384)
		_corral(x + 367, 184)
		_grass(x + 581, 444, 25, GREEN)
	_sign(221, 367, 196, "HATO DE AGUAZUL")
	_sign(850, 365, 218, "CANTOS DE ARREO Y ORDEÑO")
	_sign(1370, 370, 119, "JOROPO")
	_sign(2163, 375, 145, "CABALLERIZAS")


func _ranch(x: int, y: int, width: int) -> void:
	var tone := OCHRE.darkened(0.10)
	_wall(x, y, width, 444 - y, tone)
	_roof(x - 8, y, width + 16, 37, Color("#776257"))
	_block(x + 8, y + 31, width - 16, 10, POST.darkened(0.45))
	_wall(x, 405, width, 39, POST, true)
	for place in range(x + 22, x + width - 16, 51):
		_block(place, y + 38, 5, 444 - y - 38, POST)
		_block(place + 1, y + 39, 2, 399 - y - 13, tone)
		if posmod(place, 4) != 3:
			_window(place + 10, y + 68, 27, 39, posmod(place, 3) == 0)
	_door(x + width / 2 - 24, 367, 48, 77, POST.darkened(0.31))
	_lamp(x + width / 2 + 48, 350)


func _corral(x: int, width: int) -> void:
	for rail in [401, 423]:
		draw_line(Vector2(x, rail), Vector2(x + width, rail - 3), POST.darkened(0.18), 4)
	for post in range(x, x + width + 1, 37):
		_block(post, 391, 5, 53, POST)
		_block(post + 1, 392, 2, 40, OCHRE.darkened(0.25))


func _estero() -> void:
	_plain(WATER.darkened(0.23), 370)
	for x in range(24, span - 21, 47):
		var y := rng.randi_range(377, 443)
		_grass(x, y, rng.randi_range(24, 53), GREEN.darkened(0.18))
		_block(x - 8, y + 2, 18, 2, WATER.lightened(0.18))
	for x in [111, 590, 1285, 1500, 1820, 2150, 2790]:
		_moriche(x, 411, rng.randi_range(131, 196))
	_sign(297, 381, 133, "ESTERO")


func _river() -> void:
	for x in range(32, span - 41, 81):
		var top := 326 + posmod(x, 14)
		_block(x - 25, top + 14, 75, 8, GREEN.darkened(0.25))
		_grass(x, top + 16, rng.randi_range(16, 32), GREEN.darkened(0.17))
	for x in [85, 510, 1765, 2350, 2660]:
		_moriche(x, 342, rng.randi_range(148, 218))
	for x in [82, 890, 1890, 2719]:
		_block(x, 412, 168, 8, POST)
		for piling in [6, 39, 88, 136]:
			_block(x + piling, 420, 8, 24, POST.darkened(0.37))
	_sign(310, 375, 148, "RÍO CRAVO SUR")
	_sign(1945, 374, 152, "EMBARCADERO")


func _industry() -> void:
	for x in range(80, span - 225, 538):
		var foot := _factory_floor(x)
		var top := foot - rng.randi_range(113, 209)
		_wall(x, top, 403, foot - top, STEEL.darkened(0.17), true)
		_cornice(x - 8, top - 5, 419, STEEL)
		for frame in range(x + 23, x + 372, 56):
			_block(frame, top + 12, 6, foot - top - 12, STEEL.darkened(0.25))
			_window(frame + 9, top + 28, 31, 29, frame % 3 == 0)
		_door(x + 156, foot - 66, 43, 66, STEEL.darkened(0.29))
		_lamp(x + 91, foot - 86)
		_lamp(x + 304, foot - 99)
	for x in [38, 935, 1915, 2960, 4310]:
		var foot := _factory_floor(x)
		draw_polyline(PackedVector2Array([Vector2(x, foot), Vector2(x, foot - 79),
			Vector2(x + 132, foot - 79), Vector2(x + 132, foot)]), STEEL.darkened(0.31), 8)
		_block(x + 10, foot - 76, 5, 3, OCHRE)
	_sign(138, 378, 210, "COMPLEJO LA VIGÍA")
	_sign(1680, 371, 192, "SALA DE COMPRESIÓN")
	_sign(3650, 343, 181, "POZO DE CONTROL")


func _factory_floor(x: int) -> int:
	return 400 if x >= 3000 else 422 if x >= 2380 else 444
