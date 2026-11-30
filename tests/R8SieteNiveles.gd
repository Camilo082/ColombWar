extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "res://.prototype-verification/r8-siete-%d.cfg" % OS.get_process_id()
	campaign.load_progress()
	campaign._load_level(1, {"crew": [{"profile": 2}, {"profile": 0}]})
	var failures := 0
	for level in range(1, 8):
		await scene_changed
		await create_timer(0.45).timeout
		var stage = current_scene
		var crew: Array = stage.crew
		var ok: bool = stage.level_number == level and crew.size() == 2 and crew[0].profile_index == 2 and crew[1].profile_index == 0
		for member in crew:
			ok = ok and member.campaign_hybrid
		if level > 1:
			ok = ok and crew[0].hybrid.principal == 1 and crew[0].hybrid.magazines[1] == 3 and crew[0].health == 1
		print("Nivel ", level, " ", "PASS" if ok else "FAIL")
		failures += int(not ok)
		crew[0].health = 1
		crew[0].hybrid.set_principal(1)
		crew[0].hybrid.mode = 1
		crew[0].hybrid.magazines[1] = 3
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R8/recorrido-nivel-%d.png" % level)
		var stats: Dictionary = stage._run_stats()
		campaign.complete_level(level, stage.score, stats)
		if level < 7:
			campaign.advance(level)
	print("R8_SIETE_NIVELES_FAILS ", failures)
	quit(int(failures > 0))
