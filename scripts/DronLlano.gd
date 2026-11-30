extends "res://scripts/FlyingEnemy.gd"


func _ready() -> void:
	const ATLAS_KEY := &"llano_inspection_drone"
	if not get_parent().has_meta(ATLAS_KEY):
		var image := Image.create_empty(160, 40, false, Image.FORMAT_RGBA8)
		for pose in 4:
			var origin := pose * 40
			var rotor := pose % 2
			_stamp(image, origin, Rect2i(4, 11, 32, 3), Color("#282e31"))
			_stamp(image, origin, Rect2i(3 + rotor, 10, 34 - 2 * rotor, 1), Color("#9d8a65"))
			_stamp(image, origin, Rect2i(7, 14, 26, 14), Color("#313737"))
			_stamp(image, origin, Rect2i(10, 16, 20, 9), Color("#607371"))
			_stamp(image, origin, Rect2i(13, 17, 14, 3), Color("#8b9a8e"))
			_stamp(image, origin, Rect2i(25, 20, 7, 3), Color("#e0a36d") if pose == 3 else Color("#beaa70"))
			_stamp(image, origin, Rect2i(15, 27, 10, 4), Color("#8b6557"))
			_stamp(image, origin, Rect2i(17, 30 - rotor, 5, 2), Color("#b28261"))
		get_parent().set_meta(ATLAS_KEY, ImageTexture.create_from_image(image))
	visual_sheet = get_parent().get_meta(ATLAS_KEY)
	super()


func _stamp(image: Image, origin: int, area: Rect2i, tint: Color) -> void:
	area.position.x += origin
	image.fill_rect(area, tint)
