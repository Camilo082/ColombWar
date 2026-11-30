extends RefCounted

const BASE := preload("res://scripts/CafeActorArt.gd")


static func frames(stage: Node, role: int) -> SpriteFrames:
	var cache: Dictionary = stage.get_meta("llano_frames", {})
	if cache.has(role):
		return cache[role]
	var source := BASE.frames(stage, 2 if role == 0 else 1 if role < 5 else role - 2)
	var result := source.duplicate() as SpriteFrames
	for clip in result.get_animation_names():
		for frame in result.get_frame_count(clip):
			var image := source.get_frame_texture(clip, frame).get_image()
			if clip != &"die":
				_paint(image, role, frame, clip)
			result.set_frame(clip, frame, ImageTexture.create_from_image(image))
	cache[role] = result
	stage.set_meta("llano_frames", cache)
	return result


static func _paint(image: Image, role: int, frame: int, clip: StringName) -> void:
	var leather := Color("#9a785c")
	var ink := Color("#2e2a2a")
	var brass := Color("#ad936a")
	var swing := frame % 4
	if role < 5:
		_box(image, 18, 6, 22, 3, ink)
		_box(image, 22, 3, 13, 4, leather)
		_box(image, 24, 5, 11, 1, brass)
		for foot in [23, 31]:
			var stride: int = [0, 4, 0, -4, 0, 4][frame] if clip == &"walk" else 0
			_box(image, foot + stride * (1 if foot == 23 else -1), 39, 5, 1, brass)
		if role >= 2:
			image.fill_rect(Rect2i(36, 20, 15, 17), Color.TRANSPARENT)
		match role:
			0:
				_box(image, 32, 13 + swing / 2, 5, 3, leather)
			1:
				_box(image, 37, 30, 10, 7, ink)
				_box(image, 38, 30, 8, 4, Color("#8d9490"))
			2:
				_box(image, 46, 10, 3, 29, leather)
				for string in 9:
					_box(image, 37 + string, 15 + string / 2, 1, 17 + string / 2, brass)
				_box(image, 35, 34, 14, 4, leather)
				_box(image, 38 + swing, 24, 3, 2, Color("#b89c7a"))
			3:
				_box(image, 26, 22, 15, 11, ink)
				_box(image, 27, 23, 13, 9, leather)
				_box(image, 38, 22, 13, 3, leather)
				_box(image, 34, 25, 3, 3, ink)
				_box(image, 32 + swing, 23, 2, 6, brass)
			4:
				for side in [0, 1]:
					var hand: int = 15 + side * 27
					var up: int = 16 + (swing if side == 0 else 3 - swing)
					_box(image, hand + 2, up + 3, 2, 5, leather)
					_box(image, hand, up, 6, 5, brass)
		return
	var steel := Color("#766451") if role == 5 else Color("#5c7372")
	_box(image, 17, 13, 21, 18, ink)
	_box(image, 19, 15, 17, 13, steel)
	_box(image, 21, 16, 12, 2, brass)
	_box(image, 24, 21, 8, 4, Color("#b87d59"))
	if role == 5:
		for blade in 4:
			_box(image, 41 + blade % 2 * 2, 16 + blade * 3, 7, 2, steel.lightened(0.31))
		_box(image, 27, 4, 5, 4, brass)
	else:
		_box(image, 14, 15, 5, 14, steel.lightened(0.18))
		_box(image, 16, 11, 4, 4, brass)
		_box(image, 27, 5, 10, 2, Color("#b9ad7b"))


static func _box(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h), color)
