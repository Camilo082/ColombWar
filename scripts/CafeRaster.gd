extends "res://scripts/LlanoRaster.gd"

const PULLEY := preload("res://assets/levels/reino_cafe/correccion/polea.gdshader")
const CAFE_ROOT := "res://assets/levels/reino_cafe/correccion/"

var subsoil: Texture2D


func setup(names: Array) -> void:
	read_atlases()
	for district in names:
		plates.append(load(CAFE_ROOT + district + ".png"))
	landscape = _panel(self, Rect2(-660, -330, 1320, 805), LAND)
	landscape.z_index = -9


func read_atlases() -> void:
	var atlas: Texture2D = load(CAFE_ROOT + "props.png")
	var image := atlas.get_image()
	var cells := [
		Rect2i(106, 2, 168, 356), Rect2i(377, 35, 328, 307),
		Rect2i(730, 0, 347, 350), Rect2i(1085, 72, 363, 272),
		Rect2i(0, 431, 362, 246), Rect2i(380, 396, 318, 309),
		Rect2i(717, 394, 366, 310), Rect2i(1079, 436, 369, 239),
		Rect2i(39, 738, 294, 342), Rect2i(353, 782, 360, 244),
		Rect2i(714, 816, 365, 175), Rect2i(1086, 849, 362, 113),
	]
	for cell in cells:
		var part := image.get_region(cell)
		var ink := part.get_used_rect().grow(4).intersection(Rect2i(Vector2i.ZERO, cell.size))
		props.append(ImageTexture.create_from_image(part.get_region(ink)))
	atlas = load(CAFE_ROOT + "suelo.png")
	image = atlas.get_image()
	var band := image.get_height() / 3
	for row in 3:
		var section := image.get_region(Rect2i(0, band * row + 4, image.get_width(), band - 7))
		section.resize(1440, section.get_height() * 2 / 3, Image.INTERPOLATE_LANCZOS)
		soils.append(ImageTexture.create_from_image(section))
		if row == 1:
			var depth := section.get_height() - 70
			subsoil = ImageTexture.create_from_image(section.get_region(Rect2i(0, 70, section.get_width(), depth)))
	timber = ImageTexture.create_from_image(image.get_region(Rect2i(0, band * 2 + 5, 540, 29)))
	var upright := image.get_region(Rect2i(22, band * 2 + 8, 125, 19))
	upright.rotate_90(CLOCKWISE)
	post = ImageTexture.create_from_image(upright)
	steel = ImageTexture.create_from_image(image.get_region(Rect2i(0, 6, 540, 29)))


func make_prop(index: int, width: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = props[index]
	var size := sprite.texture.get_size()
	sprite.centered = false
	sprite.offset = Vector2(-size.x * 0.5, -size.y)
	sprite.scale = Vector2.ONE * (width / size.x)
	if index in [0, 1, 2, 3, 5, 7, 8]:
		var surface := ShaderMaterial.new()
		surface.shader = PULLEY if index == 5 else MOTION
		if index != 5:
			surface.set_shader_parameter("motion", 0 if index < 4 else 1)
		sprite.material = surface
	return sprite


func add_soil(band: Rect2, district: int) -> void:
	var material := 0 if district == 0 else 2 if district == 3 else 1
	var soil_height := soils[material].get_height()
	var tint: Color = [Color("#b1acab"), Color("#aaa496"), Color("#9aabaa"),
		Color("#b6aba0"), Color("#8f9a98")][district]
	_tile(self, Rect2(band.position, Vector2(band.size.x, soil_height)), soils[material], -1).modulate = tint
	if district == 4:
		var depth_origin := band.position + Vector2(0, soil_height)
		var depth := Rect2(depth_origin, Vector2(band.size.x, 550.0 - depth_origin.y))
		_tile(self, depth, subsoil, -1).modulate = tint.darkened(0.21)


func trestle(parent: Node2D, bounds: Rect2, ground_y: float, bridge: bool) -> void:
	var depth := ground_y - parent.position.y - bounds.end.y
	if depth > 0:
		var gap := 119 if bridge else maxi(34, int(bounds.size.x) - 30)
		for x in range(int(bounds.position.x) + 10, int(bounds.end.x) - 8, gap):
			var upright := _tile(parent, Rect2(x, bounds.end.y, 11, depth), post, -3)
			upright.modulate = Color("#8f8473")
	if bridge:
		for x in range(int(bounds.position.x), int(bounds.end.x) - 8, 104):
			var width := minf(108, bounds.end.x - x)
			var rail := make_prop(10, width)
			rail.position = Vector2(x + width * 0.5, bounds.position.y + 3)
			rail.scale.y *= 0.62
			rail.z_index = -2
			parent.add_child(rail)




