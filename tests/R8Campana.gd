extends SceneTree

var fails := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func tap(actor: Node, mask: int, aim := 0.0) -> void:
	actor.controls.receive(0, aim, mask, mask)
	await create_timer(0.07).timeout
	actor.controls.receive(0, 0, 0, 0)
	await create_timer(0.13).timeout

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.equipped_primary = &"pistol"
	campaign.inventory["arma/tricolor"] = 1
	campaign.equipped_secondary = &"tricolor"
	campaign.start_training()
	await scene_changed
	await create_timer(1.4).timeout
	check(current_scene.crew[0].hybrid.mode == 2 and current_scene.crew[0].hybrid.secondary == 14, "Entrenamiento carga la Tricolor de la ranura secundaria")
	campaign.duel_training = false
	change_scene_to_file("res://scenes/Main.tscn")
	await scene_changed
	await create_timer(1.4).timeout
	var actor = current_scene.player
	actor.controls.remote = true
	check(actor.hybrid.secondary == 14, "Campaña carga la Tricolor del equipamiento del mercado")
	check(actor.campaign_hybrid and actor.sprite.sprite_frames == preload("res://scripts/DuelMasterArt.gd").frames_for(actor.profile_index), "Campaña inicia con el kit híbrido y el atlas de versus")
	actor.hybrid.mode = 1
	var shots: Array[Vector2] = []
	var physics_profiles: Array[Vector2] = []
	node_added.connect(func(node: Node):
		if node.scene_file_path == "res://scenes/Projectile.tscn" and node.source_player == actor:
			shots.append(Vector2(node.direction, node.vertical_speed / node.SPEED))
			physics_profiles.append(Vector2(node.explosive_radius, node.slow_seconds)))
	for aim: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1,-1), Vector2(-1,-1), Vector2(1,1), Vector2(-1,1)]:
		actor.hybrid.magazines[1] = 6
		actor.controls.receive(aim.x, aim.y, 2, 2)
		await create_timer(0.05).timeout
		actor.controls.receive(0,0,0,0)
		check(not shots.is_empty() and shots.pop_front().is_equal_approx(aim.normalized()), "Dirección %s" % aim)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R8/ajuste-campana-%d-%d.png" % [aim.x, aim.y])
		await create_timer(0.65).timeout
	for index in [1,8,2,9,3,15,16,17,18]:
		actor.hybrid.set_principal(index)
		var rounds_before: int = actor.hybrid.magazines[1]
		shots.clear()
		actor.controls.receive(1,0,2,2)
		await create_timer(0.065).timeout
		actor.controls.receive(0,0,0,0)
		check(shots.size() == {1: 3, 17: 2}.get(index, 1), "Patrón del arma %d" % index)
		if index == 3:
			check(physics_profiles.back().x == 43.0, "El lanzacohetes crea explosión propia")
		var bridge = actor.get_node("R8VisualBridge")
		check(bridge._was_active, "Arma modular %d en el disparo" % index)
		var kit = actor.hybrid.get_script().new()
		kit.set_campaign(true)
		kit.restore(actor.hybrid.snapshot())
		check(kit.principal == index and kit.magazines[1] == rounds_before - 1, "Guarda arma y munición %d" % index)
		await create_timer(0.9).timeout
	actor.hybrid.mode = 2
	for index in [10,14,12,11,13]:
		actor.hybrid.set_secondary(index)
		var rounds_before: int = actor.hybrid.magazines[2]
		shots.clear()
		actor.controls.receive(1,0,2,2)
		await create_timer(0.065).timeout
		actor.controls.receive(0,0,0,0)
		check(shots.size() == (3 if index == 14 else 1), "Patrón de la secundaria %d" % index)
		if index == 12:
			check(physics_profiles.back().y == 2.0, "Crio transporta ralentización")
		var bridge = actor.get_node("R8VisualBridge")
		check(bridge._was_active, "Secundaria %d con capas modulares" % index)
		var kit = actor.hybrid.get_script().new()
		kit.set_campaign(true)
		kit.restore(actor.hybrid.snapshot())
		check(kit.secondary == index and kit.magazines[2] == rounds_before - 1, "Guarda secundaria %d y cargador" % index)
		await create_timer(0.7).timeout
	actor.hybrid.set_blade("sable")
	actor.hybrid.mode = 3
	actor.controls.receive(0,0,2,2)
	await create_timer(0.04).timeout
	actor.controls.receive(0,0,0,0)
	var blade_bridge = actor.get_node("R8VisualBridge")
	blade_bridge.sync_pose()
	check(blade_bridge._last_pose.size() > 3 and blade_bridge._last_pose[3] == "sable", "Sable usa sprite independiente durante el golpe")
	check(actor.duel_attack_left > 0.0 and actor.weapon_title() == "SABLE", "Sable equipa la ranura blanca")
	var saved_magazine: int = actor.hybrid.magazines[2]
	actor._respawn(1)
	check(actor.hybrid.blade == "sable" and actor.hybrid.secondary == 13 and actor.hybrid.magazines[2] == saved_magazine and actor.health == 1, "Reaparición de campaña conserva equipo, cargador y salud indicada")
	print("R8_CAMPANA_FAILS ",fails)
	quit(int(fails>0))
