extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r9-camara-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	for level in range(1, 8):
		for coop in [false, true]:
			var roster: Array = [{"profile": 1}]
			if coop:
				roster.append({"profile": 4})
			campaign._load_level(level, {"crew": roster})
			await scene_changed
			await physics_frame
			var stage := current_scene
			var camera := stage.get_node("LevelCamera") as Camera2D
			var player = stage.get_node("Player")
			var origin: Vector2 = player.position
			var base_zoom := camera.zoom
			var jump_reached := false
			var landed := false
			var step_peak := 0.0
			var vertical_peak := 0.0
			var previous := camera.global_position
			for tick in 115:
				var buttons := 1 if tick >= 5 and tick < 28 else 0
				player.controls.remote = true
				player.controls.receive(1.0 if tick < 65 else 0.0, 0, buttons, 0)
				if coop:
					var partner = stage.crew[1]
					partner.controls.remote = true
					partner.controls.receive(1 if tick < 30 else 0, 0, 0, 0)
				await physics_frame
				step_peak = maxf(step_peak, absf(camera.global_position.x - previous.x))
				vertical_peak = maxf(vertical_peak, absf(camera.global_position.y - previous.y))
				previous = camera.global_position
				jump_reached = jump_reached or player.position.y < origin.y - 25.0
				landed = landed or (jump_reached and player.is_on_floor())
			var zoom_ok := camera.zoom.is_equal_approx(base_zoom) if not coop else camera.zoom.x <= base_zoom.x and camera.zoom.x >= base_zoom.x * 0.55 - 0.01
			var view := camera.get_viewport_rect().size / camera.zoom
			var visible := Rect2(camera.get_screen_center_position() - view * 0.5, view).grow(1)
			var crew_visible: bool = stage.crew.all(func(actor: Node2D) -> bool: return visible.has_point(actor.global_position))
			var travelled: bool = player.position.x - origin.x > 80.0
			var ok: bool = jump_reached and landed and travelled and zoom_ok and crew_visible and step_peak <= 16.0 and vertical_peak < 10.0
			print("R9_CAMARA nivel=%d coop=%s ok=%s salto=%s suelo=%s avance=%.0f visibles=%s paso_x=%.1f paso_y=%.1f zoom=%.2f" % [
				level, coop, ok, jump_reached, landed, player.position.x-origin.x, crew_visible, step_peak, vertical_peak, camera.zoom.x])
			failures += int(not ok)
			var checkpoint = stage.get_node("R9Checkpoint1/SpawnPoint")
			player.global_position = checkpoint.global_position
			player.velocity = Vector2.ZERO
			player.controls.receive(0, 0, 0, 0)
			for frame in 4:
				await physics_frame
			var saved: Dictionary = campaign.saved_run.duplicate(true)
			var saved_ok: bool = saved.get("checkpoint") == "R9Checkpoint1/SpawnPoint" and saved.get("checkpoint_layout") == "r9_recursos_separados"
			campaign.load_progress()
			var read_ok: bool = campaign.saved_run.get("checkpoint") == saved.get("checkpoint")
			campaign._load_level(level, {"crew": roster}, saved)
			await scene_changed
			await physics_frame
			player = current_scene.get_node("Player")
			var marker := current_scene.get_node("R9Checkpoint1/SpawnPoint") as Marker2D
			var restored: bool = current_scene.mission_time >= saved.get("mission_time", INF) and player.global_position.distance_to(marker.global_position) < 20.0
			failures += int(not (saved_ok and read_ok and restored))
			print("R9_PUNTO nivel=%d coop=%s guardado=%s leido=%s restaurado=%s" % [level, coop, saved_ok, read_ok, restored])
	await check_legacy_resume(campaign)
	print("R9_CAMARA_FAILS ", failures)
	quit(int(failures > 0))


func check_legacy_resume(campaign: Node) -> void:
	var roster := [{"profile": 1, "health": 2}]
	var old_save := {"checkpoint": "Checkpoint/SpawnPoint", "score": 740, "lives": 2, "crew": roster, "removed": ["Boss"], "boss_hp": 2}
	campaign._load_level(1, {"crew": roster}, old_save)
	await scene_changed
	await physics_frame
	var stage = current_scene
	var restored: bool = stage.player.respawn_point == stage.get_node("R9Checkpoint1/SpawnPoint") and stage.player.health == 2 and stage.score == 740 and stage.lives == 2
	var encounter_intact: bool = is_instance_valid(stage.finish_enemy) and not stage.finish_enemy.is_queued_for_deletion() and stage.finish_enemy.hit_points == stage.finish_enemy.max_health
	failures += int(not (restored and encounter_intact))
	print("R9_GUARDADO_ANTERIOR equipo=%s encuentro=%s" % [restored, encounter_intact])
