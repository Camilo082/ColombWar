extends Node2D

const INK := Color("#1d202a")
const DARK := Color("#292a34")
const STONE := Color("#625e60")
const TRIM := Color("#858078")
const WOOD := Color("#554846")
const IRON := Color("#4c565e")
const GLASS := Color("#35444f")
const BRASS := Color("#ad9272")
const LAMP := Color("#e3b581")
const WALL := [Color("#70615d"), Color("#77746a"), Color("#63666a"), Color("#514f60")]
const FONT_SIZE := 13

var kind := 0
var span := 0
var rng := RandomNumberGenerator.new()
var mortar: ImageTexture
var stonework: ImageTexture
var glow: GradientTexture2D


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mortar = _material(11, 21)
	stonework = _material(16, 33)
	var falloff := Gradient.new()
	falloff.set_color(0, Color(0.88, 0.62, 0.35, 0.28))
	falloff.set_color(1, Color(0.88, 0.62, 0.35, 0.0))
	falloff.add_point(0.35, Color(0.88, 0.62, 0.35, 0.12))
	glow = GradientTexture2D.new()
	glow.gradient = falloff
	glow.width = 72
	glow.height = 72
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)


func _draw() -> void:
	rng.seed = kind * 331 + 95
	match kind:
		0: _candelaria()
		1: _septima()
		2: _transporte()
		3: _nocturno()
		4: _cerros()
		5: _night_puddles()


func _material(row_height: int, brick_width: int) -> ImageTexture:
	var tile := Image.create_empty(brick_width * 4, row_height * 4, false, Image.FORMAT_RGBA8)
	var grain := RandomNumberGenerator.new()
	grain.seed = row_height * 131
	for y in tile.get_height():
		var row := floori(float(y) / row_height)
		for x in tile.get_width():
			var stagger := brick_width / 2 if row % 2 else 0
			var u := posmod(x + stagger, brick_width)
			var v := y % row_height
			var value := 0.77 + grain.randf_range(-0.075, 0.1)
			value += float(posmod((x + stagger) / brick_width * 17 + row * 19, 9)) * 0.02
			if u == 0 or v == 0:
				value *= 0.56
			elif u == 1 or v == 1:
				value *= 1.17
			tile.set_pixel(x, y, Color(value, value, value, 1.0))
	return ImageTexture.create_from_image(tile)


func _block(x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)


func _wall(x: int, y: int, width: int, height: int, color: Color, ashlar := false) -> void:
	draw_texture_rect(stonework if ashlar else mortar, Rect2(x, y, width, height), true, color)
	_block(x, y, 4, height, Color(0.09, 0.11, 0.16, 0.44))
	_block(x + width - 6, y, 6, height, Color(0.09, 0.11, 0.16, 0.51))
	_block(x, y + height - 18, width, 18, Color(0.10, 0.10, 0.12, 0.30))


func _arch(x: int, y: int, width: int, height: int, color: Color) -> void:
	var radius := width / 2.0
	var points := PackedVector2Array([Vector2(x, y + height), Vector2(x, y + radius)])
	for index in range(1, 9):
		var angle := PI + float(index) * PI / 8.0
		points.append(Vector2(roundf(x + radius + cos(angle) * radius), roundf(y + radius + sin(angle) * radius)))
	points.append(Vector2(x + width, y + height))
	draw_colored_polygon(points, color)


func _window(x: int, y: int, width: int, height: int, lit: bool, arch := false) -> void:
	var glass := BRASS.darkened(0.22) if lit else GLASS
	if arch:
		_arch(x - 4, y - 5, width + 8, height + 8, DARK)
		_arch(x, y, width, height, glass)
	else:
		_block(x - 3, y - 4, width + 6, height + 9, DARK)
		_block(x, y, width, height, glass)
	var reflection := Color("#bba488") if lit else Color("#607881")
	_block(x + width / 4, y + 7, width / 3, 2, reflection.darkened(0.22))
	_block(x + width / 3, y + 10, 1, height / 3, reflection.darkened(0.30))
	_block(x + width / 2 - 1, y + 6, 2, height - 6, INK)
	_block(x + 1, y + height / 2, width - 2, 2, INK)
	_block(x - 5, y + height + 1, width + 10, 4, TRIM.darkened(0.30))
	if lit:
		_block(x + 3, y + height - 6, width - 6, 2, LAMP.darkened(0.34))


func _cornice(x: int, y: int, width: int, color := STONE) -> void:
	_block(x, y, width, 3, TRIM)
	_block(x, y + 3, width, 5, color)
	_block(x + 4, y + 8, width - 8, 5, INK)
	for dentil in range(x + 8, x + width - 8, 13):
		_block(dentil, y + 7, 6, 5, color.darkened(0.19))


func _roof(x: int, y: int, width: int, cap: int, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x - 7, y), Vector2(x + cap, y - 23),
		Vector2(x + width - cap, y - 23), Vector2(x + width + 7, y)]), color.darkened(0.38))
	for row in range(3):
		var edge := maxi(0, cap - row * cap / 3)
		for tx in range(x + edge, x + width - edge - 4, 11):
			_block(tx + row % 2 * 3, y - 20 + 7 * row, 8, 3,
				color.lightened(rng.randf_range(-0.16, 0.12)))
	_cornice(x - 6, y - 3, width + 12, color.darkened(0.35))


func _rail(x: int, y: int, width: int, color: Color) -> void:
	_block(x, y, width, 2, color.lightened(0.32))
	_block(x, y + 14, width, 2, color)
	for post in range(x + 3, x + width - 2, 8):
		_block(post, y + 2, 2, 12, color)
		_block(post - 1, y + 7, 4, 2, color.lightened(0.18))


func _door(x: int, y: int, width: int, height: int, color: Color) -> void:
	_arch(x - 4, y - 5, width + 8, height + 5, INK)
	_arch(x, y, width, height, color)
	for board in range(5, width, 7):
		_block(x + board, y + width / 2, 1, height - width / 2, DARK)
	_block(x + width / 2 - 2, y + height - 23, 3, 3, BRASS)


func _sign(x: float, y: float, width: float, text: String, field := WOOD) -> void:
	_block(x - 2, y - 2, width + 4, 23, INK)
	_block(x, y, width, 19, field)
	_block(x + 2, y + 1, width - 4, 1, BRASS.darkened(0.30))
	draw_string(ThemeDB.fallback_font, Vector2(x + 4, y + 14), text,
		HORIZONTAL_ALIGNMENT_CENTER, width - 8, FONT_SIZE, Color("#c5b49e"))


func _lamp(x: float, y: float, streetlight := false) -> void:
	var pole := 444.0 if streetlight else y + 19.0
	_block(x - 2, y + 3, 4, pole - y - 3, INK)
	_block(x - 1, y + 8, 1, pole - y - 8, IRON)
	draw_texture_rect(glow, Rect2(x - 49, y - 46, 98, 98), false)
	var cone := PackedVector2Array([Vector2(x - 7, y + 2), Vector2(x + 7, y + 2),
		Vector2(x + 62, y + 130), Vector2(x - 62, y + 130)])
	draw_polygon(cone, PackedColorArray([Color(0.9, 0.68, 0.44, 0.17), Color(0.9, 0.68, 0.44, 0.17),
		Color(0.9, 0.68, 0.44, 0.0), Color(0.9, 0.68, 0.44, 0.0)]))
	_block(x - 9, y - 4, 18, 3, INK)
	_block(x - 6, y - 1, 12, 8, LAMP.darkened(0.22))
	_block(x - 3, y + 1, 6, 5, LAMP)
	_block(x - 7, y + 7, 14, 2, INK)


func _colonial(x: int, y: int, width: int, tint: Color) -> void:
	_wall(x, y, width, 444 - y, tint)
	_roof(x, y, width, 23, Color("#70524c"))
	_wall(x, 398, width, 46, STONE.darkened(0.2), true)
	for column in range(x + 18, x + width - 45, 66):
		_window(column, y + 28, 31, 49, rng.randf() < 0.35)
		_rail(column - 8, y + 65, 47, WOOD)
	var doorway := x + width / 2 - 23
	_door(doorway, 370, 46, 74, WOOD if x % 2 == 0 else Color("#43534e"))
	_window(x + 13, 371, 28, 39, rng.randf() < 0.4)
	if width > 178:
		_window(x + width - 56, 369, 30, 41, rng.randf() < 0.4)
	for detail in range(x + 7, x + width - 8, 23):
		var y_mark := y + 121 + rng.randi_range(-22, 24)
		_block(detail, y_mark, rng.randi_range(3, 10), 2, tint.darkened(0.26))


func _church(x: int, width: int, top: int, tint: Color, sanctuary := false) -> void:
	var middle := x + width / 2
	var shaft := width / 5
	var y := top + 112
	_wall(x + 15, y, width - 30, 444 - y, tint, true)
	_cornice(x + 5, y, width - 10)
	draw_colored_polygon(PackedVector2Array([Vector2(middle - 79, y), Vector2(middle, top + 38),
		Vector2(middle + 79, y)]), tint.darkened(0.24))
	draw_polyline(PackedVector2Array([Vector2(middle - 87, y), Vector2(middle, top + 31),
		Vector2(middle + 87, y)]), TRIM, 4)
	if sanctuary:
		_block(middle - 4, top + 8, 8, 26, STONE)
		_block(middle - 11, top + 18, 22, 4, STONE)
	for tower in [x + 22, x + width - shaft - 22]:
		_wall(tower, top + 22, shaft, 422 - top, tint.darkened(0.17), true)
		_cornice(tower - 4, top + 33, shaft + 8)
		_roof(tower - 4, top + 23, shaft + 8, shaft / 2, Color("#63606b"))
		_window(tower + shaft / 2 - 12, top + 52, 24, 40, true, true)
		for j in range(top + 116, 400, 48):
			_block(tower + 5, j, shaft - 10, 2, tint.lightened(0.12))
	_door(middle - 46, 304, 92, 140, WOOD)
	_window(middle - 26, 224, 52, 53, true, true)
	for door_x in [middle - 126, middle + 83]:
		_door(door_x, 365, 40, 79, DARK)
		_lamp(door_x - 10, 348)
	_cornice(x + 13, 288, width - 26)
	_sign(middle - 63, 415, 126, "SANTUARIO" if sanctuary else "SAN FRANCISCO")


func _candelaria() -> void:
	var x := 0
	while x < span:
		if x >= 2400 and x < 2470:
			_church(x, 440, 111, Color("#8a8072"))
			x += 440
			continue
		var width := mini(197 + posmod(x, 49), span - x)
		if x < 2400 and x + width >= 2400:
			width = 2400 - x
		if width > 86:
			_colonial(x, rng.randi_range(213, 270), width - 10, WALL[posmod(x / 13, WALL.size())])
			if x % 4 == 0:
				_lamp(x + 57, 357)
		else:
			_wall(x, 332, width, 112, STONE, true)
		x += width
	_sign(131, 368, 145, "CALLE DEL EMBUDO")
	_sign(1220, 361, 101, "CALLE 11")


func _republican(x: int, y: int, width: int, tint: Color) -> void:
	_wall(x, y, width, 444 - y, tint, true)
	_cornice(x, y - 5, width)
	_cornice(x, 349, width, tint.darkened(0.28))
	for column in range(x + 21, x + width - 45, 59):
		_block(column - 9, y + 20, 6, 129, tint.darkened(0.19))
		for row in range(y + 23, 326, 58):
			_window(column, row, 28, 35, rng.randf() < 0.35, true)
		_door(column - 6, 370, 40, 74, WOOD)
		_rail(column - 8, 321, 45, IRON)


func _septima() -> void:
	for x in range(0, span, 248):
		var width := mini(244, span - x)
		if width < 72:
			_wall(x, 328, width, 116, STONE)
			continue
		_republican(x, rng.randi_range(155, 210), width, WALL[(x / 248 + 1) % WALL.size()])
		if x % 496 == 0:
			_lamp(x + 175, 336, true)
	for stall in [[145, "TINTO"], [639, "RELOJERÍA"], [1264, "PASO PEATONAL"],
		[1680, "LIBRERÍA"], [2191, "TINTO"], [2780, "CARRERA 7"]]:
		var at: int = stall[0]
		_block(at - 6, 389, 112, 5, INK)
		_block(at + 14, 394, 6, 50, WOOD)
		_block(at + 85, 394, 6, 50, WOOD)
		_sign(at, 367, 100, stall[1])
		if stall[1] == "TINTO":
			for bottle in 3:
				_block(at + 31 + 13 * bottle, 373, 6, 15, Color("#8d6a63"))


func _transporte() -> void:
	for x in range(0, span, 172):
		var width := mini(170, span - x)
		_wall(x, 313 if x < 2160 else 254, width, 131 if x < 2160 else 190, Color("#434954"), true)
		if x >= 2160 and width > 65:
			_door(x + 19, 322, width - 40, 122, INK)
		if x % 344 == 0 and width > 65:
			_window(x + 12, 336, 38, 34, true)
	_block(130, 272, 2110, 11, INK)
	_block(130, 273, 2110, 3, IRON.lightened(0.32))
	_block(130, 377, 2110, 13, IRON.darkened(0.31))
	for x in range(139, 2240, 93):
		_block(x, 281, 7, 163, IRON)
		_block(x + 7, 291, 78, 76, Color("#45555a"))
		_block(x + 9, 292, 2, 72, Color("#7d827d"))
		_block(x + 8, 327, 76, 2, DARK)
		draw_line(Vector2(x + 14, 314), Vector2(x + 54, 292), Color("#647274"), 2)
	_block(16, 424, 2190, 4, Color("#8e8265"))
	for x in range(108, 2200, 150):
		_block(x, 425, 67, 2, Color("#4a494c"))
	_sign(330, 292, 154, "ESTACIÓN MUSEO", Color("#6c4448"))
	_sign(1520, 292, 150, "PASO ELEVADO", Color("#6c4448"))
	_sign(2500, 271, 213, "TALLER DE ARTICULADOS", Color("#6c4448"))
	for x in range(275, span - 15, 490):
		_lamp(x, 320, true)


func _office(x: int, y: int, width: int, tint: Color) -> void:
	_wall(x, y, width, 444 - y, tint, true)
	_cornice(x, y - 4, width, tint)
	for row in range(y + 26, 411, 35):
		for column in range(x + 14, x + width - 18, 27):
			_window(column, row, 15, 21, rng.randf() < 0.19)
	_door(x + width / 2 - 17, 394, 34, 50, INK)


func _nocturno() -> void:
	var x := 0
	while x < span:
		if x >= 1420 and x < 1610:
			_colpatria(x)
			x += 258
			continue
		var width := mini(148 + posmod(x * 11, 63), span - x)
		if x < 1420 and x + width > 1420:
			width = 1420 - x
		if width > 35:
			_office(x, rng.randi_range(103, 231), width - 4, WALL[3].darkened(rng.randf_range(0.06, 0.25)))
		else:
			_block(x, 352, width, 92, DARK)
		x += width
	for at in [180, 590, 1020, 1460, 1860, 2260, 2730, 3145]:
		_lamp(at, 332, true)


func _night_puddles() -> void:
	for at in [180, 590, 1020, 1460, 1860, 2260, 2730, 3145]:
		_puddle(at - 55, 462, 144)
		_puddle(at + 39, 486, 99)


func _colpatria(x: int) -> void:
	_wall(x, 50, 254, 394, Color("#62616a"), true)
	_cornice(x - 4, 78, 262)
	_block(x + 123, 3, 4, 47, IRON)
	_block(x + 122, 3, 6, 3, Color("#c37a68"))
	_block(x + 42, 33, 166, 17, DARK)
	for channel in 15:
		var rib := x + 8 + channel * 16
		_block(rib, 55, 4, 345, STONE.lightened(0.14))
		_block(rib + 5, 57, 2, 231 + posmod(channel * 9, 40), Color("#8b7787"))
		for floor_y in range(92, 394, 16):
			_block(rib + 8, floor_y, 6, 8, BRASS.darkened(0.34) if rng.randf() < 0.19 else GLASS)
	_cornice(x - 9, 397, 272)
	_sign(x + 49, 419, 157, "TORRE COLPATRIA")


func _puddle(x: int, y: int, wide: int) -> void:
	var outline := PackedVector2Array([Vector2(x, y + 3), Vector2(x + 15, y),
		Vector2(x + wide - 13, y), Vector2(x + wide, y + 4), Vector2(x + wide - 35, y + 8),
		Vector2(x + 12, y + 9)])
	draw_colored_polygon(outline, Color(0.04, 0.05, 0.10, 0.64))
	for glint in 7:
		var start := x + rng.randi_range(15, wide - 27)
		_block(start, y + rng.randi_range(1, 6), rng.randi_range(5, 14), 1,
			Color(0.49, 0.48, 0.55, 0.48 if glint != 3 else 0.74))


func _cerros() -> void:
	var points := PackedVector2Array([Vector2(0, 444)])
	for x in range(0, span + 1, 28):
		var y := 399 - sin(x * 0.003) * 47 - sin(x * 0.012) * 19
		points.append(Vector2(x, minf(437.0, roundf(y))))
	points.append(Vector2(span, 444))
	draw_colored_polygon(points, Color("#303d3c"))
	for x in range(0, span - 55, 117):
		var height := rng.randi_range(58, 156)
		if x < 2600 or x > 3280:
			_tree(x + rng.randi_range(-4, 13), 444, height)
		if x % 351 == 0 and x < 2390:
			_wall(x + 18, 400, 194, 44, Color("#615b56"), true)
	for x in [38, 1277, 2055, 2410]:
		_lamp(x, 369, true)
	_church(2810, 499, 69, Color("#918985"), true)
	_wall(1125, 318, 205, 126, Color("#77706c"), true)
	_roof(1118, 316, 219, 32, Color("#694e50"))
	_door(1198, 380, 57, 64, WOOD)
	_sign(1144, 338, 153, "ESTACIÓN DEL CERRO")
	_sign(2260, 388, 148, "SENDERO DEL CERRO")
	for y in [167, 176]:
		draw_polyline(PackedVector2Array([Vector2(780, y + 50), Vector2(1280, y + 17),
			Vector2(1880, y - 13), Vector2(2330, y - 30)]), INK, 2)
	for top in [Vector2(915, 206), Vector2(2180, 141)]:
		_block(top.x - 16, top.y, 35, 5, IRON)
		_block(top.x - 5, top.y + 4, 12, 440 - top.y, INK)
		_block(top.x + 4, top.y + 4, 3, 435 - top.y, IRON)


func _tree(x: int, y: int, height: int) -> void:
	var top := y - height
	draw_line(Vector2(x, y), Vector2(x + 9, top + 20), Color("#343635"), 7)
	for branch in 16:
		var at := Vector2(x + rng.randi_range(-26, 36), top + rng.randi_range(4, height * 3 / 4))
		draw_line(Vector2(x + 4, minf(y, at.y + 35)), at, Color("#293436"), 3)
		for leaf in 6:
			var offset := Vector2(rng.randi_range(-12, 12), rng.randi_range(-8, 12))
			draw_rect(Rect2(at + offset, Vector2(rng.randi_range(5, 15), rng.randi_range(3, 8))),
				Color("#414c45").lightened(rng.randf_range(-0.27, 0.17)))
