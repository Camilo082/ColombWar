extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.duel_loadout = 2
	campaign.duel_lives = 2
	var picks: Array[int] = [0, 1, 2, 4]
	campaign.duel_devices.assign([-1, -1, -1, -1])
	campaign.start_duel(picks, 90)
	await scene_changed
	await create_timer(1.4).timeout
	var a = current_scene.crew[0]
	var b = current_scene.crew[1]
	var spec := load("res://scripts/HybridLoadout.gd")
	var diverse: bool = a.hybrid.principal != b.hybrid.principal and spec.catalog_spec(0).capacity > 6 and spec.catalog_spec(0, true).capacity == 30
	var sturdy: bool = a.health == 4 and a.max_health == 4
	print("R131_DIVERSIDAD ", diverse, " R131_RESISTENCIA ", sturdy)
	if not diverse or not sturdy:
		quit(1)
		return
	a.health = 1
	a.apply_rival_hit(1, 2)
	await create_timer(0.8).timeout
	a.damage_cooldown = 0.0
	var protected: bool = a.duel_respawn_guard > 1.6 and not a.apply_rival_hit(1, 1, false)
	a._try_hybrid_fire()
	var cancels: bool = a.duel_respawn_guard == 0.0 and a.apply_rival_hit(1, 1, false)
	print("R131_PROTECCION ", protected, " R131_CANCELA ", cancels)
	if protected and cancels:
		root.get_node("Sound").request_quit()
	else:
		quit(1)