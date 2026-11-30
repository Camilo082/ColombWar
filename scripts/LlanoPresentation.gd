extends "res://scripts/CafePresentation.gd"

const RASTER := preload("res://scripts/LlanoRaster.gd")
const LIMITS := [0, 3550, 7040, 10590, 14000, 19100]
const NAMES := ["sabana", "hato", "estero", "rio", "industria"]
const WATERS := [Rect2(7380, 382, 430, 172), Rect2(8450, 389, 390, 165),
	Rect2(9620, 385, 430, 169), Rect2(10590, 349, 4060, 205)]
var raster: RASTER
var foliage: Array[Sprite2D] = []
var waters: Array[ColorRect] = []
var fauna: Array[Node2D] = []
var resting: Array[Vector2] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	raster = RASTER.new()
	add_child(raster)
	raster.name = "Paisaje"
	raster.setup(NAMES)
	for band in WATERS:
		waters.append(raster.add_water(band, _zone(band.position.x)))
	for body in stage.get_node("Street").get_children():
		if str(body.name).begins_with("Limite"):
			continue
		var collider := body.get_node("CollisionShape2D") as CollisionShape2D
		var size := (collider.shape as RectangleShape2D).size
		var rect := Rect2(collider.position - size * 0.5, size)
		var district := _zone(body.position.x)
		var wood := str(body.name).begins_with("Puente")
		if str(body.name).begins_with("Suelo"):
			raster.add_soil(Rect2(body.position + rect.position, size), district)
		else:
			raster.deck(body, rect, district == 4 and not wood)
			if wood or collider.one_way_collision:
				raster.trestle(body, rect, 550.0 if wood else _ground_at(body.position.x), wood)

	for name in ["Canoa", "Gabarra", "Elevador"]:
		var moving := stage.get_node(name) as AnimatableBody2D
		for piece in ["Base", "Edge", "Marker", "Tread", "TreadRight"]:
			moving.get_node(piece).hide()
		raster.deck(moving, Rect2(-66, -8, 132, 16), name == "Elevador")
		if name == "Elevador":
			_add_hoist(moving)
		else:
			var vessel := raster.make_prop(8, 156.0 if name == "Canoa" else 174.0)
			vessel.position.y = 28.0
			vessel.z_index = -2
			moving.add_child(vessel)
			devices.append(vessel)
	_dress_gates()
	var animals := Node2D.new()
	animals.name = "Fauna"
	animals.z_index = -3
	add_child(animals)
	for definition in [
		[0, 596, 443], [0, 1239, 443], [0, 1337, 443], [0, 2230, 443],
		[0, 3170, 435], [1, 4690, 444], [1, 5630, 444], [0, 6280, 444],
		[2, 7530, 442], [2, 7690, 442], [3, 8520, 423], [2, 9575, 438],
		[3, 9980, 420], [3, 10980, 378], [2, 12812, 427],
	]:
		var animal := raster.make_prop(definition[0], [96.0, 117.0, 59.0, 45.0][definition[0]])
		animal.position = Vector2(definition[1], definition[2])
		animals.add_child(animal)
		fauna.append(animal)
		resting.append(animal.position)
	for x in [14180, 14815, 16015, 17150, 17960, 18820]:
		var pump := raster.make_prop(9, 260.0)
		pump.position = Vector2(x, _ground_at(x))
		pump.z_index = -3
		add_child(pump)
		devices.append(pump)

	for marker in [
		[4, 530, 440, 180], [4, 1540, 444, 204], [4, 2730, 441, 220],
		[6, 4140, 442, 390], [7, 4550, 443, 225], [6, 5480, 442, 415],
		[7, 5990, 442, 230], [6, 6620, 442, 310], [4, 7330, 443, 215],
		[4, 8290, 444, 195], [4, 9230, 444, 230], [4, 10350, 443, 180],
		[4, 12130, 418, 185], [4, 13690, 441, 215]
	]:
		var prop := raster.make_prop(marker[0], marker[3])
		prop.position = Vector2(marker[1], marker[2])
		prop.z_index = -5
		if marker[0] == 4:
			foliage.append(prop)
		add_child(prop)
	for x in range(54, 13900, 176):
		if (x >= 7380 and x <= 7810) or (x >= 8450 and x <= 8840) or (x >= 9620 and x <= 10050) or (x >= 10590 and x <= 13640):
			continue
		var grass := raster.make_prop(5, 44.0 + x % 66)
		grass.position = Vector2(x, 448)
		grass.rotation = sin(x) * 0.08
		grass.z_index = -2
		foliage.append(grass)
		add_child(grass)


func _dress_gates() -> void:
	for gate in stage.get_children():
		if not String(gate.name).begins_with("Reja"):
			continue
		var metal: bool = gate.position.x >= LIMITS[4]
		var material := Color("#535b57") if metal else Color("#635342")
		var image := Image.create_empty(94, 444, false, Image.FORMAT_RGBA8)
		for upright in [0, 21, 46, 71, 87]:
			var width := mini(8, 94 - upright)
			image.fill_rect(Rect2i(upright, 0, width, 444), material.darkened(0.25))
			image.fill_rect(Rect2i(upright + 1, 0, 2, 444), material.lightened(0.27))
		for rail in [7, 102, 199, 295, 391, 429]:
			image.fill_rect(Rect2i(0, rail, 94, 10), material)
			image.fill_rect(Rect2i(0, rail, 94, 2), material.lightened(0.21))
			for stud in [8, 23, 48, 73, 88]:
				image.fill_rect(Rect2i(stud, rail + 4, 3, 2), material.lightened(0.40))
		var grille := gate.get_node("Grille") as Sprite2D
		grille.texture = ImageTexture.create_from_image(image)
		grille.scale = Vector2.ONE
		grille.position.x = -47
		grille.region_rect = Rect2(0, 0, 94, 444)


func _zone(x: float) -> int:
	for index in NAMES.size():
		if x < LIMITS[index + 1]:
			return index
	return NAMES.size() - 1


func _ground_at(x: float) -> float:
	return 400 if x >= 17000 else 422 if x >= 16380 else 444


func _process(delta: float) -> void:
	clock = fposmod(clock + delta, 64)
	var view := camera.get_screen_center_position()
	raster.update_view(view, LIMITS, _zone(view.x))
	for water in waters:
		water.material.set_shader_parameter("clock", clock)
	for index in fauna.size():
		var animal := fauna[index]
		if absf(resting[index].x - view.x) > 920:
			continue
		var phase := clock * (1.2 + index % 4 * 0.22) + index
		animal.position.x = resting[index].x + roundf(sin(phase * 0.31) * 9)
		animal.material.set_shader_parameter("phase", phase)
	for device in devices:
		if absf(device.global_position.x - view.x) < 940:
			var phase := clock * 1.8 + device.global_position.x * 0.003
			if device.material:
				device.material.set_shader_parameter("phase", phase)
			else:
				device.rotation = sin(phase) * 0.012
	for leaf in foliage:
		if absf(leaf.position.x - view.x) < 850:
			leaf.material.set_shader_parameter("phase", clock * 1.35 + leaf.position.x * 0.014)
	var lift := stage.get_node("Elevador") as AnimatableBody2D
	var cable := lift.get_node("Cable") as Line2D
	cable.points = PackedVector2Array([Vector2(-48, -8), Vector2(-26, 167 - lift.position.y),
		Vector2(26, 167 - lift.position.y), Vector2(48, -8)])



