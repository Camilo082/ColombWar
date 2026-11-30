extends RefCounted

const ATLAS := preload("res://assets/levels/reino_cafe/correccion/oficios.png")
const CROPS := [Rect2i(175, 18, 226, 510), Rect2i(592, 8, 322, 520), Rect2i(1118, 8, 235, 520)]


static func frames(stage: Node, occupation: int) -> SpriteFrames:
	var costumes: Dictionary = stage.get_meta("cafe_civil_frames", {})
	if costumes.has(occupation):
		return costumes[occupation]
	var source := ATLAS.get_image().get_region(CROPS[occupation])
	source = source.get_region(source.get_used_rect())
	source.resize(roundi(source.get_width() * 60.0 / source.get_height()), 60, Image.INTERPOLATE_LANCZOS)
	var result := SpriteFrames.new()
	result.remove_animation(&"default")
	for pose in [&"idle", &"walk"]:
		result.add_animation(pose)
		var walking: bool = pose == &"walk"
		result.set_animation_speed(pose, 10 if walking else 5)
		for step in 8:
			var phase := step * TAU / 8.0
			var frame := Image.create_empty(source.get_width() + 12, 64, false, Image.FORMAT_RGBA8)
			for y in source.get_height():
				for x in source.get_width():
					var lower := smoothstep(43.0, 59.0, y)
					var side := 1 if x > source.get_width() * 0.52 else -1
					var stride := roundi(sin(phase) * lower * side * 3.0) if walking else 0
					var flex := roundi(sin(phase) * (1.0 - lower)) if walking else roundi(sin(phase) * (1.0 - y / 60.0))
					var pixel := source.get_pixel(clampi(x - stride, 0, source.get_width() - 1), y)
					frame.set_pixel(x + 6, y + 3 - flex, pixel)
			result.add_frame(pose, ImageTexture.create_from_image(frame))
	costumes[occupation] = result
	stage.set_meta("cafe_civil_frames", costumes)
	return result

