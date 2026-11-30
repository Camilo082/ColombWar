extends "res://scripts/BogothamDistrict.gd"

const PALM := preload("res://assets/levels/caribe/palm.png")
const MARKET := preload("res://assets/levels/plaza_estacion_v1/puesto_mercado.png")
const CORAL := Color("#a4977c")
const SALT := Color("#8d8780")
const VERDIGRIS := Color("#4f6460")


func _draw() -> void:
	rng.seed = 706 + kind
	match kind:
		0: _streets()
		1: _market()
		2: _harbor()
		3: _walls()


func _streets() -> void:
	for x in range(0, span - 90, 248):
		var width := mini(238, span - x)
		_colonial(x, rng.randi_range(192, 252), width, [CORAL, SALT, Color("#92776d")][x / 248 % 3])
		if x % 496 == 0:
			_lamp(x + 160, 349)
		if x % 744 == 0:
			_palm(x + 209, 444, 108)
	_church(2310, 521, 96, CORAL)
	_sign(2525, 415, 125, "EL ATRIO")
	_sign(91, 360, 176, "CALLES DE GETSEMANÍ")


func _market() -> void:
	for x in range(0, span - 125, 276):
		var width := mini(span - x, 275)
		_wall(x, 271 - posmod(x, 41), width, 173 + posmod(x, 41), SALT, true)
		_cornice(x, 272 - posmod(x, 41), width, CORAL.darkened(0.32))
		for column in [x + 19, x + 107, x + 192]:
			_arch(column, 307, 69, 137, Color("#4a4244"))
			_window(column + 11, 337, 46, 51, column % 3 == 0, true)
		if x % 552 == 0:
			draw_texture_rect(MARKET, Rect2(x + 67, 444 - MARKET.get_height() * 0.54,
				MARKET.get_width() * 0.54, MARKET.get_height() * 0.54), false, Color("#968879"))
			_lamp(x + 49, 344, true)
		if x % 828 == 0:
			_textiles(x + 134, 355)
	_sign(260, 307, 176, "MERCADO DE OFICIOS")
	_sign(1790, 306, 126, "CUEROS Y TAMBORES")
	_sign(3200, 306, 174, "PASO A LA ADUANA")


func _textiles(x: int, y: int) -> void:
	_block(x, y - 2, 134, 4, WOOD)
	for tassel in 17:
		var start := x + tassel * 7
		var tint: Color = [Color("#716960"), Color("#93765d"), VERDIGRIS][tassel % 3]
		_block(start, y + 2, 7, 32 + posmod(tassel * 7, 9), tint)
		for step in 4:
			_block(start, y + 4 + step * 6, 5, 2, tint.lightened(0.23))
	for hat in 3:
		var center := Vector2(x + 18 + hat * 42, y + 55)
		draw_set_transform(center, 0, Vector2(1, 0.44))
		for ring in [15, 12, 9, 7]:
			draw_circle(Vector2.ZERO, ring, CORAL if ring in [15, 9] else WOOD.darkened(0.24))
		draw_set_transform(Vector2.ZERO)


func _harbor() -> void:
	for x in range(0, span - 200, 630):
		_boat(x + 14, 342, 0.95 + posmod(x, 4) * 0.04)
		if x % 1260 == 0:
			_crane(x + 352)
	for x in range(0, span - 28, 78):
		_block(x, 417, 14, 26, WOOD.darkened(0.35))
		_block(x - 1, 417, 16, 3, CORAL.darkened(0.42))
		draw_line(Vector2(x + 13, 427), Vector2(x + 40, 435), WOOD, 2)
		draw_line(Vector2(x + 40, 435), Vector2(x + 78, 427), WOOD, 2)
	for x in [528, 1640, 2590, 3820]:
		_lamp(x, 339, true)
	_sign(320, 399, 163, "MUELLE DE LA BAHÍA")
	_sign(2820, 399, 154, "BODEGA DE CABOTAJE")


func _boat(x: float, y: float, ratio: float) -> void:
	draw_set_transform(Vector2(x, y), 0, Vector2.ONE * ratio)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 20), Vector2(354, 20),
		Vector2(326, 68), Vector2(39, 65)]), Color("#333645"))
	for row in range(31, 63, 5):
		var inset := roundi((row - 20.0) * 0.72)
		_block(inset + 8, row, 338 - inset * 2, 2, Color("#4b4950"))
		for rivet in range(inset + 15, 337 - inset, 21):
			_block(rivet, row + 2, 2, 1, Color("#85716a"))
	for board in 17:
		_block(30 + board * 17, 27, 16, 3, Color("#785751"))
	_block(59, -24, 113, 44, Color("#767670"))
	_block(53, -29, 127, 7, WOOD)
	_block(19, 19, 324, 4, CORAL.darkened(0.2))
	for pane in 4:
		_block(68 + pane * 24, -15, 17, 16, GLASS)
		_block(70 + pane * 24, -14, 11, 2, Color("#a8a599"))
	_rail(177, 3, 149, WOOD)
	_block(193, -8, 41, 17, Color("#766a53"))
	_block(241, -11, 37, 20, Color("#65544e"))
	_block(282, -4, 27, 13, Color("#7d725f"))
	for mast in [95, 249]:
		_block(mast, -99, 4, 119, WOOD)
		draw_line(Vector2(mast + 2, -96), Vector2(mast + 68, 17), Color("#776756"), 1)
	draw_line(Vector2(97, -85), Vector2(250, -92), WOOD, 2)
	draw_set_transform(Vector2.ZERO)


func _crane(x: int) -> void:
	var base := Vector2(x, 444)
	var hinge := base + Vector2(0, -162)
	var tip := hinge + Vector2(-166, -81)
	draw_line(base, hinge, IRON.darkened(0.27), 28)
	draw_line(base - Vector2(7, 4), hinge - Vector2(7, 0), IRON.lightened(0.12), 4)
	draw_line(hinge, tip, IRON, 9)
	draw_line(hinge + Vector2(0, 27), tip, IRON.darkened(0.11), 6)
	for i in range(1, 7):
		var a := hinge.lerp(tip, i / 7.0)
		var b := (hinge + Vector2(0, 27)).lerp(tip, (i - 1) / 7.0)
		draw_line(a, b, INK, 2)
	draw_line(tip, tip + Vector2(0, 93), WOOD, 2)
	_block(tip.x - 4, tip.y + 92, 8, 7, BRASS)


func _walls() -> void:
	for x in range(0, span - 45, 304):
		var width := mini(span - x, 304)
		var top := 258 - posmod(x / 304, 3) * 27
		if x < 1520:
			top += 53
		_wall(x, top, width, 444 - top, CORAL, true)
		_cornice(x, top - 9, width, SALT)
		for slit in range(x + 27, x + width - 24, 55):
			_block(slit, top + 37, 5, 24, DARK)
		for pier in range(x + 12, x + width - 10, 108):
			draw_colored_polygon(PackedVector2Array([Vector2(pier, top + 35), Vector2(pier + 21, top + 35),
				Vector2(pier + 37, 444), Vector2(pier - 10, 444)]), Color(0.18, 0.15, 0.17, 0.32))
		if x % 912 == 0:
			_wall(x + 67, top - 84, 54, 90, CORAL, true)
			_arch(x + 64, top - 113, 58, 40, SALT)
			_block(x + 92, top - 61, 8, 25, DARK)
			_lamp(x + 47, 357, true)
		if x % 1216 == 0:
			_palm(x + 251, 444, 135)
	_sign(1540, 369, 202, "BALUARTE DE SAN FELIPE")
	_sign(span - 453, 371, 206, "PLAZA DEL DISCURSO")


func _palm(x: float, y: float, size_y: float) -> void:
	var size := PALM.get_size() / PALM.get_height() * size_y
	draw_texture_rect(PALM, Rect2(Vector2(x - size.x / 2, y - size.y), size),
		false, Color("#979984"))
