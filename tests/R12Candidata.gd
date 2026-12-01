extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var failures := 0
	if ProjectSettings.get_setting("application/config/version") != "0.2.0-rc3":
		failures += 1
	if not AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter:
		failures += 1
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://rc3-pack-%d.cfg" % OS.get_process_id()
	for level in range(1, 8):
		campaign._load_level(level, {"crew": [{"profile": 1}]})
		await scene_changed
		await create_timer(0.25).timeout
		var stage := current_scene
		var boss: Node = stage.get_node_or_null("GateGuard") if level == 1 else stage.finish_enemy
		var ok: bool = stage.level_number == level and stage.crew.size() == 1 and is_instance_valid(boss) and boss.hit_points > 0
		print("RC3 PCK nivel %d %s" % [level, "OK" if ok else "FAIL"])
		failures += int(not ok)
	for arena_id in range(3):
		var choices: Array[int] = [1, 2]
		var devices: Array[int] = [-1, -2]
		if arena_id > 0:
			choices.append(4)
			devices.append(-2)
		if arena_id > 1:
			choices.append(5)
			devices.append(-2)
		campaign.duel_stage = arena_id
		campaign.duel_devices = devices
		campaign.start_duel(choices, 90)
		await scene_changed
		await create_timer(0.30).timeout
		var fighters: Array = current_scene.crew
		var ok := fighters.size() == choices.size()
		for one in range(fighters.size()):
			ok = ok and fighters[one].profile_index == choices[one]
			for other in range(one + 1, fighters.size()):
				ok = ok and fighters[one].position.distance_to(fighters[other].position) >= 35.0
		print("RC3 PCK arena %d / %d jugadores / %s" % [arena_id + 1, choices.size(), "OK" if ok else "FAIL"])
		failures += int(not ok)
	print("RC3_PCK_FAILS ", failures)
	if failures != 0:
		quit(1)
	else:
		root.get_node("Sound").request_quit()
