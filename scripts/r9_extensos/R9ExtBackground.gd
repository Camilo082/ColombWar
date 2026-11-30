extends Sprite2D
@export var world_width: float = 32000.0
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or texture == null:
		return
	var extent := get_viewport_rect().size / cam.zoom
	var size := texture.get_size()
	var s := maxf(extent.y / size.y, extent.x / size.x)
	scale = Vector2.ONE * s
	var center := cam.get_screen_center_position()
	var t := clampf((center.x - extent.x * 0.5) / maxf(1.0, world_width - extent.x), 0.0, 1.0)
	position = center - extent * 0.5 - Vector2(maxf(0.0, size.x * s - extent.x) * t, 0.0)
