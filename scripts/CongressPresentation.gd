extends Node2D

const PIECES := "res://assets/levels/congreso_art/pieces/"
const PORTADA := preload("res://assets/levels/congreso_art/portico/portada.png")
const ARCADA := preload("res://assets/levels/congreso_art/portico/arcada.png")
const ARCHIVO := preload("res://assets/levels/congreso_art/archivo/archivo.png")
const RESERVA := preload("res://assets/levels/congreso_art/archivo/reserva.png")
const MESA := preload("res://assets/levels/congreso_art/archivo/mesa.png")
const ESTANTE := preload("res://assets/levels/congreso_art/archivo/estante.png")
const GALERIA := preload("res://assets/levels/congreso_art/corredores/galeria.png")
const PILAR := preload("res://assets/levels/congreso_art/corredores/pilar.png")
const TRIBUNA := preload("res://assets/levels/congreso_art/corredores/tribuna.png")
const ESTADO := preload("res://assets/levels/congreso_art/estado/salones.png")
const RECINTO := preload("res://assets/levels/congreso_art/recinto/hemiciclo.png")
const ESCANO := preload("res://assets/levels/congreso_art/recinto/escano.png")
const ENTRANCE_WIDTH := 1304.0
const MARBLE := preload("res://scripts/CongressMarble.gdshader")
const ROOM_LIGHT := preload("res://scripts/CongressRoomLight.gdshader")

var textures: Dictionary[String, Texture2D] = {}
var stage: Node2D


func _ready() -> void:
	stage = get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for name_to_hide in ["Backdrop", "FarAtmosphere", "NearAtmosphere", "SurfaceArt", "MissionStartSign"]:
		var legacy := stage.get_node(name_to_hide) as CanvasItem
		legacy.hide()
		legacy.process_mode = Node.PROCESS_MODE_DISABLED
	var rooms := _layer("InstitutionalArchitecture", -7)
	var trim := _layer("BalconiesAndStaircases", -3)
	_build_rooms(rooms)
	_dress_geometry(trim)
	_build_wall_base()
	_join_chambers(rooms)
	_build_marble_floor()
	stage.get_node("RouteSign").hide()


func _layer(layer_name: String, depth: int) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	layer.z_as_relative = false
	layer.z_index = depth
	add_child(layer)
	return layer


func _texture(key: String) -> Texture2D:
	if not textures.has(key):
		textures[key] = load(PIECES + key + ".png") as Texture2D
	return textures[key]


func _piece(parent: Node, key: String, region: Rect2, tint := Color.WHITE, mirrored := false) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = key.capitalize().replace(" ", "")
	sprite.texture = _texture(key)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = region.position
	sprite.scale = region.size / sprite.texture.get_size()
	sprite.modulate = tint
	sprite.flip_h = mirrored
	parent.add_child(sprite)
	return sprite


func _build_rooms(rooms: Node2D) -> void:
	var portal := Sprite2D.new()
	portal.name = "PortadaDelCondor"
	portal.texture = PORTADA
	portal.centered = false
	portal.scale = Vector2.ONE * ENTRANCE_WIDTH / PORTADA.get_width()
	portal.position.y = 444.0 - PORTADA.get_height() * portal.scale.y
	_light_jambs(portal, false, true)
	rooms.add_child(portal)
	# Shadow above the entablature fills the top margin on taller viewports.
	var ceiling := Polygon2D.new()
	ceiling.color = Color("#16141c")
	ceiling.polygon = PackedVector2Array([Vector2(0, -540), Vector2(ENTRANCE_WIDTH, -540),
		Vector2(ENTRANCE_WIDTH, portal.position.y), Vector2(0, portal.position.y)])
	rooms.add_child(ceiling)
	var gallery := Sprite2D.new()
	gallery.name = "GaleriaDeLaPalma"
	gallery.texture = GALERIA
	gallery.centered = false
	gallery.scale = Vector2.ONE * ENTRANCE_WIDTH / GALERIA.get_width()
	gallery.position = Vector2(ENTRANCE_WIDTH, 444.0 - GALERIA.get_height() * gallery.scale.y)
	_light_jambs(gallery)
	rooms.add_child(gallery)
	var gallery_ceiling := ceiling.duplicate() as Polygon2D
	gallery_ceiling.position = gallery.position - portal.position
	rooms.add_child(gallery_ceiling)
	for index in 4:
		var wall := Sprite2D.new()
		wall.name = ["BibliotecaDeActas", "ReservaCartografica", "SalonesDeEstado", "Hemiciclo"][index]
		wall.texture = [ARCHIVO, RESERVA, ESTADO, RECINTO][index]
		wall.centered = false
		wall.scale = Vector2.ONE * ENTRANCE_WIDTH / wall.texture.get_width()
		wall.position = Vector2((2 + index) * ENTRANCE_WIDTH, 444.0 - wall.texture.get_height() * wall.scale.y)
		_light_jambs(wall, index != 3, index < 2)
		rooms.add_child(wall)
		var shadow := ceiling.duplicate() as Polygon2D
		shadow.position = wall.position - portal.position
		rooms.add_child(shadow)


func _light_jambs(wall: Sprite2D, joins_left := true, joins_right := true) -> void:
	var material := ShaderMaterial.new()
	material.shader = ROOM_LIGHT
	material.set_shader_parameter("joins_left", joins_left)
	material.set_shader_parameter("joins_right", joins_right)
	wall.material = material


func _build_wall_base() -> void:
	var base := _layer("ZocaloDePiedra", -6)
	var material := ShaderMaterial.new()
	material.shader = MARBLE
	material.set_shader_parameter("wall_base", true)
	var moulding := Polygon2D.new()
	var width := 6.0 * ENTRANCE_WIDTH
	moulding.position.y = 431.0
	moulding.polygon = PackedVector2Array([Vector2.ZERO, Vector2(width, 0),
		Vector2(width, 13), Vector2(0, 13)])
	moulding.material = material
	base.add_child(moulding)


func _join_chambers(rooms: Node2D) -> void:
	var seam := 5.0 * ENTRANCE_WIDTH
	var pier := Sprite2D.new()
	pier.name = "PilastraDelUmbral"
	pier.texture = PILAR
	pier.centered = false
	pier.scale = Vector2.ONE * (452.0 / PILAR.get_height())
	pier.position = Vector2(seam - PILAR.get_width() * pier.scale.x * 0.5, -8.0)
	pier.modulate = Color("#b2a29b")
	rooms.add_child(pier)

	# The continuous skirting ties both door jambs to the same floor line.
	var skirting := _layer("ZocaloDelUmbral", -6)
	var sill := Polygon2D.new()
	var material := ShaderMaterial.new()
	material.shader = MARBLE
	material.set_shader_parameter("skirting_seam", seam)
	sill.material = material
	sill.position = Vector2(seam - 206.0, 424.0)
	sill.polygon = PackedVector2Array([Vector2(0, 0), Vector2(412, 0), Vector2(412, 20), Vector2(0, 20)])
	skirting.add_child(sill)


func _build_marble_floor() -> void:
	var floor_layer := _layer("MarbleFloor", -1)
	var stone: Texture2D = load(PIECES + "marmol-10-2.png")
	var image := stone.get_image()
	image.resize(780, 170, Image.INTERPOLATE_LANCZOS)
	var strip := ImageTexture.create_from_image(image)
	for floor_name in ["FloorLeft", "FloorRight"]:
		var body := stage.get_node(floor_name) as StaticBody2D
		var bounds := _collision_bounds(body)
		var slab := TextureRect.new()
		slab.position = to_local(body.to_global(bounds.position))
		slab.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		slab.stretch_mode = TextureRect.STRETCH_TILE
		slab.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slab.texture = strip
		slab.size = Vector2(bounds.size.x, 170)
		floor_layer.add_child(slab)

func _dress_geometry(trim: Node2D) -> void:
	var floors := [stage.get_node("FloorLeft"), stage.get_node("FloorRight")]
	for floor_body in floors:
		# El mármol toma la altura de las mismas colisiones.
		_hide_placeholders(floor_body, ["Surface", "Edge", "HazardEdge"])
	var bridge := stage.get_node("GalleryBridge")
	var bridge_bounds := _collision_bounds(bridge)
	_piece(bridge, "rail", Rect2(bridge_bounds.position - Vector2(0, 26), Vector2(bridge_bounds.size.x, 26)), Color("#a99590")).z_index = -1
	for body in stage.get_node("Platforms").get_children() + stage.get_node("Depot").get_children():
		var bounds := _collision_bounds(body)
		if bounds.size.y != 16:
			_dress_crate(body)
			continue
		_hide_placeholders(body, ["Surface", "Edge", "Base", "Marker", "Tread", "TreadRight"])
		if body.has_meta("recinto"):
			_build_gallery_balcony(body, bounds, ESCANO)
			continue
		if body.get_meta("archivo", "") == "pasadizo" or body.has_meta("estado"):
			_build_gallery_balcony(body, bounds)
			continue
		if body.has_meta("archivo"):
			var furnishing := Sprite2D.new()
			furnishing.name = "WalkableLedge"
			furnishing.texture = MESA if body.get_meta("archivo") == "mesa" else ESTANTE
			furnishing.centered = false
			furnishing.scale = Vector2.ONE * bounds.size.x / furnishing.texture.get_width()
			furnishing.position = bounds.position
			furnishing.z_index = -2
			body.add_child(furnishing)
			continue
		if body.name in [&"PlatformA1", &"PlatformA2", &"PlatformA3", &"PlatformB1", &"PlatformC1"]:
			_build_arcade(body, bounds)
			continue
		if body.name in [&"PlatformB2", &"PlatformC2"] or body.name.begins_with("Tribuna"):
			_build_gallery_balcony(body, bounds)
			continue
		var surface := _piece(body, "ledge", Rect2(bounds.position, Vector2(bounds.size.x, 20)), Color("#d2b7ad"))
		surface.name = "WalkableLedge"
		var rail := _piece(body, "rail", Rect2(bounds.position - Vector2(0, 27), Vector2(bounds.size.x, 27)),
			Color(0.78, 0.68, 0.67))
		rail.z_index = -1
		var world_top: Vector2 = body.to_global(bounds.position)
		for inset: float in [11.0, bounds.size.x - 41.0]:
			_piece(trim, "ledge", Rect2(to_local(world_top) + Vector2(inset, 12), Vector2(30, 15)), Color("#786265"))
		if body.name in [&"PlatformA2", &"PlatformB2", &"GateLedge"]:
			_piece(body, "bunting", Rect2(bounds.get_center().x - 31, bounds.position.y + 10, 62, 36), Color("#c7a2a4")).z_index = -1
	for body in stage.get_node("Obstacles").get_children():
		_dress_crate(body)


func _build_gallery_balcony(body: Node2D, bounds: Rect2, surface: Texture2D = TRIBUNA) -> void:
	var balcony := Sprite2D.new()
	balcony.name = "WalkableLedge"
	balcony.texture = surface
	balcony.centered = false
	balcony.scale = Vector2.ONE * bounds.size.x / surface.get_width()
	balcony.position = bounds.position
	balcony.z_index = -2
	body.add_child(balcony)
	var inset := bounds.size.x * 0.12
	var head := bounds.position.y + bounds.size.x * 0.065
	var factor := (444.0 - body.position.y - head) / PILAR.get_height()
	for x: float in [bounds.position.x + inset, bounds.end.x - inset]:
		var pier := Sprite2D.new()
		pier.texture = PILAR
		pier.centered = false
		pier.scale = Vector2.ONE * factor
		pier.position = Vector2(x - PILAR.get_width() * factor * 0.5, head)
		pier.z_index = -3
		body.add_child(pier)


func _build_arcade(body: Node2D, bounds: Rect2) -> void:
	var factor := bounds.size.x / ARCADA.get_width()
	var height := ARCADA.get_height() * factor
	var tiers := roundi((444.0 - body.position.y) / height)
	for tier in tiers:
		var arch := Sprite2D.new()
		arch.name = "WalkableLedge" if tier == 0 else "Arcada%d" % tier
		arch.texture = ARCADA
		arch.centered = false
		arch.scale = Vector2.ONE * factor
		arch.position = bounds.position + Vector2.DOWN * (tier * 64.0)
		arch.z_index = -2
		body.add_child(arch)


func _collision_bounds(body: Node) -> Rect2:
	var collider := body.get_node("CollisionShape2D") as CollisionShape2D
	var rectangle := collider.shape as RectangleShape2D
	return Rect2(collider.position - rectangle.size * 0.5, rectangle.size)


func _dress_crate(body: Node) -> void:
	_hide_placeholders(body, ["Surface", "Edge"])
	_piece(body, "crate" if _collision_bounds(body).size.x >= 60 else "box", _collision_bounds(body))


func _hide_placeholders(body: Node, names: Array) -> void:
	for child_name in names:
		var visual := body.get_node_or_null(child_name) as CanvasItem
		if visual != null:
			visual.hide()
