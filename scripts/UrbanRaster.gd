extends "res://scripts/LlanoRaster.gd"

var art_path: String
var material_rows: Array[Vector2i] = []


func setup(names: Array) -> void:
	for district in names:
		plates.append(load(art_path + district + ".png"))
	landscape = _panel(self, Rect2(-710, -300, 1420, 755), LAND)
	landscape.z_index = -8
	read_atlases()


func update_view(center: Vector2, limits: Array, zone: int) -> void:
	super(center, limits, zone)
	landscape.position.x -= 50.0


func read_atlases() -> void:
	var atlas: Texture2D = load(art_path + "suelo.png")
	var image := atlas.get_image()
	var band := image.get_height() / 3
	for row in 3:
		var range_y := Vector2i(band * row + 4, band * (row + 1) - 4) if material_rows.is_empty() else material_rows[row]
		var section := image.get_region(Rect2i(0, range_y.x, image.get_width(), range_y.y - range_y.x))
		section.resize(1180, 120, Image.INTERPOLATE_LANCZOS)
		soils.append(ImageTexture.create_from_image(section))
	timber = ImageTexture.create_from_image(soils[0].get_image().get_region(Rect2i(32, 0, 460, 19)))
	var column := soils[1].get_image().get_region(Rect2i(32, 9, 232, 20))
	column.rotate_90(CLOCKWISE)
	post = ImageTexture.create_from_image(column)
	steel = ImageTexture.create_from_image(soils[1].get_image().get_region(Rect2i(32, 0, 460, 19)))

func band(bounds: Rect2, material: int, label: String) -> void:
	var tile := _tile(self, bounds, soils[material], -1)
	tile.name = label


func cut(texture: Texture2D, region: Rect2i) -> ImageTexture:
	var part := texture.get_image().get_region(region)
	var trimmed := part.get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO, region.size))
	return ImageTexture.create_from_image(part.get_region(trimmed))


func sprite(parent: Node2D, texture: Texture2D, rect: Rect2, depth: int) -> Sprite2D:
	var prop := Sprite2D.new()
	prop.texture = texture
	prop.centered = false
	prop.position = rect.position
	prop.scale = rect.size / texture.get_size()
	prop.z_index = depth
	parent.add_child(prop)
	return prop


func trestle(parent: Node2D, bounds: Rect2, ground_y: float, bridge: bool) -> void:
	var depth := ground_y - parent.position.y - bounds.end.y
	if depth <= 0.0:
		return
	var spacing := 118 if bridge else maxi(34, int(bounds.size.x) - 30)
	for x in range(int(bounds.position.x) + 9, int(bounds.end.x) - 8, spacing):
		var upright := _tile(parent, Rect2(x, bounds.end.y, 9.0, depth), post, -3)
		upright.modulate = Color("#85817c")
