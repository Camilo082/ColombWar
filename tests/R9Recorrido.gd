extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r9-ruta-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	campaign.load_progress()
	var graphical := DisplayServer.get_name() != "headless" and DirAccess.dir_exists_absolute("res://Evidencia_R9")
	var cooperative := "coop" in OS.get_cmdline_user_args()
	var geometry := "geo" in OS.get_cmdline_user_args()
	var checkpoints := "checkpoints" in OS.get_cmdline_user_args()
	for level in range(1, 8):
		var roster: Array = [{"profile": 4}]
		if cooperative:
			roster.append({"profile": 5})
		campaign._load_level(level, {"crew": roster})
		await scene_changed
		await create_timer(0.20).timeout
		var stage = current_scene
		if geometry:
			for child in stage.get_children():
				if str(child.name).begins_with("R9Enemigo"):
					child.queue_free()
			await process_frame
		var p = stage.crew[0]
		var original: float = p.position.x
		var checkpoint := original + 20
		var shot_count: int = p.shots_fired
		for actor in stage.crew:
			actor.controls.remote = true
			actor.hybrid.mode = 1
		if graphical:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R9/nivel-%d-inicio.png" % level)
		var furthest := original
		var stall := 0
		var double_used := false
		var jumps := 0
		var jump_hold := 0
		var jump_retry := 0
		var captured := false
		var ticks := 0
		for tick in 3400:
			ticks = tick
			if not is_instance_valid(stage) or current_scene != stage or p.health == 0:
				break
			if p.position.x >= 120 and p.is_on_floor() and (not cooperative or stage.crew[1].position.x >= 55):
				break
			if p.position.x > checkpoint:
				checkpoint = p.position.x + 28
				stall = 0
			else:
				stall += 1
			var buttons := 0
			var pressed := 0
			var aim := 0.0
			if not geometry and tick % 32 == 3:
				buttons |= 2
				pressed |= 2
			if not geometry and tick % 57 == 11 and p.hybrid.magazines[1] < 3:
				buttons |= 8
				pressed |= 8
				aim = 1.0
			jump_retry = maxi(0, jump_retry - 1)
			if jump_retry == 0 and (stall > 24 or p.is_on_wall()) and (p.is_on_floor() or p.air_jump_ready):
				jump_hold = 24
				jump_retry = 26
				pressed |= 1
				jumps += 1
			if jump_hold > 0:
				jump_hold -= 1
				buttons |= 1
			if not p.air_jump_ready and not p.is_on_floor():
				double_used = true
			p.controls.receive(1.0, aim, buttons, pressed)
			if cooperative:
				var partner = stage.crew[1]
				if partner.health > 0:
					var gap: float = p.position.x - partner.position.x
					var move := 1.0 if gap > -5.0 else 0.0
					partner.controls.receive(move, aim, buttons, pressed)
			furthest = maxf(furthest, p.position.x)
			if graphical and not captured and p.position.x > original * 0.49:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://Evidencia_R9/nivel-%d-ruta.png" % level)
				captured = true
			await physics_frame
		var passed: bool = is_instance_valid(p) and p.position.x >= 120 and p.is_on_floor()
		if cooperative:
			passed = passed and stage.crew.size() == 2 and stage.crew[1].health > 0 and stage.crew[1].position.x >= 55
		var camera := stage.get_node("LevelCamera") as Camera2D
		passed = passed and camera.get_screen_center_position().distance_to(p.global_position) < 560
		var end_position: Vector2 = p.position if is_instance_valid(p) else Vector2.ZERO
		var seconds: float = stage.mission_time if is_instance_valid(stage) else ticks / 60.0
		print("R9_RUTA nivel=%d modo=%s ok=%s segundos=%.2f alcance=%.0f posicion=%s saltos=%d doble=%s disparos=%d hp=%d" % [level, "coop" if cooperative else "solo", passed, seconds, furthest, end_position, jumps, double_used, p.shots_fired - shot_count if is_instance_valid(p) else 0, p.health if is_instance_valid(p) else 0])
		if graphical:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R9/nivel-%d-salida.png" % level)
		failures += int(not passed)
		if checkpoints:
			for checkpoint_path in ["SpawnPoint", "R9Checkpoint1/SpawnPoint"]:
				var resume := {"checkpoint": checkpoint_path, "mission_time": 31.5, "health": 2}
				campaign._load_level(level, {"crew": roster}, resume)
				await scene_changed
				stage = current_scene
				var marker := stage.get_node_or_null(checkpoint_path) as Marker2D
				var restored: bool = marker != null and stage.player.health == 2 and stage.mission_time >= 31.5
				for actor in stage.crew:
					restored = restored and actor.respawn_point == marker and actor.global_position.distance_to(marker.global_position) < 100
				print("R9_PUNTO nivel=%d ruta=%s restaurado=%s" % [level, checkpoint_path, restored])
				failures += int(not restored)
	print("R9_RUTA_FAILS ",failures)
	quit(int(failures > 0))
