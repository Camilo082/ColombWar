extends "res://scripts/CampaignLevelArt.gd"

const PACK := "res://assets/levels/plaza_estacion_v1/"
const COLUMN := preload("res://assets/levels/congreso_art/corredores/pilar.png")
const ATMOSPHERE := preload("res://scripts/EstacionAtmosphere.gdshader")
const FAR_CROP := Rect2(0, 0, 2172, 724)
const FAR_SCALE := 0.71
const FAR_WIDTH := FAR_CROP.size.x * FAR_SCALE
var graphics: Dictionary[String, Texture2D] = {}
var district: Node2D
var graphic_contacts: Dictionary[String, float] = {}
var street_light: ShaderMaterial
var distant_light: ShaderMaterial


func _ready() -> void:
	street_light = ShaderMaterial.new()
	street_light.shader = ATMOSPHERE
	super()
	var ground := stage.get_node("Street/Ground") as StaticBody2D
	var collider := ground.get_node("CollisionShape2D") as CollisionShape2D
	var extent := (collider.shape as RectangleShape2D).size
	var floor_art := ColorRect.new()
	floor_art.name = "CobbleFloor"
	floor_art.z_index = -1
	floor_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_art.position = ground.position + collider.position - extent * 0.5
	floor_art.size = Vector2(extent.x, 150)
	var atlas := _paint("10-2-piso").get_image()
	var half := atlas.get_height() / 2
	var floor_light := street_light.duplicate() as ShaderMaterial
	floor_light.set_shader_parameter("station_floor", true)
	for section in 2:
		var region := atlas.get_region(Rect2i(0, half * section + 3, atlas.get_width(), half - 6))
		floor_light.set_shader_parameter(["setts", "railbed"][section], ImageTexture.create_from_image(region))
	floor_art.material = floor_light
	stage.get_node("Street/Curb").hide()
	stage.call_deferred("add_child", floor_art)

func _add_layer(theme_path: String, index: int) -> void:
	if index == 0:
		_add_far_panorama()
		return
	if index == 1:
		# La capa pixel-art intermedia se ampliaba 3× y dejaba techos borrosos
		# sobre las casas; el panorama recortado ya aporta la profundidad lejana.
		return
	district = Node2D.new()
	district.name = "ColonialArchitecture"
	district.z_index = -4
	add_child(district)
	layers.append(district)


func _add_far_panorama() -> void:
	# Solo cielo, montañas y pueblo lejano: se descarta el primer plano pintado
	# (tejados y ramas gigantes) que chocaba con las casas de pixel art.
	var holder := Node2D.new()
	holder.name = "Far"
	holder.z_index = -7
	add_child(holder)
	layers.append(holder)
	var texture: Texture2D = _paint("10-2-cielo")
	distant_light = ShaderMaterial.new()
	distant_light.shader = ATMOSPHERE
	distant_light.set_shader_parameter("material_depth", 1.0)
	var ratio := FAR_SCALE
	for col in range(5):
		var piece := Sprite2D.new()
		piece.texture = texture
		piece.material = distant_light
		piece.centered = false
		piece.region_enabled = true
		piece.region_rect = FAR_CROP
		piece.region_filter_clip_enabled = true
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		piece.scale = Vector2.ONE * ratio
		piece.position = Vector2((col - 1) * FAR_WIDTH, 444.0 - FAR_CROP.size.y * ratio)
		piece.flip_h = col % 2 == 1
		holder.add_child(piece)


func _process(_delta: float) -> void:
	var center := camera.get_screen_center_position().x
	if layers.is_empty():
		return
	var phase: float = center * SPEEDS[0]
	layers[0].position.x = floorf(center - fposmod(phase, FAR_WIDTH * 2))
	var night := smoothstep(1620.0, 2190.0, center) * (1.0 - smoothstep(3640.0, 4410.0, center))
	night = maxf(night, smoothstep(6500.0, 7080.0, center) * 0.66)
	distant_light.set_shader_parameter("passage_mix", night * 0.83)


func _paint(key: String) -> Texture2D:
	if not graphics.has(key):
		graphics[key] = load(PACK + key + ".png") as Texture2D
	return graphics[key]


func _asset(parent: Node, key: String, foot: Vector2, zoom: float, shade := Color.WHITE,
		mirror := false) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _paint(key)
	sprite.centered = false
	sprite.scale = Vector2.ONE * zoom
	if not graphic_contacts.has(key):
		graphic_contacts[key] = float(sprite.texture.get_image().get_used_rect().end.y)
	sprite.position = (foot - Vector2(0, graphic_contacts[key] * zoom)).round()
	sprite.modulate = shade
	sprite.flip_h = mirror
	if key != "farol":
		sprite.material = street_light
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	return sprite


func _add_props(_atlas: Texture2D) -> void:
	pass


func _add_landmarks() -> void:
	var dressing := Node2D.new()
	dressing.name = "StreetFurniture"
	dressing.z_index = -2
	add_child(dressing)
	var distant := Color("#b6a8b4")
	var warm := Color("#e9d5cc")

	# The church is the destination of the opening sightline.
	for x in [-65, 740, 1260, 1625]:
		_asset(district, "casa_colonial", Vector2(x, 445), 0.74 if x == 740 else 0.64,
			distant if x == -65 else warm, x == 1260)
	_asset(district, "iglesia", Vector2(266, 445), 0.89)
	for x in [30, 1140]:
		_asset(district, "arbol", Vector2(x, 443), 0.63, warm, x == 1140)
	_asset(dressing, "fuente", Vector2(409, 443), 0.41)
	_asset(dressing, "banco", Vector2(177, 440), 0.24)
	_asset(dressing, "banco", Vector2(601, 441), 0.24, warm, true)
	_asset(dressing, "puesto_mercado", Vector2(1004, 443), 0.40)

	# Hilera continua de casas coloniales: posiciones separadas para que ningún
	# techo quede tapado por la casa vecina.
	for house in [[1880, 0.78], [2285, 0.58], [2570, 0.78], [2955, 0.58],
			[3260, 0.78], [3645, 0.58], [3950, 0.78], [4300, 0.60]]:
		var high := float(house[1]) > 0.7
		_asset(district, "casa_colonial", Vector2(float(house[0]), 446), float(house[1]),
			warm if high else distant, not high)
	for x in [2470, 3160, 4180]:
		_asset(district, "arbol", Vector2(x, 443), 0.52, distant, true)
	for x in [1900, 3115, 4020]:
		_asset(dressing, "puesto_mercado", Vector2(x, 443), 0.37, warm)

	# Leave the boss runway and the route under the catwalks in the foreground.
	_asset(district, "casa_colonial", Vector2(4560, 445), 0.66, distant, true)
	_add_station_front()
	_asset(district, "estacion", Vector2(6310, 445), 1.12, Color("#c4c0b8"))
	_add_station_train(dressing)
	_add_lift_guides(dressing)
	_add_freight_yards(dressing)
	_add_extension(dressing)
	for x in [241, 690, 1150, 1765, 2390, 3005, 3615, 4285, 4820, 6175, 6850]:
		_asset(dressing, "farol", Vector2(x, 444), 0.31)


func _add_freight_yards(dressing: Node2D) -> void:
	_asset(district, "taller_sabana", Vector2(6850, 445), 0.70, Color("#b8b8ad"))
	_asset(district, "estacion", Vector2(8370, 445), 0.94, Color("#a7aba9"), true)
	_asset(district, "casa_colonial", Vector2(8960, 445), 0.64, Color("#aaa49e"))
	_asset(district, "taller_sabana", Vector2(9460, 445), 0.79, Color("#aaa6a7"), true)
	_asset(district, "estacion", Vector2(11190, 445), 1.25, Color("#b2a89d"))
	for x in [6920, 7750, 8510, 9400, 10090, 10890, 11340]:
		_asset(dressing, "farol", Vector2(x, 444), 0.31, Color("#c4ab93"))
	for x in [7040, 8190, 8650, 9300, 10220, 10710, 11040]:
		_asset(dressing, "caja", Vector2(x, 444), 0.25, Color("#a29382"))


func _add_extension(dressing: Node2D) -> void:
	var market_tint := Color("#c3b4a7")
	for x in [12020, 12610, 13190, 15190]:
		_asset(district, "casa_colonial", Vector2(x, 445), 0.78, market_tint, x == 12610)
	_asset(district, "galeria_abasto", Vector2(13540, 445), 0.78, Color("#d2c5b7"))
	for x in [11760, 12360, 12985, 15220]:
		_asset(dressing, "puesto_mercado", Vector2(x, 444), 0.34, market_tint)
	_asset(dressing, "fuente", Vector2(12170, 444), 0.35, market_tint)
	_asset(district, "estacion", Vector2(15590, 445), 1.20, Color("#b4b8b1"))
	_asset(district, "fachada_facatativa", Vector2(16280, 445), 0.74, Color("#b0a99b"), true)
	_asset(district, "taller_sabana", Vector2(17850, 445), 0.84, Color("#b5a69c"))
	_asset(district, "taller_sabana", Vector2(19675, 445), 0.76, Color("#a89b95"), true)
	_asset(district, "estacion", Vector2(21300, 445), 1.37, Color("#b6a99d"))
	for x in [11610, 12570, 13405, 15100, 15940, 16990, 17790, 19290, 20250, 21160]:
		_asset(dressing, "farol", Vector2(x, 444), 0.31, Color("#c7b394"))

	var wagon := stage.get_node("VagonTransbordo")
	var deck := Node2D.new()
	deck.name = "BastidorVagon"
	deck.z_index = -1
	wagon.add_child(deck)
	_steel_line(deck, Vector2(-66, -5), Vector2(66, -5), 6.0, Color("#947c5d"))
	_steel_line(deck, Vector2(-63, -8), Vector2(63, -8), 1.0, Color("#bba380"))
	_steel_line(deck, Vector2(-64, 12), Vector2(64, 12), 25.0, Color("#524032"))
	for y in [2, 9, 16, 23]:
		_steel_line(deck, Vector2(-64, y), Vector2(64, y), 2.0, Color("#796750"))
	for x in [-42.0, 42.0]:
		var wheel := Polygon2D.new()
		wheel.position = Vector2(x, 31)
		wheel.color = Color("#2a2926")
		var rim := PackedVector2Array()
		for side in range(12):
			rim.append(Vector2.from_angle(TAU * side / 12.0) * 12.0)
		wheel.polygon = rim
		deck.add_child(wheel)
		for spoke in range(4):
			var ray := Vector2.from_angle(PI * spoke / 4.0) * 9.0
			_steel_line(wheel, -ray, ray, 2.0, Color("#7a6552"))
		_steel_line(wheel, Vector2(-3, 0), Vector2(3, 0), 4.0, Color("#a18861"))
	for y in [420.0, 431.0]:
		_steel_line(dressing, Vector2(15875, y), Vector2(16435, y), 2.0, Color("#655e53"))


func _add_station_train(dressing: Node2D) -> void:
	var train := _asset(dressing, "locomotora", Vector2(5360, 443), 0.82, Color("#b9bbb8"))
	train.name = "LocomotoraAnden"
	var origin := train.position.x
	var shuttle := train.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	shuttle.tween_interval(2.5)
	shuttle.tween_property(train, "position:x", origin + 175.0, 5.0)
	shuttle.tween_interval(3.0)
	shuttle.tween_property(train, "position:x", origin, 5.0)


func _add_lift_guides(dressing: Node2D) -> void:
	var lift = stage.get_node("StreetLift")
	for offset in [-58.0, 58.0]:
		var guide := Line2D.new()
		var x: float = lift.start_position.x + offset
		guide.name = "GuiaMontacargas"
		guide.points = PackedVector2Array([Vector2(x, lift.start_position.y + lift.travel.y - 10.0), Vector2(x, 444.0)])
		guide.width = 3.0
		guide.default_color = Color("#55524a")
		dressing.add_child(guide)


func _add_station_front() -> void:
	var front := _asset(district, "fachada_facatativa", Vector2(4810, 445), 0.68, Color("#c4c8c7"))
	front.name = "FacatativaStation"
	# La placa corresponde al dintel de la entrada en la imagen fuente.
	var sign := Label.new()
	sign.name = "StationSign"
	sign.text = "FACATATIVÁ"
	sign.position = front.position + Vector2(704, 281) * front.scale
	sign.size = Vector2(157, 37) * front.scale
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.add_theme_font_size_override(&"font_size", 14)
	sign.add_theme_color_override(&"font_color", Color("#ded2b4"))
	district.add_child(sign)


func _tile_source(key: String, region: Rect2i) -> Texture2D:
	return ImageTexture.create_from_image(_paint(key).get_image().get_region(region))


func _tile(parent: Node, art: Texture2D, bounds: Rect2, zoom: float, tint := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = art
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, bounds.size / zoom)
	sprite.material = street_light
	sprite.position = bounds.position
	sprite.scale = Vector2.ONE * zoom
	sprite.modulate = tint
	parent.add_child(sprite)
	return sprite


func _dress_street(_texture: Texture2D) -> void:
	var masonry := _tile_source("muro", Rect2i(15, 15, 175, 175))
	var paving := _tile_source("adoquin", Rect2i(24, 24, 160, 160))
	for body in stage.get_node("Street").get_children() + stage.get_children():
		if not (body is StaticBody2D or body is AnimatableBody2D) or body is CampaignActorBase or body.has_signal(&"defeated") or body.has_signal(&"broken"):
			continue
		var collider := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collider == null or not (collider.shape is RectangleShape2D):
			continue
		var extent := (collider.shape as RectangleShape2D).size
		var bounds := Rect2(collider.position - extent * 0.5, extent)
		for visual in body.get_children():
			if visual is Polygon2D:
				visual.hide()
		if body.name == &"Ground" or body.name == &"VagonTransbordo":
			# El suelo en perspectiva lo aporta StageFloorArt.
			continue
		var railway: bool = body.position.x >= 6800.0 or body.name in [&"RoofWalk", &"RoofWalkUpper",
			&"StreetLift", &"BalconyF", &"PasarelaEquipajes", &"MuelleServicio"]
		var material := _tile(body, masonry, bounds, 0.48, Color("#b0a295") if railway else Color.WHITE)
		material.name = "SurfaceTexture"
		if extent.y <= 24.0:
			_tile(body, paving, Rect2(bounds.position, Vector2(extent.x, 8)), 0.33)
			if collider.one_way_collision and body is StaticBody2D:
				if railway:
					_add_railway_deck(body, bounds)
					continue
				var rail := Sprite2D.new()
				rail.texture = STONE_RAIL
				rail.material = street_light
				rail.centered = false
				rail.position = bounds.position - Vector2(0, 27)
				rail.scale = Vector2(extent.x, 27) / STONE_RAIL.get_size()
				rail.z_index = -1
				body.add_child(rail)
				_support_balcony(body, bounds)
		elif body.name not in [&"Planter", &"PlanterB"]:
			_asset(body, "caja", Vector2(bounds.position.x, bounds.end.y),
				minf(extent.x / 184.0, extent.y / 161.0), Color("#ebd5c8"))





func _add_railway_deck(body: StaticBody2D, bounds: Rect2) -> void:
	var underside := bounds.position.y + bounds.size.y
	var floor_y := 444.0 - body.global_position.y
	var left := bounds.position.x + 12.0
	var right := bounds.end.x - 12.0
	var deck := Node2D.new()
	deck.name = "SteelDeck"
	deck.z_index = -1
	body.add_child(deck)
	for x in [left, right]:
		_steel_line(deck, Vector2(x, underside - 2.0), Vector2(x, floor_y), 7.0, Color("#403930"))
		_steel_line(deck, Vector2(x - 2.0, underside), Vector2(x - 2.0, floor_y), 1.0, Color("#847057"))
		_steel_line(deck, Vector2(x - 6.0, floor_y - 1.0), Vector2(x + 7.0, floor_y - 1.0), 3.0, Color("#584637"))
	_steel_line(deck, Vector2(left, underside + 4.0), Vector2(right, floor_y - 5.0), 3.0, Color("#55473a"))
	_steel_line(deck, Vector2(right, underside + 4.0), Vector2(left, floor_y - 5.0), 3.0, Color("#55473a"))
	_steel_line(deck, Vector2(left, bounds.position.y - 16), Vector2(right, bounds.position.y - 16), 3.0, Color("#665645"))
	for x in range(roundi(left), roundi(right) + 1, 31):
		_steel_line(deck, Vector2(x, bounds.position.y - 16), Vector2(x, bounds.position.y), 2.0, Color("#75624d"))


func _steel_line(parent: Node2D, start: Vector2, end: Vector2, width: float, color: Color) -> void:
	var beam := Line2D.new()
	beam.points = PackedVector2Array([start, end])
	beam.width = width
	beam.default_color = color
	parent.add_child(beam)


func _support_balcony(body: StaticBody2D, bounds: Rect2) -> void:
	var base := body.to_global(bounds.position).y
	var height := 444.0 - base - bounds.size.y + 2.0
	if height <= 0.0:
		return
	var ratio := height / COLUMN.get_height()
	for x: float in [bounds.position.x + 18.0, bounds.end.x - 18.0]:
		var pier := Sprite2D.new()
		pier.name = "BalconyPier"
		pier.texture = COLUMN
		pier.material = street_light
		pier.centered = false
		pier.scale = Vector2.ONE * ratio
		pier.position = Vector2(x - COLUMN.get_width() * ratio * 0.5, bounds.end.y - 2.0)
		pier.modulate = Color("#ac9ca1")
		pier.z_index = -2
		body.add_child(pier)
