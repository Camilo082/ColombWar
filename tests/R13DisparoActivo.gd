extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	var picks: Array[int] = [0, 1]
	campaign.duel_devices.assign([-1, -1])
	campaign.start_duel(picks, 60)
	await scene_changed
	var actor = current_scene.crew[0]
	actor.set_physics_process(false)
	var fails := 0
	for id in [0, 1, 2, 7, 8, 13, 15, 18]:
		var slot := 2 if id in [7, 13] else 1
		if slot == 1:
			actor.hybrid.set_principal(id)
		else:
			actor.hybrid.set_secondary(id)
		actor.hybrid.mode = slot
		actor.hybrid_shot_left = 0
		actor.hybrid.cooldown = 0
		var before: int = actor.hybrid.magazines[slot]
		var old_nodes: Array = current_scene.get_children()
		var hits: int = actor.shots_hit
		actor._try_hybrid_fire()
		var count := 0
		for projectile in current_scene.get_children():
			if projectile not in old_nodes and projectile.scene_file_path == "res://scenes/Projectile.tscn":
				count += 1
				projectile._record_hit()
				projectile.queue_free()
		var ok: bool = count == actor.hybrid.spec(slot).get("spread", [0.0]).size() and actor.hybrid.magazines[slot] == before - 1 and actor.shots_hit == hits + 1
		fails += int(not ok)
		print("R13_DISPARO id=", id, " proyectiles=", count, " ok=", ok)
	print("R13_DISPARO_FAILS ", fails)
	if fails > 0:
		quit(1)
	else:
		root.get_node("Sound").request_quit()