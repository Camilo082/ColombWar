extends RefCounted

const ATLAS := preload("res://assets/terrain/mission_pickups.png")


static func mount(parent: Node2D, index: int, size: float) -> void:
	for child in parent.get_children():
		if child is Polygon2D:
			child.hide()
	var icon := Sprite2D.new()
	icon.texture = ATLAS
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.region_enabled = true
	icon.region_filter_clip_enabled = true
	icon.region_rect = Rect2(index * 24, 0, 24, 24)
	icon.scale = Vector2.ONE * size
	parent.add_child(icon)
