extends RefCounted

const INK := Color("#171b23")
const EDGE := Color("#242832")
const BONE := Color("#b19378")
const CLOTH := [Color("#73513f"), Color("#456268"), Color("#655569"),
	Color("#7c6243"), Color("#435666"), Color("#586d65"), Color("#645666")]
static var cache: Dictionary = {}


static func frames(role: int) -> SpriteFrames:
	if cache.has(role):
		return cache[role]
	var sheet := SpriteFrames.new()
	sheet.remove_animation(&"default")
	var clips := {&"idle": 4, &"walk": 6}
	if role >= 5:
		clips.merge({&"run": 6, &"windup": 4, &"aim": 4, &"strike": 4, &"shoot": 5,
			&"recover": 4, &"hit": 3, &"die": 6})
	for clip in clips:
		sheet.add_animation(clip)
		sheet.set_animation_speed(clip, 7.0 if clip == &"idle" else 11.0)
		sheet.set_animation_loop(clip, clip in [&"idle", &"walk", &"run", &"aim"])
		for index in clips[clip]:
			sheet.add_frame(clip, _frame(role, clip, index))
	cache[role] = sheet
	return sheet


static func _frame(role: int, clip: StringName, index: int) -> ImageTexture:
	var image := Image.create_empty(54, 44, false, Image.FORMAT_RGBA8)
	var coat: Color = CLOTH[role]
	var walking := clip in [&"walk", &"run"]
	var sway: int = [0, 1, 0, -1, 0, 1][index]
	var bob := absi(sway) if walking else 0
	var head_y := 5 + bob
	var torso_y := 14 + bob
	var skin := BONE if role < 5 else Color("#849298")
	var front := 27 + (4 if clip in [&"strike", &"shoot"] else 0)
	var stride := 4 * sway if walking else 0
	var arm := int(clip in [&"aim", &"shoot", &"strike", &"windup"])
	if clip == &"die":
		var fall := mini(index * 4, 18)
		_box(image, 13 - fall / 3, 23 + fall / 2, 22 + fall, 16 - fall / 2, INK)
		_box(image, 15 - fall / 3, 25 + fall / 2, 16 + fall, 10 - fall / 3, coat)
		_box(image, 33 + fall / 3, 27 + fall / 2, 6, 5, skin.darkened(0.35))
		return ImageTexture.create_from_image(image)
	if role == 2:
		_wheel(image, 14, 35, index)
		_wheel(image, 40, 35, index)
		for step in 13:
			_box(image, 14 + step, 34 - step / 2, 2, 2, Color("#878976"))
			_box(image, 27 + step, 28 + step / 2, 2, 2, Color("#878976"))
		_box(image, 37, 25, 7, 2, EDGE)
		_box(image, 24 + sway * 3, 30, 8, 3, INK)
	else:
		for leg in 2:
			var x := 21 + leg * 8 + (stride if leg == 0 else -stride)
			_box(image, x, 29, 6, 12, INK)
			_box(image, x + 1, 30, 3, 7, coat.darkened(0.32 + 0.12 * leg))
			_box(image, x, 38, 8, 3, EDGE.lightened(0.19))
	_box(image, 18, torso_y - 1, 20, 18 - (4 if role == 2 else 0), INK)
	_box(image, 20, torso_y, 16, 15 - (4 if role == 2 else 0), coat)
	_box(image, 20, torso_y + 2, 4, 12 - (4 if role == 2 else 0), coat.lightened(0.35))
	_box(image, 29, torso_y + 4, 5, 10 - (4 if role == 2 else 0), coat.darkened(0.32))
	_box(image, 22, head_y - 2, 14, 12, INK)
	_box(image, 23, head_y + 1, 12, 8, skin.darkened(0.24))
	_box(image, 24, head_y + 1, 8, 3, skin)
	_box(image, 33, head_y + 4, 4, 3, skin)
	_box(image, 32, head_y + 4, 2, 1, INK)
	match role:
		0:
			_box(image, 20, head_y - 1, 19, 3, coat.lightened(0.31))
			_box(image, 33, 22, 15, 3, Color("#b09272"))
			_box(image, 35, 15, 4, 7, Color("#9f735f"))
			_box(image, 41, 16 + absi(sway), 4, 6, Color("#b7b9a5"))
			_box(image, 41 + sway, 12 - absi(sway), 2, 2, Color("#999f9c"))
		1:
			_box(image, 17, 18, 19, 15, Color("#8a7660"))
			_box(image, 20, 19, 2, 11, coat)
			_box(image, 33, 21 + sway, 12, 6, Color("#9d7757"))
			for item in 3:
				_box(image, 34 + item * 3, 20 + sway, 2, 3, [BONE, coat, skin][item])
		2:
			_box(image, 24, head_y - 1, 14, 5, Color("#ad8462"))
			_box(image, 30, 18 + bob, 10, 4, coat.lightened(0.27))
			_box(image, 36, 21, 4, 6, BONE)
		3:
			_box(image, 20, head_y - 1, 18, 3, Color("#44414f"))
			_box(image, 26, 22, 14, 10, Color("#9a6344"))
			_box(image, 34, 22, 14, 3, Color("#a78560"))
			_box(image, 31 + sway, 22, 3, 6, BONE)
			_box(image, 30, 26, 3, 2, INK)
		4:
			_box(image, 16, 17, 8, 14, Color("#7b6c5e"))
			_box(image, 35, 23 + sway, 9, 13, Color("#574955"))
			_box(image, 37, 21 + sway, 4, 3, Color("#8b786c"))
		5, 6:
			_box(image, 21, head_y - 1, 16, 4, coat.lightened(0.32))
			_box(image, 27, head_y + 4, 9, 2, Color("#dbaa72"))
			_box(image, 19, 23, 5, 2, Color("#b2946d"))
			_box(image, front + 4, 19 - 4 * arm, 13, 7, INK)
			_box(image, front + 5, 20 - 4 * arm, 11, 4, coat.lightened(0.38))
			_box(image, front + 14, 21 - 4 * arm, 3, 2, Color("#ce9d72"))
			if role == 6:
				_box(image, 16, 14, 4, 17, Color("#7c7064"))
				_box(image, 14, 18, 3, 8, EDGE)
				_box(image, 20, 26, 4, 6, Color("#9a664f"))
	# Break up large flats with a few controlled thread, brass and rivet pixels.
	for dot in 15:
		var x := 20 + posmod(dot * 9 + role, 15)
		var y := torso_y + posmod(dot * 13, 12)
		var tint := image.get_pixel(x, y)
		if tint.a > 0.0 and tint != INK:
			image.set_pixel(x, y, tint.lightened(0.17 if dot % 3 == 0 else -0.12))
	return ImageTexture.create_from_image(image)


static func _wheel(image: Image, x: int, y: int, frame: int) -> void:
	for row in range(-6, 7):
		for column in range(-6, 7):
			var radius := column * column + row * row
			if radius <= 39 and (radius >= 23 or absi(column + row * (frame % 2)) <= 0 or row == 0):
				image.set_pixel(x + column, y + row, EDGE.lightened(0.17) if radius < 30 else INK)


static func _box(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h), color)
