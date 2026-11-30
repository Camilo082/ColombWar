extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r9-dano-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var enemy_scene := load("res://scenes/Enemy.tscn") as PackedScene
	var hybrid_script := load("res://scripts/HybridLoadout.gd")
	for profile in [1, 0, 2, 4, 5]:
		campaign._load_level(1, {"crew": [{"profile": profile}]})
		await scene_changed
		var stage := current_scene
		var player = stage.get_node("Player")
		player.controls.remote = true
		for air in [false, true]:
			await check_weapon(enemy_scene, player, 7, 2, air)
		if profile == 1 and not OS.get_cmdline_user_args().has("pistola"):
			for weapon in range(19):
				var slot: int = hybrid_script.slot_for_catalog(weapon)
				if slot > 0 and weapon != 7:
					await check_weapon(enemy_scene, player, weapon, slot, false)
					await check_weapon(enemy_scene, player, weapon, slot, true)
	print("R9_DANO_CAMPANA_FAILS ", failures)
	quit(int(failures > 0))

func check_weapon(enemy_scene: PackedScene, player: Node2D, weapon: int, slot: int, air: bool) -> void:
	var victim = enemy_scene.instantiate()
	victim.position = Vector2(265, 405)
	victim.hit_points = 40
	current_scene.add_child(victim)
	victim.set_physics_process(false)
	var loadout = player.hybrid
	if slot == 1:
		loadout.set_principal(weapon)
	else:
		loadout.set_secondary(weapon)
	loadout.mode = slot
	var fired: int = player.shots_fired
	var hits: int = player.shots_hit
	var airborne_shots := 0
	for attempt in 4:
		player.position = current_scene.get_node("SpawnPoint").position
		player.velocity = Vector2.ZERO
		player.controls.receive(0, 0, 0, 0)
		for settle in 3:
			await physics_frame
		if air:
			player.controls.receive(0, 0, 1, 1)
			for jump in 10:
				await physics_frame
		player.facing = 1.0
		victim.position = player.position + Vector2(105, -11)
		await physics_frame
		var in_air: bool = not player.is_on_floor()
		var before_shot: int = player.shots_fired
		player.hybrid_shot_left = 0.0
		loadout.cooldown = 0.0
		loadout.reload_left = 0.0
		loadout.magazines[slot] = maxi(loadout.magazines[slot], 1)
		player.controls.receive(0, 0, 2 | (1 if air else 0), 2)
		await physics_frame
		await physics_frame
		airborne_shots += int(in_air and player.shots_fired > before_shot)
		player.controls.receive(0, 0, 0, 0)
		await create_timer(0.35).timeout
	var remaining: int = victim.hit_points
	var ok: bool = remaining < 40 and player.shots_fired - fired == 4 and player.shots_hit > hits
	ok = ok and (not air or airborne_shots == 4)
	print("%s perfil=%d arma=%d aire=%s disparos=%d impactos=%d hp=%d" % [
		"PASS" if ok else "FAIL", player.profile_index, weapon, air,
		player.shots_fired - fired, player.shots_hit - hits, remaining])
	failures += int(not ok)
	victim.queue_free()
	await process_frame
