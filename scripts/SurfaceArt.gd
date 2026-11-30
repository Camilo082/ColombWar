extends Node2D

const TILE_SHEET := preload("res://assets/terrain/terrain_tiles.png")
const TILE_SIZE: int = 16

@export_enum("Sierra", "Urbano", "Nocturno") var palette: int = 0
@export var level_width: int = 5120

var tiles: Array[ImageTexture] = []
var surfaces: Array[Rect2] = []
var tile_indices: PackedInt32Array


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var image := TILE_SHEET.get_image()
	for index in range(4):
		var tile := image.get_region(Rect2i(index * TILE_SIZE, palette * TILE_SIZE, TILE_SIZE, TILE_SIZE))
		tile.resize(32, 32, Image.INTERPOLATE_NEAREST)
		tiles.append(ImageTexture.create_from_image(tile))

	for child in get_parent().get_children():
		if child.name in [&"FloorLeft", &"FloorRight"]:
			_add_surface(child)
		elif child.name in [&"Platforms", &"Obstacles", &"Depot", &"Street"]:
			for body in child.get_children():
				_add_surface(body)
	queue_redraw()


func _add_surface(node: Node) -> void:
	var body := node as StaticBody2D
	if body == null:
		return
	var collider := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collider == null or not (collider.shape is RectangleShape2D):
		return
	var shape := collider.shape as RectangleShape2D
	var rect := Rect2(to_local(collider.global_position) - shape.size * 0.5, shape.size)
	if body.name in [&"Ground", &"FloorLeft", &"FloorRight"]:
		# The original top strip still marks the edges of the pit and street.
		rect.position.y += 7.0
		rect.size.y -= 7.0
		tile_indices.append(0)
	elif collider.one_way_collision:
		tile_indices.append(2)
	else:
		tile_indices.append(3)
	surfaces.append(rect)


func _draw() -> void:
	if tiles.is_empty():
		return
	for index in range(surfaces.size()):
		draw_texture_rect(tiles[tile_indices[index]], surfaces[index], true)
		if tile_indices[index] == 0:
			var surface := surfaces[index]
			draw_texture_rect(tiles[1], Rect2(surface.position, Vector2(surface.size.x, 9)), true)
	_draw_details()


func _draw_details() -> void:
	for index in range(1, floori(level_width / 120.0)):
		var x := float(index * 120 + (index * 31) % 53)
		if palette == 0:
			if x > 2060.0 and x < 2260.0:
				continue
			var grass := Color(0.35, 0.51, 0.45)
			draw_rect(Rect2(x, 438, 4, 6), grass)
			draw_rect(Rect2(x - 4, 435, 4, 6), grass.darkened(0.18))
			draw_rect(Rect2(x + 4, 433, 3, 9), grass.lightened(0.12))
			if index % 3 == 0:
				draw_rect(Rect2(x + 10, 439, 12, 5), Color(0.51, 0.56, 0.50))
		else:
			var marking := Color(0.46, 0.46, 0.39) if palette == 1 else Color(0.35, 0.41, 0.42)
			draw_rect(Rect2(x, 481, 39, 3), marking)
			if index % 3 == 0:
				draw_rect(Rect2(x - 5, 456, 11, 6), marking.darkened(0.25))
				draw_rect(Rect2(x - 2, 457, 5, 1), marking)
