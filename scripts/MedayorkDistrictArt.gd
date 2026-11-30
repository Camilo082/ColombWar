extends Node2D

const TRAIN := 5
const CABIN := 6
const INK := Color("#22232b")
const GLASS := Color("#414d50")
const BRASS := Color("#8b795d")
const MORTAR := Color("#383039")

var kind := 0
var span := 0
var rng := RandomNumberGenerator.new()


func _draw() -> void:
	rng.seed = 1313 + kind
	match kind:
		1:
			_comuna()
		2:
			_metro()
		3:
			_metrocable()
		4:
			_night()
		TRAIN:
			_train()
		CABIN:
			_cabin()


func _block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _brick(x: int, y: int, w: int, h: int, color: Color) -> void:
	_block(x, y, w, h, MORTAR)
	for row in range(0, h, 9):
		for column in range(-9 if row % 2 else 0, w, 19):
			var left := maxi(column, 0)
			var right := mini(column + 18, w)
			_block(x + left, y + row, right - left, mini(8, h - row),
				color.lightened(rng.randf_range(-0.13, 0.13)))


func _window(x: int, y: int, w: int, h: int, lit: bool) -> void:
	_block(x - 3, y - 3, w + 6, h + 7, MORTAR)
	_block(x, y, w, h, BRASS.darkened(0.18) if lit else GLASS.darkened(0.22))
	_block(x + w / 2 - 1, y, 2, h, INK)
	_block(x, y + h / 2, w, 2, INK)
	_block(x - 4, y + h + 1, w + 8, 3, BRASS.darkened(0.35))


func _comuna() -> void:
	var tones := [Color("#76554a"), Color("#745d58"), Color("#66645b")]
	var stairs := [299, 261, 214, 178, 221, 262, 236, 193, 218, 285, 307]
	for index in stairs.size():
		var x := index * 154
		var y: int = stairs[index]
		var w := mini(154, span - x)
		_brick(x, y, w, 444 - y, tones[index % tones.size()])
		_block(x, y - 7, w, 7, INK)
		_block(x + 4, y - 7, w - 8, 2, BRASS.darkened(0.22))
		for row in range(y + 17, 396, 55):
			_window(x + 18, row, 24, 28, rng.randf() > 0.75)
			_window(x + 78, row, 30, 28, rng.randf() > 0.8)
		_block(x + 57, 397, 32, 47, INK)
	# Mural original, una barranquera entre hojas sobre el muro de la escalera.
	_block(550, 319, 236, 114, Color("#4f4a4d"))
	for index in 17:
		var x := 563 + index * 12
		var y := 415 - int(sin(index * 0.65) * 34)
		draw_line(Vector2(x, 430), Vector2(x + 7, y), Color("#8c8664"), 3)
		draw_polygon(PackedVector2Array([Vector2(x + 7, y), Vector2(x + 2, y - 11),
			Vector2(x + 16, y - 8), Vector2(x + 15, y + 4)]), PackedColorArray([Color("#637970")]))
	draw_polygon(PackedVector2Array([Vector2(591, 405), Vector2(636, 371), Vector2(645, 344),
		Vector2(690, 338), Vector2(720, 354), Vector2(686, 357), Vector2(671, 389),
		Vector2(632, 402), Vector2(610, 425)]), PackedColorArray([Color("#a29266")]))
	draw_polygon(PackedVector2Array([Vector2(624, 398), Vector2(656, 361),
		Vector2(679, 365), Vector2(656, 389)]), PackedColorArray([Color("#6e8d84")]))
	_block(681, 345, 5, 5, INK)


func _metro() -> void:
	_block(0, 277, span, 66, Color("#303738"))
	_block(0, 277, span, 5, BRASS.darkened(0.25))
	_block(0, 339, span, 5, BRASS)
	for x in range(5, span - 12, 24):
		_block(x, 332, 13, 3, Color("#55534a"))
		_block(x, 335, 13, 2, INK)
	for x in range(11, span - 16, 64):
		_block(x, 280, 2, 48, INK)
		_block(x + 2, 280, 2, 48, Color("#555950"))
	for x in range(24, span - 80, 138):
		_block(x, 336, 26, 108, Color("#4b4d47"))
		_block(x + 3, 340, 4, 104, Color("#656359"))
		_block(x + 26, 348, 38, 5, INK)
		draw_line(Vector2(x + 26, 374), Vector2(x + 64, 349), INK, 5)
	_block(478, 211, 845, 21, INK)
	_block(478, 213, 845, 4, BRASS)
	for x in range(501, 1320, 120):
		_block(x, 232, 5, 46, BRASS.darkened(0.25))
		_block(x + 12, 234, 85, 39, GLASS.darkened(0.21))
	_block(770, 242, 253, 24, Color("#3d5149"))
	draw_string(ThemeDB.fallback_font, Vector2(789, 259), "METRO  /  ANDÉN", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#c5b69c"))


func _train() -> void:
	for car in 2:
		var x := car * 250
		_block(x, -7, 238, 45, INK)
		_block(x + 3, -3, 232, 35, Color("#83918b"))
		_block(x + 3, 23, 232, 4, Color("#536f5e"))
		for window in 6:
			_block(x + 8 + window * 38, 3, 30, 17, Color("#52635e"))
			_block(x + 9 + window * 38, 4, 28, 2, Color("#928b73"))
		_block(x + 7, 27, 7, 3, BRASS)


func _metrocable() -> void:
	for y in [135, 146]:
		draw_polyline(PackedVector2Array([Vector2(0, y + 20), Vector2(350, y + 4),
			Vector2(850, y + 28), Vector2(1330, y), Vector2(span, y + 52)]), INK, 3)
	for x in [333, 1313]:
		_block(x, 138, 22, 306, INK)
		_block(x + 2, 153, 4, 286, BRASS.darkened(0.25))
		for y in range(170, 430, 26):
			draw_line(Vector2(x + 3, y), Vector2(x + 20, y + 20), BRASS.darkened(0.34), 2)
		_block(x - 39, 138, 96, 7, INK)
	for x in [36, 1040]:
		_brick(x, 336, 173, 108, Color("#6b655a"))
		_block(x - 7, 327, 187, 9, INK)
		_window(x + 20, 350, 55, 39, true)


func _cabin() -> void:

	_block(23, -3, 76, 5, BRASS)
	_block(4, 2, 115, 66, INK)
	_block(9, 8, 104, 56, Color("#666f63"))
	for x in [13, 45, 77]:
		_block(x, 11, 29, 42, GLASS.darkened(0.55))
		_block(x, 12, 28, 2, GLASS.lightened(0.25))
	_block(9, 55, 104, 4, BRASS)


func _night() -> void:
	for x in range(0, span, 136):
		var width := mini(133, span - x)
		var y := rng.randi_range(127, 278)
		if x > 1400:
			y -= 50
		_brick(x, y, width, 444 - y, Color("#49434d"))
		_block(x, y - 8, width, 8, INK)
		for row in range(y + 24, 409, 43):
			for column in range(15, width - 25, 34):
				_window(x + column, row, 16, 22, rng.randf() > 0.85)
		if width > 80:
			_block(x + 51, 402, 32, 42, INK)
	_brick(1453, 83, 284, 361, Color("#45424d"))
	_block(1440, 79, 311, 9, INK)
	_block(1565, 38, 61, 41, INK)
	_block(1593, 10, 4, 29, INK)
	_block(1592, 9, 6, 3, BRASS)
	for x in range(1470, 1724, 53):
		_block(x, 90, 6, 354, MORTAR)
		for y in range(116, 392, 46):
			_window(x + 18, y, 20, 30, y == 162 or y == 254)
	_block(1461, 329, 268, 30, INK)
	draw_string(ThemeDB.fallback_font, Vector2(1490, 350), "TORRE DEL VALLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BRASS)
