extends Control

const ROOT := "res://assets/levels/plaza_estacion_v1/"
const SKY_COLORS := [Color("#483363"), Color("#704675"), Color("#a85f82"),
	Color("#d8848b"), Color("#eda286"), Color("#f8be80"), Color("#ffd396")]
const FAR_RIDGE := [78, 69, 64, 58, 64, 51, 61, 55, 67, 73, 61, 52, 60, 56, 71, 76, 72]
const MID_RIDGE := [87, 84, 90, 82, 75, 80, 93, 91, 96, 80, 74, 83, 90, 86, 96, 90, 82]
const NEAR_RIDGE := [111, 103, 106, 100, 106, 108, 104, 110, 105, 116, 112, 104, 100, 109, 115, 108, 98]
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const PAVING := preload("res://assets/levels/campaign_art/plaza_paving.png")
const FLAG := preload("res://assets/levels/congreso_art/pieces/flag.png")
const WALL := preload("res://assets/levels/congreso_art/pieces/stone.png")
const BRICK := preload("res://assets/levels/congreso_art/pieces/ledge.png")

var sunset: ImageTexture
var cloud: ImageTexture
var ambience := 0.0
var gallery := false
var pieces: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for name in ["iglesia", "casa_colonial", "arbol", "farol", "puesto_mercado", "fuente"]:
		pieces[name] = load(ROOT + name + ".png") as Texture2D
	resized.connect(queue_redraw)
	if not gallery:
		sunset = _make_sunset()
		cloud = _make_cloud()
		_start_ambience()
	queue_redraw()


func _start_ambience() -> void:
	var clock := Timer.new()
	clock.wait_time = 0.1
	add_child(clock)
	clock.timeout.connect(_animate_ambience)
	clock.start()


func _draw() -> void:
	var ratio := size / Vector2(960, 720)
	var cover := maxf(ratio.x, ratio.y)
	draw_set_transform((size - Vector2(960,720) * cover) * 0.5, 0, Vector2.ONE * cover)
	if gallery:
		for y in range(0, 720, 76):
			for x in range(0, 960, 110):
				draw_texture_rect(WALL, Rect2(x, y, 110, 76), false, Color("#52434d"))
		draw_texture_rect(BRICK, Rect2(0, 104, 960, 35), false, Color("#b8947a"))
		draw_texture_rect(BRICK, Rect2(0, 600, 960, 35), false, Color("#b8947a"))
		return
	if sunset == null:
		return
	draw_texture_rect(sunset, Rect2(0, 0, 960, 720), false)
	_draw_clouds()
	for y in range(630, 720, 64):
		for x in range(0, 960, 128):
			draw_texture_rect(PAVING, Rect2(x, y, 128, 64), false, Color("#c0a09a"))
	_stamp("iglesia", Vector2(315, 642), 0.93, Color("#ffe4bd"))
	_stamp("casa_colonial", Vector2(-102, 651), 1.02, Color("#ffdfc4"))
	_stamp("casa_colonial", Vector2(777, 664), 0.92, Color("#f5c9b6"))
	_stamp("fuente", Vector2(652, 697), 0.53)
	_stamp("puesto_mercado", Vector2(36, 674), 0.65)
	_stamp("arbol", Vector2(-129, 714), 0.78, Color("#f2d6b2"))
	_stamp("arbol", Vector2(777, 730), 0.71, Color("#e9c3b3"))
	_stamp("farol", Vector2(166, 699), 0.58)
	_draw_flag()
	draw_rect(Rect2(0, 0, 960, 720), Color(0.13, 0.045, 0.14, 0.11))
	_draw_plaza_lights()


func _animate_ambience() -> void:
	ambience += 0.1
	queue_redraw()


func _make_sunset() -> ImageTexture:
	var art := Image.create_empty(240, 180, false, Image.FORMAT_RGBA8)
	for y in range(180):
		var band := minf(y / 16.0, 5.99)
		var index := floori(band)
		var fraction := fposmod(band, 1.0)
		var lower: Color = SKY_COLORS[index].lerp(SKY_COLORS[index + 1], floorf(fraction * 5.0) / 5.0)
		var upper: Color = SKY_COLORS[index].lerp(SKY_COLORS[index + 1], ceilf(fraction * 5.0) / 5.0)
		for x in range(240):
			var dither: float = BAYER[(x % 4) + (y % 4) * 4] / 16.0
			var color := upper if fposmod(fraction * 5.0, 1.0) > dither else lower
			var sun_distance := Vector2(x - 164, y - 56).length()
			if sun_distance < 20.0:
				color = Color("#ffe3a0") if y < 58 else Color("#ffc384")
			elif sun_distance < 31.0:
				color = color.lerp(Color("#ffd095"), 0.15 if dither < 0.5 else 0.10)
			var far_y := _ridge_height(FAR_RIDGE, x)
			var mid_y := _ridge_height(MID_RIDGE, x)
			var near_y := _ridge_height(NEAR_RIDGE, x)
			if y >= far_y:
				color = Color("#896789") if y - far_y < 8 + x % 5 else Color("#795677")
			if y >= mid_y:
				color = Color("#666180") if y - mid_y < 7 + x % 4 else Color("#564e70")
			if y >= near_y - (x * 13 % 7) / 2:
				color = Color("#49475c") if y < near_y + 5 else Color("#3a374e")
			art.set_pixel(x, y, color)
	return ImageTexture.create_from_image(art)


func _ridge_height(points: Array, x: int) -> int:
	var segment := x / 15.0
	var index := floori(segment)
	var ripple := x * 7 % 11 / 5
	return roundi(lerpf(points[index], points[index + 1], fposmod(segment, 1.0))) + ripple


func _make_cloud() -> ImageTexture:
	var art := Image.create_empty(76, 20, false, Image.FORMAT_RGBA8)
	for y in range(20):
		for x in range(76):
			var point := Vector2(x, y)
			var belly := (point - Vector2(38, 12)) / Vector2(36, 6)
			var crest := (point - Vector2(29, 9)) / Vector2(16, 6)
			var tail := (point - Vector2(51, 10)) / Vector2(14, 4)
			if minf(belly.length_squared(), minf(crest.length_squared(), tail.length_squared())) <= 1.0:
				var color := Color("#b47089") if y < 11 else Color("#eeac9a")
				if y >= 15 or (y >= 12 and (x + y) % 7 == 0):
					color = Color("#ffd299")
				art.set_pixel(x, y, color)
	return ImageTexture.create_from_image(art)


func _draw_clouds() -> void:
	for index in range(4):
		var extent := Vector2(300 - index * 38, 68 - index * 8)
		var x := floorf(fposmod(ambience * (2.2 + index * 0.6) + [10, 407, 740, 258][index], 1260.0) / 2.0) * 2.0 - 145.0
		var y: float = [46, 86, 38, 130][index]
		draw_texture_rect(cloud, Rect2(Vector2(x, y), extent), false, Color(1, 0.93, 0.98, 0.72))


func _draw_flag() -> void:
	var source := FLAG.get_size()
	for row in range(16):
		var shift := roundf(sin(ambience * 2.0 + row * 0.47) * row * 0.22)
		var slice := source.y / 16.0
		draw_texture_rect_region(FLAG, Rect2(43 + shift, 47 + row * 7.75, 84, 7.75),
			Rect2(0, row * slice, source.x, slice))


func _draw_plaza_lights() -> void:
	for window in [Vector2(93, 399), Vector2(126, 399), Vector2(509, 506),
			Vector2(623, 505), Vector2(707, 456)]:
		draw_rect(Rect2(window, Vector2(3, 10)), Color(0.99, 0.56, 0.20, 0.45))
		draw_rect(Rect2(window + Vector2(3, 3), Vector2(2, 6)), Color(1.0, 0.78, 0.40, 0.25))
	var flicker := 0.85 + sin(ambience * 4.0) * 0.15
	for lamp in [Vector2(188, 547), Vector2(211, 524), Vector2(240, 548), Vector2(194, 361)]:
		for ring in [12, 8, 4].slice(0, DisplayPreferences.detail("lights")):
			draw_circle(lamp, ring, Color(1.0, 0.62, 0.20, flicker * 0.09))
		draw_rect(Rect2(lamp - Vector2(1, 2), Vector2(2, 4)), Color(1, 0.83, 0.46, flicker * 0.85))
	for index in range(9):
		var drop := fposmod(ambience * 18.0 + index * 6.0, 35.0)
		var side := -1.0 if index % 2 == 0 else 1.0
		var point := Vector2(741 + side * (9 + index * 2 + drop * 0.35), 551 + drop + index * 2)
		draw_rect(Rect2(point.round(), Vector2(2, 3)), Color(0.67, 0.89, 1.0, 0.68))


func _stamp(key: String, foot: Vector2, zoom: float, tint := Color.WHITE) -> void:
	var texture := pieces[key]
	var extent := texture.get_size() * zoom
	draw_texture_rect(texture, Rect2(foot - Vector2(0, extent.y), extent), false, tint)
