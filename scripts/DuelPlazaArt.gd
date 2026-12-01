extends "res://scripts/ColonialMenuArt.gd"

const CRATE := preload("res://assets/levels/plaza_estacion_v1/caja.png")
const STONE := preload("res://assets/levels/plaza_estacion_v1/muro.png")
const LEDGE := preload("res://assets/levels/congreso_art/pieces/ledge.png")
const COFFEE_HILLS := preload("res://assets/levels/reino_cafe/correccion/montana.png")
const COFFEE_FARM := preload("res://assets/levels/reino_cafe/correccion/finca.png")
const COFFEE_FLOOR := preload("res://assets/levels/reino_cafe/correccion/suelo.png")
const FAROLES := preload("res://assets/levels/campaign_art/faroles_panorama.png")
const TERRACE := preload("res://assets/levels/campaign_art/faroles_paving.png")
const TERRACE_EDGE := preload("res://assets/levels/campaign_art/faroles_platform_edge.png")
const SUNSET_BOUNDS := Rect2(-60, -286, 1560, 826)
const LEAF_COLORS := [Color("#bd9d50"), Color("#8b8f46"), Color("#e2b262")]

var street: Node2D
var stage_index := 0
var coffee_fighters: Array[Node]
var impacts: Dictionary
var coffee_time := 0.0


func _ready() -> void:
	street = get_parent().get_node("Street")
	if stage_index == 0:
		super()
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	if stage_index == 1:
		_start_ambience()
	queue_redraw()


func _draw() -> void:
	if stage_index == 2:
		_draw_coffee()
		return
	if stage_index == 1:
		_draw_faroles()
		return
	if sunset == null:
		return
	draw_texture_rect(sunset, SUNSET_BOUNDS, false, Color("#c7b8cd"))
	_draw_arena_clouds()
	_stamp("iglesia", Vector2(373, 426), 1.30, Color("#edc4a6"))
	_stamp("casa_colonial", Vector2(-65, 429), 1.10, Color("#f4bda0"))
	_stamp("casa_colonial", Vector2(1045, 429), 1.13, Color("#d7bdce"))
	_stamp("casa_colonial", Vector2(218, 430), 0.77, Color("#e8ca9b"))
	_stamp("casa_colonial", Vector2(964, 430), 0.78, Color("#d1cec1"))
	_stamp("puesto_mercado", Vector2(66, 431), 0.71, Color("#dbbaa9"))
	_stamp("fuente", Vector2(647, 425), 0.40, Color("#b9a8b6"))
	_stamp("arbol", Vector2(-91, 437), 1.10, Color("#cfb7a6"))
	_stamp("arbol", Vector2(1180, 437), 1.12, Color("#c9b3ba"))
	for x in [241, 1030]:
		_stamp("farol", Vector2(x, 439), 0.76, Color("#fff2c5"))
		_draw_light(Vector2(x + 76, 185))
	_draw_banner(Vector2(111, 5), 0.0)
	_draw_banner(Vector2(1248, 5), 1.9)
	_draw_leaves()
	draw_rect(Rect2(-60, -286, 1560, 730), Color(0.09, 0.07, 0.12, 0.17))
	_draw_surfaces()


func _process(delta: float) -> void:
	if stage_index == 2:
		coffee_time += delta
		queue_redraw()


func set_coffee_fighters(fighters: Array[Node]) -> void:
	coffee_fighters = fighters
	for fighter in fighters:
		fighter.damaged.connect(func() -> void:
			impacts[fighter] = [fighter.global_position - Vector2(0, 11), coffee_time]
		)


func _draw_coffee() -> void:
	draw_rect(Rect2(-90, -290, 1620, 730), Color("#607978"))
	draw_texture_rect(COFFEE_HILLS, Rect2(-170, -240, 1780, 680), false, Color("#99ada0"))
	draw_texture_rect(COFFEE_FARM, Rect2(50, 21, 1340, 426), false, Color("#c3b8a0"))
	draw_rect(Rect2(-30, 360, 1500, 84), Color("#42392d45"))
	for x in range(0, 1440, 120):
		draw_texture_rect(COFFEE_FLOOR, Rect2(x, 444, 120, 96), false, Color("#b4a18b"))
		draw_rect(Rect2(x, 449, 120, 91), Color("#34292128"))
	draw_rect(Rect2(0, 444, 1440, 2), Color("#ba996b"))
	var surfaces: Array[Rect2] = [_surface("Ground")]
	for name in ["Catwalk", "SideWalk"]:
		var deck := _surface(name)
		surfaces.append(deck)
		var bottom := 444.0
		for x in [deck.position.x + 13, deck.end.x - 18]:
			var y := deck.end.y
			draw_rect(Rect2(x - 4, bottom - 8, 22, 8), Color("#453e33"))
			draw_rect(Rect2(x, y, 12, bottom - y - 7), Color("#382b23"))
			draw_rect(Rect2(x + 2, y, 3, bottom - y - 7), Color("#957350"))
			for grain in range(int(y) + 7, int(bottom) - 14, 13):
				draw_rect(Rect2(x + 6 + grain % 3, grain, 1, 5), Color("#755639"))
			draw_rect(Rect2(x + 4, y + 6, 3, 3), Color("#c2a275"))
			draw_rect(Rect2(x + 4, bottom - 16, 3, 3), Color("#8b8b71"))
			var inner := 35.0 if x < deck.get_center().x else -35.0
			draw_line(Vector2(x + 6, y + 35), Vector2(x + 6 + inner, y), Color("#634832"), 6)
		draw_rect(deck, Color("#382922"))
		for offset in range(0, ceili(deck.size.x), 32):
			var width := minf(32.0, deck.size.x - offset)
			draw_texture_rect(TERRACE_EDGE, Rect2(deck.position + Vector2(offset, 2), Vector2(width, deck.size.y - 2)), false, Color("#cb9b65"))
		draw_rect(Rect2(deck.position, Vector2(deck.size.x, 2)), Color("#e5b979"))
	for name in ["LeftObstacle", "RightObstacle"]:
		var crate := _surface(name)
		surfaces.append(crate)
		draw_texture_rect(CRATE, crate, false, Color("#be9464"))
		draw_rect(Rect2(crate.position, Vector2(crate.size.x, 2)), Color("#e5b979"))
	for fighter in coffee_fighters:
		if fighter.health <= 0:
			continue
		var foot: Vector2 = fighter.global_position + Vector2(0, 24)
		var y := 444.0
		for surface in surfaces:
			if foot.x >= surface.position.x and foot.x < surface.end.x and foot.y <= surface.position.y + 3:
				y = minf(y, surface.position.y)
		var opacity := clampf(0.50 - (y - foot.y) * 0.004, 0.0, 0.55)
		draw_set_transform(Vector2(foot.x, y).round(), 0.0, Vector2(1, 0.24))
		draw_circle(Vector2.ZERO, 17, Color(0.05, 0.04, 0.03, opacity))
		draw_set_transform(Vector2.ZERO)
	for fighter in impacts.keys():
		var impact: Array = impacts[fighter]
		var age := (coffee_time - float(impact[1])) / 0.16
		if age >= 1.0:
			impacts.erase(fighter)
			continue
		var center: Vector2 = impact[0]
		for ray in range(7):
			var direction := Vector2.from_angle(TAU * ray / 7.0)
			draw_line((center + direction * (19 + age * 21)).round(),
				(center + direction * (28 + age * 22)).round(), Color(1, 0.77, 0.42, 1 - age), 2)


func _draw_faroles() -> void:
	var panorama_width := 1480.0
	var panorama_height := panorama_width * FAROLES.get_height() / FAROLES.get_width()
	draw_texture_rect(FAROLES, Rect2(-20, 444 - panorama_height, panorama_width, panorama_height),
		false, Color("#d8cbe3"))
	for name in ["Catwalk", "SideWalk"]:
		var terrace := _surface(name)
		for inset: float in [12.0, terrace.size.x - 33.0]:
			var support := terrace.position + Vector2(inset, terrace.size.y)
			draw_texture_rect(STONE, Rect2(support, Vector2(21, 444.0 - support.y)),
				true, Color("#807189"))
		draw_texture_rect(STONE, terrace, false, Color("#856778"))
		draw_texture_rect(LEDGE, Rect2(terrace.position - Vector2(0, 1), Vector2(terrace.size.x, 19)),
			false, Color("#ffd4a2"))
		draw_rect(Rect2(terrace.position, Vector2(terrace.size.x, 2)), Color("#f3ce91"))
	for x in range(0, 1440, 120):
		draw_texture_rect(TERRACE_EDGE, Rect2(x, 444, 120, 18), false)
		draw_texture_rect(TERRACE, Rect2(x, 462, 120, 78), false, Color("#b5a0b7"))
	for name in ["LeftObstacle", "RightObstacle"]:
		draw_texture_rect(CRATE, _surface(name), false, Color("#d7b8a0"))
	_draw_leaves()


func _draw_arena_clouds() -> void:
	for index in range(5):
		var x := floorf(fposmod(ambience * (3.0 + index * 0.7) + index * 332.0, 1730.0))
		var y := -241 + (index * 39) % 125
		var extent := Vector2(290 - 27 * (index % 3), 67 - 8 * (index % 3))
		draw_texture_rect(cloud, Rect2(Vector2(x - 267, y), extent), false, Color(1.0, 0.95, 0.97, 0.66))


func _draw_banner(origin: Vector2, phase: float) -> void:
	var source := FLAG.get_size()
	var source_height := source.y / 16.0
	for row in range(16):
		var shift := roundf(sin(ambience * 2.3 + phase + row * 0.46) * row * 0.24)
		draw_texture_rect_region(FLAG,
			Rect2(origin + Vector2(shift, row * 7), Vector2(78, 7)),
			Rect2(0, row * source_height, source.x, source_height))


func _draw_light(at: Vector2) -> void:
	var flicker := 0.10 + sin(ambience * 4.5 + at.x) * 0.025
	for radius in [23, 16, 10]:
		draw_circle(at, radius, Color(1.0, 0.63, 0.26, flicker))
	draw_rect(Rect2(at - Vector2(2, 3), Vector2(4, 6)), Color("#ffcf7c"))


func _draw_leaves() -> void:
	for index in range(12):
		var edge := 45.0 if index < 6 else 1198.0
		var x := edge + fposmod(float(index * 29) + ambience * (8 + index % 3), 180.0)
		var y := 220.0 + fposmod(index * 37.0 + ambience * 11.0, 171.0)
		y += sin(ambience * 2.0 + index) * 7.0
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(3, 2)), LEAF_COLORS[index % 3])


func _draw_surfaces() -> void:
	draw_rect(Rect2(-12, 444, 1464, 108), Color("#423241"))
	for x in range(0, 1440, 120):
		draw_texture_rect(PAVING, Rect2(x, 444, 120, 53), false, Color("#d2a9a2"))
		draw_texture_rect(PAVING, Rect2(x, 497, 120, 58), false, Color("#a98591"))
		draw_texture_rect(LEDGE, Rect2(x, 444, 120, 11), false, Color("#d6a898"))
	for name in ["LeftObstacle", "RightObstacle"]:
		var region := _surface(name)
		draw_texture_rect(CRATE, region.grow(4), false, Color("#f5d3b7"))
	for name in ["Catwalk", "SideWalk"]:
		var bridge := _surface(name)
		for inset in [14.0, bridge.size.x - 30.0]:
			var at := bridge.position + Vector2(inset, bridge.size.y)
			var support := Rect2(at, Vector2(16, maxf(0.0, 444.0 - at.y)))
			draw_texture_rect(STONE, support, true, Color("#5c4b53"))
			draw_rect(Rect2(at, Vector2(3, support.size.y)), Color("#98756a"))
		var shadow := Rect2(bridge.position + Vector2(0, bridge.size.y), Vector2(bridge.size.x, 5))
		draw_rect(shadow, Color(0.05, 0.03, 0.05, 0.65))
		for x in range(0, int(bridge.size.x), 53):
			var width := minf(53.0, bridge.size.x - x)
			draw_texture_rect(STONE, Rect2(bridge.position + Vector2(x, 1), Vector2(width, 15)), false)
			draw_texture_rect(LEDGE, Rect2(bridge.position + Vector2(x, 0), Vector2(width, 8)), false)
		draw_rect(Rect2(bridge.position, Vector2(bridge.size.x, 2)), Color("#e2c397"))
	for x in [0, 1416]:
		for y in [337, 390]:
			draw_texture_rect(STONE, Rect2(x, y, 24, 54), false, Color("#bea0a5"))


func _surface(name: String) -> Rect2:
	var collider := street.get_node(name + "/CollisionShape2D") as CollisionShape2D
	var rectangle := collider.shape as RectangleShape2D
	return Rect2(collider.get_parent().position + collider.position - rectangle.size * 0.5, rectangle.size)

