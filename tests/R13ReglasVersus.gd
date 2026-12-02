extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	var failures := 0
	var picks: Array[int] = [0, 1, 2, 4]
	campaign.duel_loadout = 2
	campaign.duel_abilities_enabled = false
	campaign.duel_grenades_enabled = true
	campaign.duel_lives = 2
	campaign.duel_supply_interval = 10.0
	for stage in range(3):
		campaign.duel_stage = stage
		campaign.duel_devices.assign([-1, -1, -1, -1])
		campaign.start_duel(picks, 90)
		await scene_changed
		await create_timer(1.45).timeout
		var arena = current_scene
		var player = arena.crew[0]
		player.hybrid.reserves[1] = 0
		arena.supply_left = 0.0
		await physics_frame
		await physics_frame
		var drop = arena.supply
		if not is_instance_valid(drop):
			print("FAIL supply arena ", stage)
			failures += 1
			continue
		player.position = drop.position
		for tick in 5:
			await physics_frame
		failures += int(player.hybrid.reserves[1] == 0 or player.duel_abilities_enabled or player.grenades != 1)
		var rival = arena.crew[1]
		player.health = 1
		player.damage_cooldown = 0
		player.apply_rival_hit(rival.player_slot, 2, false)
		await create_timer(0.8).timeout
		failures += int(player.health != player.max_health or arena.stocks[0] != 1 or arena.state != arena.State.FIGHT)
		var original: int = player.hybrid.principal
		player.borrow_duel_weapon(15)
		player._tick_hybrid(10.0)
		failures += int(player.hybrid.principal != original)
	campaign.duel_loadout = 1
	campaign.duel_lives = 1
	campaign.start_duel(picks, 90)
	await scene_changed
	var melee = current_scene.crew[0].hybrid
	melee.cycle()
	failures += int(melee.armed() or melee.mode != 3)
	melee.cycle()
	failures += int(melee.mode != 0)
	print("R13_VERSUS_FAILS ", failures)
	quit(int(failures != 0))
