extends "res://scripts/CafePresentation.gd"

const RASTER := preload("res://scripts/CafeRaster.gd")
const FLYING := preload("res://scripts/FlyingEnemy.gd")
const PLATES := ["pueblo", "cultivo", "cocora", "finca", "montana"]

var art: RASTER
var pools: Array[ColorRect] = []
var ambient: Array[Sprite2D] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art = RASTER.new()
	art.name = "Paisaje"
	add_child(art)
	art.setup(PLATES)
	for bank in [Rect2(8110, 448, 450, 105), Rect2(9280, 448, 420, 105)]:
		pools.append(art.add_water(bank, 2))
	for body in stage.get_node("Street").get_children():
		if String(body.name).begins_with("Limite"):
			continue
		var collider := body.get_node("CollisionShape2D") as CollisionShape2D
		var size := (collider.shape as RectangleShape2D).size
		var bounds := Rect2(collider.position - size * 0.5, size)
		var district := _zone(body.position.x)
		if String(body.name).begins_with("Suelo"):
			art.add_soil(Rect2(body.position + bounds.position, size), district)
		else:
			var bridge := String(body.name).begins_with("Puente")
			art.deck(body, bounds, district == 0 and not bridge)
			if bridge or collider.one_way_collision:
				art.trestle(body, bounds, 540.0 if bridge else _ground_at(body.position.x), bridge)
	_dress_transport()
	_dress_scenery()
	_dress_fittings()
	_dress_flying()


func _dress_transport() -> void:
	for vehicle in ["Willys", "Malacate", "Montacargas"]:
		var lift := stage.get_node(vehicle) as AnimatableBody2D
		for legacy in ["Base", "Edge", "Marker", "Tread", "TreadRight"]:
			lift.get_node(legacy).hide()
		art.deck(lift, Rect2(-66, -8, 132, 16), false)
		if vehicle == "Willys":
			var jeep := _place(4, lift, Vector2(0, 46), 157, -2)
			jeep.scale.y *= 0.72
		else:
			var cable := Line2D.new()
			cable.name = "Cable"
			cable.z_index = -2
			cable.width = 2.0
			cable.default_color = Color("#86745f")
			lift.add_child(cable)


func _dress_scenery() -> void:
	for x in range(3380, 6560, 116):
		_place(1, self, Vector2(x, 445), 67 + x % 48, -4)
	for x in [3470, 4410, 5720, 6420, 6880, 7870, 9080, 9840, 13860, 14840, 15570, 16530]:
		_place(2, self, Vector2(x, _ground_at(x)), 98 + x % 53, -5)
	for x in [3510, 4810, 5990, 7010, 7740, 8030, 8670, 9170, 9790, 13840, 14480, 15100, 15650, 16330, 17570]:
		_place(3, self, Vector2(x, _ground_at(x) + 2), 58 + x % 42, -2)
	for x in [10610, 11480, 12200, 13120, 16835]:
		_place(5, self, Vector2(x, _ground_at(x)), 178 + x % 35, -3)
	for x in [10240, 10940, 11710, 12330, 13540]:
		_place(9, self, Vector2(x, 443), 80 + x % 32, -3)
	for x in [7170, 8770, 9775, 14015, 15140, 16230]:
		_place(8, self, Vector2(x, _ground_at(x)), 24, -3)
	for x in [9830, 15610]:
		_place(7, self, Vector2(x, _ground_at(x)), 85, -3)


func _place(index: int, parent: Node2D, at: Vector2, width: float, depth: int) -> Sprite2D:
	var prop := art.make_prop(index, width)
	prop.position = at
	prop.z_index = depth
	parent.add_child(prop)
	if prop.material:
		ambient.append(prop)
	return prop


func _process(delta: float) -> void:
	clock = fposmod(clock + delta, 120.0)
	var view := camera.get_screen_center_position()
	art.update_view(view, BORDERS, _zone(view.x))
	for pool in pools:
		pool.material.set_shader_parameter("clock", clock)
	for prop in ambient:
		if absf(prop.global_position.x - view.x) < 960:
			prop.material.set_shader_parameter("phase", clock * 1.85 + prop.position.x * 0.024)
	for vehicle in ["Malacate", "Montacargas"]:
		var lift := stage.get_node(vehicle) as AnimatableBody2D
		var cable := lift.get_node("Cable") as Line2D
		var top := 166 - lift.position.y
		cable.points = PackedVector2Array([Vector2(-48, -8), Vector2(-26, top),
			Vector2(26, top), Vector2(48, -8)])

func _dress_fittings() -> void:
	var atlas: Texture2D = load("res://assets/levels/reino_cafe/correccion/oficios.png")
	var image := atlas.get_image()
	var crate := _cut(image, Rect2i(92, 706, 387, 275))
	var gate := _cut(image, Rect2i(640, 534, 247, 475))
	var gantry := _cut(image, Rect2i(1030, 578, 442, 433))
	for node in stage.get_children():
		if node.has_node("Case") and node.has_node("Trim") and node.has_node("Mark"):
			for part in ["Case", "Trim", "Mark"]:
				node.get_node(part).hide()
			var skin := Sprite2D.new()
			skin.texture = crate
			skin.scale = Vector2(44, 42) / crate.get_size()
			node.add_child(skin)
		elif String(node.name).begins_with("Reja"):
			var grille := node.get_node("Grille") as Sprite2D
			grille.texture = gate
			grille.region_rect = Rect2(Vector2.ZERO, gate.get_size())
			grille.scale = Vector2(94.0, 444.0) / gate.get_size()
			grille.position.x = -47.0
	for name in ["Malacate", "Montacargas"]:
		var lift := stage.get_node(name) as AnimatableBody2D
		var frame := Sprite2D.new()
		frame.texture = gantry
		frame.centered = false
		frame.position = Vector2(lift.position.x - 81, 151)
		frame.scale = Vector2(lift.travel.x + 162, _ground_at(lift.position.x) - 151.0) / gantry.get_size()
		frame.z_index = -4
		add_child(frame)


func _cut(image: Image, bounds: Rect2i) -> ImageTexture:
	var piece := image.get_region(bounds)
	return ImageTexture.create_from_image(piece.get_region(piece.get_used_rect()))





func _dress_flying() -> void:
	var source: Texture2D = load("res://assets/levels/reino_cafe/correccion/dron.png")
	var frame := AtlasTexture.new()
	frame.atlas = source
	frame.region = source.get_image().get_used_rect()
	frame.filter_clip = true
	for enemy in stage.get_children():
		if enemy is FLYING:
			enemy.alternate_poses.clear()
			for index in 4:
				enemy.alternate_poses.append(frame)
			var hull := enemy.get_node("Sprite") as Sprite2D
			hull.texture = frame
			hull.scale = Vector2.ONE * (58.0 / frame.get_width())
