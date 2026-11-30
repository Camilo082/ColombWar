extends Node2D

const SOIL := preload("res://scripts/CafeSoil.gd")
const FLOOR := preload("res://scripts/StageFloorArt.gd")
const DISTRICT := preload("res://scripts/CafeDistrict.gd")
const LANDSCAPE := preload("res://scripts/CafeLandscape.gd")
const MACHINERY := preload("res://scripts/CafeMachineryArt.gd")

const BORDERS := [0, 3300, 6600, 10100, 13640, 18000]
const ZONES := ["Pueblo", "Cafetales", "Cocora", "Beneficiadero", "Montana"]
const SOILS := [FLOOR.COBBLE, FLOOR.BALLAST, FLOOR.COBBLE, FLOOR.DOCK, FLOOR.BALLAST]
const TINTS := [Color("#a4aaa1"), Color("#a5a690"), Color("#909b87"),
	Color("#9b9d9d"), Color("#a4aa9d")]
const EDGE := [Color("#776b5b"), Color("#6a6652"), Color("#596857"), Color("#695746"), Color("#656865")]

var far: Node2D
var streams: Node2D
var clock := 0.0
var devices: Array[Node2D] = []
@onready var stage: Node2D = get_parent()
@onready var camera: Camera2D = stage.get_node("LevelCamera")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	far = LANDSCAPE.new()
	far.name = "Cordillera"
	far.z_index = -9
	add_child(far)
	streams = Node2D.new()
	streams.z_index = -6
	streams.draw.connect(_paint_river)
	add_child(streams)
	for index in ZONES.size():
		var district := DISTRICT.new()
		district.name = ZONES[index]
		district.kind = index
		district.position.x = BORDERS[index]
		district.span = BORDERS[index + 1] - BORDERS[index]
		district.z_index = -4
		add_child(district)
	for body in stage.get_node("Street").get_children():
		if str(body.name).begins_with("Limite"):
			continue
		var collider := body.get_node("CollisionShape2D") as CollisionShape2D
		var size := (collider.shape as RectangleShape2D).size
		var origin := collider.position - size * 0.5
		var area := Rect2(origin, size)
		var kind := _zone(body.position.x)
		if str(body.name).begins_with("Suelo"):
			var footprint := Rect2(body.position + origin, size)
			if kind in [1, 4]:
				var soil := SOIL.new()
				soil.band = footprint
				soil.summit = kind == 4
				soil.z_index = -1
				add_child(soil)
			else:
				var floor_art := FLOOR.new()
				floor_art.theme = SOILS[kind]
				floor_art.modulate = TINTS[kind]
				floor_art.z_index = -1
				floor_art.add_band(footprint)
				add_child(floor_art)
		else:
			var wood := str(body.name).begins_with("Puente")
			_deck(body, area, EDGE[3 if wood else kind], wood)
			if wood:
				_rail(body, size.x)
			elif collider.one_way_collision:
				_braces(body, area, kind)
	for name in ["Willys", "Malacate", "Montacargas"]:
		var lift := stage.get_node(name)
		for legacy in ["Base", "Edge", "Marker", "Tread", "TreadRight"]:
			lift.get_node(legacy).hide()
		_deck(lift, Rect2(-66, -8, 132, 16), EDGE[3], true)
		if name == "Willys":
			var jeep := MACHINERY.new()
			jeep.name = "Carroceria"
			jeep.z_index = -1
			lift.add_child(jeep)
			devices.append(jeep)
		else:
			_add_hoist(lift)
	for x in [10610, 11480, 12200, 13120, 16835]:
		var mill := MACHINERY.new()
		mill.mode = 1
		mill.z_index = -3
		mill.position = Vector2(x, 444 if x < 13640 else 282)
		add_child(mill)
		devices.append(mill)


func _zone(x: float) -> int:
	for kind in ZONES.size():
		if x < BORDERS[kind + 1]:
			return kind
	return ZONES.size() - 1


func _rect(parent: Node2D, rect: Rect2, tint: Color, depth: int) -> void:
	var shape := Polygon2D.new()
	shape.color = tint
	shape.z_index = depth
	shape.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)])
	parent.add_child(shape)


func _deck(parent: Node2D, rect: Rect2, tint: Color, wood: bool) -> void:
	_rect(parent, rect, tint.darkened(0.30), -1)
	_rect(parent, Rect2(rect.position, Vector2(rect.size.x, 3)), tint.lightened(0.25), -1)
	for x in range(3, int(rect.size.x) - 1, 15 if wood else 25):
		var width := minf(18, rect.size.x - x)
		var at := rect.position + Vector2(x, 4)
		_rect(parent, Rect2(at, Vector2(width, 4)), tint.lightened(0.10 + sin(x) * 0.12), -1)
		_rect(parent, Rect2(at + Vector2(3, 3), Vector2(2, 1)), tint.darkened(0.44), -1)


func _braces(body: Node2D, rect: Rect2, kind: int) -> void:
	var top := rect.end.y - 2
	for x in [16, rect.end.x - 20]:
		var depth := 29.0 if kind == 0 else minf(208.0, _ground_at(body.position.x) - body.position.y - top)
		if depth <= 0:
			continue
		_rect(body, Rect2(x, top, 5, depth), EDGE[kind].darkened(0.28), -3)
		var brace := Line2D.new()
		brace.width = 3
		brace.default_color = EDGE[kind].darkened(0.12)
		brace.z_index = -3
		brace.points = PackedVector2Array([Vector2(x + 3, top + minf(depth, 34)), Vector2(x + 26, top)])
		body.add_child(brace)


func _ground_at(x: float) -> float:
	for pair in [[16400, 282], [15900, 314], [15300, 346], [14700, 378], [14100, 410]]:
		if x >= pair[0]:
			return pair[1]
	return 444.0


func _rail(bridge: Node2D, width: float) -> void:
	_rect(bridge, Rect2(0, -22, width, 3), EDGE[3].lightened(0.10), -2)
	_rect(bridge, Rect2(0, -12, width, 2), EDGE[3].darkened(0.12), -2)
	for x in range(9, int(width) - 2, 32):
		_rect(bridge, Rect2(x, -24, 4, 24), EDGE[3], -2)
	for x in range(28, int(width) - 20, 120):
		_rect(bridge, Rect2(x, 18, 11, 72), EDGE[3].darkened(0.19), -3)


func _add_hoist(lift: AnimatableBody2D) -> void:
	var frame := Line2D.new()
	frame.z_index = -3
	frame.width = 6
	frame.default_color = EDGE[3].darkened(0.15)
	var start := lift.position.x - 73
	var end: float = lift.position.x + lift.travel.x + 73
	frame.points = PackedVector2Array([Vector2(start, _ground_at(start)), Vector2(start, 167),
		Vector2(end, 167), Vector2(end, _ground_at(end))])
	add_child(frame)
	var cable := Line2D.new()
	cable.name = "Cable"
	cable.z_index = -2
	cable.width = 2
	cable.default_color = EDGE[3]
	lift.add_child(cable)


func _process(delta: float) -> void:
	clock = fposmod(clock + delta, 60.0)
	far.position.x = roundf(camera.get_screen_center_position().x * 0.046)
	streams.queue_redraw()
	for device in devices:
		device.turns = clock * (4.1 if device.mode == 0 else 3.0)
		device.queue_redraw()
	for name in ["Malacate", "Montacargas"]:
		var lift := stage.get_node(name) as AnimatableBody2D
		var cable := lift.get_node("Cable") as Line2D
		var top := 167 - lift.position.y
		cable.points = PackedVector2Array([Vector2(-48, -8), Vector2(-26, top),
			Vector2(26, top), Vector2(48, -8)])


func _paint_river() -> void:
	for bank in [Rect2(8110, 448, 450, 105), Rect2(9280, 448, 420, 105)]:
		streams.draw_rect(bank, Color("#465e60"))
		for row in 9:
			var y: float = bank.position.y + row * 11
			for rill in 9:
				var x: float = bank.position.x + fposmod(rill * 68 + clock * 23 + row * 17, bank.size.x - 32)
				streams.draw_rect(Rect2(x, roundf(y), 20 + rill % 3 * 3, 2),
					Color("#8b9c93") if row % 3 == 0 else Color("#607c7a"))
