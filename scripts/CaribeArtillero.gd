extends "res://scripts/RegionalShooter.gd"

const BASE := preload("res://scripts/BogothamActorArt.gd")


func _ready() -> void:
	var coastal_frames: SpriteFrames
	if get_parent().has_meta("caribe_artillero"):
		coastal_frames = get_parent().get_meta("caribe_artillero")
	if coastal_frames == null:
		var source := BASE.frames(6)
		coastal_frames = source.duplicate() as SpriteFrames
		for clip in coastal_frames.get_animation_names():
			for index in coastal_frames.get_frame_count(clip):
				var image := source.get_frame_texture(clip, index).get_image()
				if clip != &"die":
					image.fill_rect(Rect2i(19, 5, 20, 3), Color("#7d6f56"))
					image.fill_rect(Rect2i(24, 2, 11, 4), Color("#a69873"))
					image.fill_rect(Rect2i(19, 17, 7, 12), Color("#655848"))
					image.fill_rect(Rect2i(21, 18, 3, 9), Color("#a38b63"))
					image.fill_rect(Rect2i(26, 19, 4, 8), Color("#899184"))
				coastal_frames.set_frame(clip, index, ImageTexture.create_from_image(image))
		get_parent().set_meta("caribe_artillero", coastal_frames)
	animated.sprite_frames = coastal_frames
	animated.scale = Vector2.ONE * 1.44
	animated.position.y = _foot_offset() - 19.0 * animated.scale.y
	super()


func _play_pose(clip: StringName) -> void:
	super(&"recover" if exposed_left > 0.0 and locked_shot == Vector2.ZERO else clip)
