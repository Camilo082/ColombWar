extends RefCounted

const BASE := preload("res://scripts/BogothamActorArt.gd")


static func frames(stage: Node, role: int) -> SpriteFrames:
	var costumes: Dictionary = stage.get_meta("cafe_frames", {})
	if costumes.has(role):
		return costumes[role]
	var base_role: int = [1, 4, 4, 5, 6][role]
	var source := BASE.frames(base_role)
	var result := source.duplicate() as SpriteFrames
	for clip in result.get_animation_names():
		for index in result.get_frame_count(clip):
			var image := source.get_frame_texture(clip, index).get_image()
			if clip != &"die":
				_detail(image, role, index, clip)
			result.set_frame(clip, index, ImageTexture.create_from_image(image))
	costumes[role] = result
	stage.set_meta("cafe_frames", costumes)
	return result


static func _detail(image: Image, role: int, frame: int, clip: StringName) -> void:
	var soil := Color("#353435")
	var flax := Color("#9b8a67")
	var leaf := Color("#627067")
	var cherry := Color("#8a5352")
	if role < 3:
		_box(image, 19, 5, 22, 3, soil)
		_box(image, 22, 2, 13, 5, flax)
		_box(image, 23, 5, 12, 1, soil)
		_box(image, 17, 15, 21, 9, Color("#776c5d"))
		for stripe in range(17, 37, 4):
			_box(image, stripe, 17, 2, 7, flax)
		if role == 0:
			var raise_hand := frame % 4
			_box(image, 34, 25, 13, 11, soil)
			_box(image, 35, 25, 11, 8, flax)
			for rib in range(36, 46, 3):
				_box(image, rib, 26, 1, 6, soil)
			_box(image, 39, 24 - raise_hand, 5, 3, cherry)
		elif role == 1:
			_box(image, 35, 23, 12, 10, soil)
			_box(image, 36, 24, 10, 8, flax)
			_box(image, 39 + frame % 3, 22, 4, 3, leaf)
		else:
			_box(image, 35, 25, 9, 7, soil)
			_box(image, 36, 26, 4, 2, flax)
		return
	var metal := Color("#6c7164") if role == 3 else Color("#75605b")
	_box(image, 18, 14, 20, 14, soil)
	_box(image, 19, 15, 18, 11, metal)
	_box(image, 20, 16, 15, 2, metal.lightened(0.34))
	_box(image, 24, 20, 10, 5, cherry if role == 4 else leaf.lightened(0.25))
	for rivet in [21, 35]:
		_box(image, rivet, 22, 2, 2, flax)
	_box(image, 21, 3, 17, 6, soil)
	_box(image, 24, 4, 13, 4, metal)
	_box(image, 28, 5, 7, 1, flax)
	if clip in [&"strike", &"windup"] and role == 3:
		_box(image, 40, 15, 8, 13, metal)
		for tooth in 3:
			_box(image, 46, 16 + tooth * 4, 4, 2, flax)


static func _box(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h), color)
