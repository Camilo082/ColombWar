extends SceneTree
const Art := preload("res://scripts/DuelMasterArt.gd")
var fails := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		fails += 1
func run() -> void:
	for id in [0, 1, 2, 4, 5]:
		var frames := Art.frames_for(id)
		for clip in [&"idle", &"walk", &"run", &"jump", &"fall", &"land", &"guard", &"light_1", &"light_2", &"light_3", &"heavy", &"air_attack", &"launcher", &"hurt", &"special", &"ultimate", &"victory", &"death", &"dodge", &"slide", &"respawn"]:
			check(frames.has_animation(clip), "%s %s" % [id, clip])
			if not frames.has_animation(clip):
				continue
			check(frames.get_frame_count(clip) >= 2, "multiple poses %s %s" % [id, clip])
			for i in range(frames.get_frame_count(clip)):
				var texture := frames.get_frame_texture(clip, i)
				check(texture != null and texture.get_size() == Art.CELL, "cell %s %s %s" % [id, clip, i])
		check(not frames.get_animation_loop(&"death"), "death ends")
		check(frames.get_frame_texture(&"light_1", 1) != frames.get_frame_texture(&"light_2", 1), "different second attack")
	print("ARTE_VERSUS_R6_FAILS ", fails)
	quit(fails)
