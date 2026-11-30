extends Node2D

const SHEET := preload("res://assets/terrain/mission_panels.png")

@export_range(0, 2) var motif: int = 0
@export var width: int = 5120
@export var depth: float = 0.17


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		position.x = floorf((camera.get_screen_center_position().x - get_viewport_rect().size.x * 0.5) * depth)


func _draw() -> void:
	var region := Rect2(motif * 96, 0, 96, 64)
	var palette := [Color(0.88, 0.88, 1.0), Color(0.85, 0.96, 0.91), Color(0.78, 0.99, 0.85)]
	for x in range(0, width + 576, 288):
		var y := 252.0 if motif == 0 else 259.0 + float(floori(x / 288.0) % 3) * 4.0
		draw_texture_rect_region(SHEET, Rect2(x, y, 288, 192), region, palette[motif])
