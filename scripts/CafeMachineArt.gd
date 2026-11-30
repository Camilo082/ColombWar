extends RefCounted

const ATLAS := preload("res://assets/levels/reino_cafe/correccion/automatas.png")
const CLIPS := {
	&"idle": [0, 0, 0, 0], &"walk": [0, 1, 0, 1, 0, 1], &"run": [1, 0, 1, 0, 1, 0],
	&"windup": [0, 0, 2, 2], &"aim": [0, 2, 2, 2], &"strike": [2, 3, 3, 0],
	&"shoot": [2, 3, 3, 2, 0], &"recover": [3, 2, 2, 0], &"hit": [2, 0, 2],
	&"die": [3, 2, 2, 2, 2, 2],
}


static func frames(stage: Node, row: int) -> SpriteFrames:
	var costumes: Dictionary = stage.get_meta("cafe_machine_frames", {})
	if costumes.has(row):
		return costumes[row]
	var atlas := ATLAS.get_image()
	var bounds := [0, 433, 853, 1265, atlas.get_width()]
	var textures: Array[ImageTexture] = []
	for column in 4:
		var area := Rect2i(bounds[column], row * 443, bounds[column + 1] - bounds[column], 443)
		var sprite := atlas.get_region(area)
		sprite = sprite.get_region(sprite.get_used_rect())
		var dimensions := Vector2i(roundi(sprite.get_width() * 0.15), roundi(sprite.get_height() * 0.15))
		sprite.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
		var frame := Image.create_empty(94, 76, false, Image.FORMAT_RGBA8)
		var pivot_x := 44 if column == 3 else 47
		frame.blit_rect(sprite, Rect2i(Vector2i.ZERO, dimensions),
			Vector2i(pivot_x - dimensions.x / 2, 71 - dimensions.y))
		textures.append(ImageTexture.create_from_image(frame))
	var result := SpriteFrames.new()
	result.remove_animation(&"default")
	for clip in CLIPS:
		result.add_animation(clip)
		result.set_animation_speed(clip, 7.0 if clip == &"idle" else 11.0)
		result.set_animation_loop(clip, clip in [&"idle", &"walk", &"run", &"aim"])
		for pose in CLIPS[clip]:
			result.add_frame(clip, textures[pose])
	costumes[row] = result
	stage.set_meta("cafe_machine_frames", costumes)
	return result
