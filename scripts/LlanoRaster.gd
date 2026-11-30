extends Node2D

const ROOT := "res://assets/levels/ley_llano/correccion/"
const LAND := preload("res://assets/levels/ley_llano/correccion/paisaje.gdshader")
const MOTION := preload("res://assets/levels/ley_llano/correccion/movimiento.gdshader")
const WATER := preload("res://assets/levels/ley_llano/correccion/agua.gdshader")

var plates: Array[Texture2D] = []
var landscape: ColorRect


func setup(names: Array) -> void:
	read_atlases()
	for name in names:
		plates.append(load(ROOT + name + ".png"))
	landscape = _panel(self, Rect2(-660, -310, 1320, 780), LAND)
	landscape.z_index = -9


func update_view(center: Vector2, limits: Array, zone: int) -> void:
	landscape.position.x = floorf(center.x) - 660
	var boundary: float = limits[zone]
	var first := zone
	if zone > 0 and center.x < boundary + 300:
		first = zone - 1
	var second := mini(first + 1, plates.size() - 1)
	boundary = limits[first + 1]
	var blend := smoothstep(boundary - 300, boundary + 300, center.x)
	var shift := Vector2(
		remap(clampf(center.x, limits[first], limits[first + 1]), limits[first], limits[first + 1], 0.0, 0.40),
		remap(clampf(center.x, limits[second], limits[second + 1]), limits[second], limits[second + 1], 0.0, 0.40))
	var surface := landscape.material as ShaderMaterial
	surface.set_shader_parameter("origin", plates[first])
	surface.set_shader_parameter("next", plates[second])
	surface.set_shader_parameter("pan", shift)
	surface.set_shader_parameter("blend", blend)


func add_water(band: Rect2, zone: int) -> ColorRect:
	var water := _panel(self, band, WATER)
	water.z_index = -6
	var surface := water.material as ShaderMaterial
	surface.set_shader_parameter("landscape", plates[zone])
	surface.set_shader_parameter("offset_x", fposmod(band.position.x * 0.00053, 1.0))
	surface.set_shader_parameter("flow", band.size.x / 1360.0)
	return water


func _panel(parent: Node, bounds: Rect2, shader: Shader) -> ColorRect:
	var layer := ColorRect.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.position = bounds.position
	layer.size = bounds.size
	var surface := ShaderMaterial.new()
	surface.shader = shader
	layer.material = surface
	parent.add_child(layer)
	return layer


var props: Array[Texture2D] = []
var soils: Array[Texture2D] = []
var timber: Texture2D
var post: Texture2D
var steel: Texture2D


func read_atlases() -> void:
	var object_atlas: Texture2D = load(ROOT + "props.png")
	var image := object_atlas.get_image()
	var cells := [
		Rect2i(0, 0, 385, 350), Rect2i(385, 0, 365, 350),
		Rect2i(750, 0, 360, 350), Rect2i(1110, 0, 338, 350),
		Rect2i(0, 350, 380, 367), Rect2i(380, 350, 314, 367),
		Rect2i(695, 350, 405, 367), Rect2i(1100, 350, 348, 367),
		Rect2i(0, 717, 373, 369), Rect2i(373, 717, 370, 369),
		Rect2i(743, 717, 365, 369), Rect2i(1108, 717, 340, 369),
	]
	for cell in cells:
		var sprite := image.get_region(cell)
		var ink := sprite.get_used_rect().grow(3).intersection(Rect2i(Vector2i.ZERO, cell.size))
		props.append(ImageTexture.create_from_image(sprite.get_region(ink)))
	timber = ImageTexture.create_from_image(image.get_region(Rect2i(1173, 514, 183, 20)))
	post = ImageTexture.create_from_image(image.get_region(Rect2i(1143, 480, 17, 180)))
	var soil_atlas: Texture2D = load(ROOT + "soil.png")
	image = soil_atlas.get_image()
	var band_height := image.get_height() / 3
	for row in 3:
		var offset := [29, 3, 3][row] as int
		var material := image.get_region(Rect2i(0, row * band_height + offset, image.get_width(), band_height - offset))
		material.resize(1448, material.get_height() * 2 / 3, Image.INTERPOLATE_LANCZOS)
		soils.append(ImageTexture.create_from_image(material))
	steel = ImageTexture.create_from_image(image.get_region(Rect2i(80, 487, 515, 38)))


func make_prop(index: int, width: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = props[index]
	var size := sprite.texture.get_size()
	sprite.centered = false
	sprite.offset = Vector2(-size.x * 0.5, -size.y)
	sprite.scale = Vector2.ONE * (width / size.x)
	if index in [0, 1, 2, 3, 4, 5, 9]:
		var surface := ShaderMaterial.new()
		surface.shader = MOTION
		surface.set_shader_parameter("motion", 1 if index < 4 else 2 if index == 9 else 0)
		sprite.material = surface
	return sprite


func add_soil(band: Rect2, district: int) -> void:
	var tile := _tile(self, Rect2(band.position, Vector2(band.size.x, maxf(band.size.y, 154.0))),
		soils[0 if district < 2 else 1 if district < 4 else 2], -1)
	if district < 2:
		tile.modulate = Color("#a3a494")


func deck(parent: Node2D, bounds: Rect2, industrial: bool) -> void:
	var surface := _tile(parent, bounds, steel if industrial else timber, -1)
	surface.modulate = Color("#b2aaa0")
	var lip := ColorRect.new()
	lip.position = bounds.position
	lip.size = Vector2(bounds.size.x, 2)
	lip.color = Color("#9c8c74") if not industrial else Color("#938f83")
	lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lip.z_index = -1
	parent.add_child(lip)


func trestle(parent: Node2D, bounds: Rect2, ground_y: float, bridge: bool) -> void:
	var depth := minf(142.0, ground_y - parent.position.y - bounds.end.y)
	if depth <= 0:
		return
	var spacing := 123 if bridge else maxi(38, int(bounds.size.x) - 32)
	for x in range(int(bounds.position.x) + 9, int(bounds.end.x) - 7, spacing):
		var brace := _tile(parent, Rect2(x, bounds.end.y, 9.0, depth), post, -3)
		brace.modulate = Color("#888379")
	if bridge:
		var x := bounds.position.x
		while x < bounds.end.x - 10:
			var railing := make_prop(7, minf(86.0, bounds.end.x - x))
			railing.position = Vector2(x + minf(86.0, bounds.end.x - x) * 0.5, bounds.position.y + 5)
			railing.scale.y *= 0.52
			railing.modulate = Color("#a39a84")
			railing.z_index = -2
			parent.add_child(railing)
			x += 82.0


func _tile(parent: Node2D, bounds: Rect2, texture: Texture2D, depth: int) -> TextureRect:
	var tile := TextureRect.new()
	tile.texture = texture
	tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.stretch_mode = TextureRect.STRETCH_TILE
	tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = bounds.position
	tile.size = bounds.size
	tile.z_index = depth
	parent.add_child(tile)
	return tile


