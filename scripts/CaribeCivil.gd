extends "res://scripts/AmbientNPC.gd"

const COSTUMES := preload("res://assets/levels/caribe_10_2/oficios.png")
const CELLS := [
	[Rect2i(117, 41, 361, 452), Rect2i(117, 548, 361, 456)],
	[Rect2i(640, 4, 261, 490), Rect2i(630, 511, 268, 494)],
	[Rect2i(1100, 2, 237, 492), Rect2i(1083, 508, 303, 501)],
]
@export_range(0, 2) var occupation: int


func _ready() -> void:
	var costumes: Dictionary = get_parent().get_meta("caribe_costumes", {})
	if not costumes.has(occupation):
		costumes[occupation] = _make_costume()
		get_parent().set_meta("caribe_costumes", costumes)
	animation.sprite_frames = costumes[occupation]
	animation.scale = Vector2.ONE
	animation.position.y = _foot_offset() - 30.0
	settle_on_terrain = true
	terrain_support_mask = 9
	if occupation == 2:
		routine = Routine.PATROL
		patrol_limit = 72.0
		patrol_speed = 32.0
	super()


func _make_costume() -> SpriteFrames:
	var atlas := COSTUMES.get_image()
	var poses: Array[ImageTexture] = []
	for bounds in CELLS[occupation]:
		var part := atlas.get_region(bounds)
		part.convert(Image.FORMAT_RGBA8)
		var data := part.get_data()
		for index in range(3, data.size(), 4):
			data[index] = clampi((int(data[index]) - 225) * 255 / 26, 0, 255)
		part.set_data(part.get_width(), part.get_height(), false, Image.FORMAT_RGBA8, data)
		part = part.get_region(part.get_used_rect())
		var height := 49 if occupation == 0 else 60
		var width := roundi(part.get_width() * float(height) / part.get_height())
		part.resize(width, height, Image.INTERPOLATE_LANCZOS)
		var pose := Image.create_empty(64, 66, false, Image.FORMAT_RGBA8)
		pose.blit_rect(part, Rect2i(0, 0, width, height), Vector2i((64 - width) / 2, 63 - height))
		poses.append(ImageTexture.create_from_image(pose))
	var clips := SpriteFrames.new()
	clips.remove_animation(&"default")
	clips.add_animation(&"idle")
	clips.set_animation_speed(&"idle", 3 if occupation == 1 else 2)
	clips.add_frame(&"idle", poses[0])
	if occupation != 2:
		clips.add_frame(&"idle", poses[1])
	clips.add_animation(&"walk")
	clips.set_animation_speed(&"walk", 6)
	for pose in poses:
		clips.add_frame(&"walk", pose)
	return clips
