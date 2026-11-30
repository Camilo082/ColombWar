extends SceneTree

const DIRECTIONS := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1,-1), Vector2(-1,-1), Vector2(1,1), Vector2(-1,1)]
var failures := 0
var headings: Array[Vector2] = []
var player: Node

func _initialize() -> void:
	run.call_deferred()

func check(result: bool, label: String) -> void:
	print(("PASS " if result else "FAIL ") + label)
	failures += int(not result)

func spawn_check(node: Node) -> void:
	if node.scene_file_path == "res://scenes/Projectile.tscn" and node.source_player == player:
		headings.append(Vector2(node.direction, node.vertical_speed / node.SPEED))

func air_input(mask: int, aim: Vector2, rising := true) -> void:
	player.position = Vector2(630, 255) if player.duel else Vector2(600, 260)
	player.velocity = Vector2(80, -115 if rising else 90)
	await physics_frame
	await physics_frame
	player.controls.receive(aim.x, aim.y, mask, mask)
	await create_timer(0.055).timeout
	player.controls.receive(0,0,0,0)

func run() -> void:
	node_added.connect(spawn_check)
	var campaign := root.get_node("Campaign")
	for id: int in [0,1,2,4,5]:
		var roster: Array[int] = [id, 5 if id != 5 else 4]
		campaign.duel_devices.assign([-1,-1])
		campaign.start_duel(roster, 120)
		await scene_changed
		await create_timer(1.45).timeout
		player = current_scene.crew[0]
		player.controls.remote = true
		player.hybrid.mode = 2
		for i in DIRECTIONS.size():
			headings.clear()
			var aim: Vector2 = DIRECTIONS[i]
			await air_input(2, aim, i % 2 == 0)
			check(not headings.is_empty() and headings[0].is_equal_approx(aim.normalized()) and not player.is_on_floor(), "%d pistola aérea %s" % [id,aim])
			check(player.velocity.y < 0 if i % 2 == 0 else player.velocity.y > 0, "%d conserva trayectoria %s" % [id,aim])
			var bridge = player.get_node("R8VisualBridge")
			bridge.sync_pose()
			check(bridge._was_active, "%d capas de pistola aérea %s" % [id, aim])
			if (id == 2 and aim == Vector2.DOWN) or (id == 5 and aim == Vector2(-1,1)):
				var expected := "corta_apunta_abajo" if id == 2 else "corta_apunta_diagonal_baja"
				check(bridge._last_pose.size() >= 2 and bridge._last_pose[1] == expected, "%d postura original %s" % [id, expected])
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://Evidencia_R8/%s-%d.png" % [expected, id])
			if id == 1 and aim == Vector2(1,-1):
				check(bridge._last_pose.size() >= 2 and bridge._last_pose[1] == "corta_apunta_diagonal_ascenso", "Petro usa la pose original de diagonal alta en ascenso")
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://Evidencia_R8/cierre-petro-diagonal.png")
			if id == 4 and aim == Vector2.UP:
				check(bridge._last_pose[1] == "corta_apunta_arriba", "Duque eleva el brazo en el disparo vertical aéreo")
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://Evidencia_R8/duque-apuntado-vertical.png")
			await create_timer(0.43).timeout
		await air_input(8, Vector2.DOWN)
		check(player.hybrid.reload_left > 0 and not player.is_on_floor(), "%d recarga aérea" % id)
		if id == 2:
			player.position = Vector2(630, 380)
			player.velocity = Vector2(0, 125)
			for step in 26:
				if player.is_on_floor():
					break
				await physics_frame
			await physics_frame
			check(player.is_on_floor() and player.hybrid.reload_left > 0.0 and player.sprite.animation == &"p_reload" and float(player.sprite.frame) + player.sprite.frame_progress > 0.0, "Recarga que empezó en vuelo conserva su fase al aterrizar")
			await air_input(8, Vector2.ZERO)
		else:
			await air_input(8, Vector2.ZERO)
		check(player.hybrid.mode == 3 and player.hybrid.reload_left == 0, "%d cambia y cancela recarga en el aire" % id)
		await air_input(16, Vector2.RIGHT)
		check(player.duel_attack_kind == 3 and not player.is_on_floor(), "%d corte aéreo" % id)
		var bridge = player.get_node("R8VisualBridge")
		bridge.sync_pose()
		check(bridge._was_active, "%d capas de cuchillo durante el corte aéreo" % id)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R8/corte-aereo-%d.png" % id)
	campaign.start_training()
	await scene_changed
	await create_timer(1.45).timeout
	current_scene.cpu_slots.clear()
	player = current_scene.crew[0]
	player.controls.remote = true
	player.hybrid.mode = 2
	player.position = Vector2(630,420)
	player.velocity = Vector2.ZERO
	await create_timer(0.28).timeout
	player.controls.receive(1,-1,2,2)
	await create_timer(0.07).timeout
	player.controls.receive(0,0,0,0)
	var ground_bridge = player.get_node("R8VisualBridge")
	check(ground_bridge._last_pose.size() >= 2 and ground_bridge._last_pose[1] == "corta_apunta_diagonal_suelo", "Duque usa la pose original de diagonal alta en suelo")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://Evidencia_R8/cierre-duque-diagonal.png")
	await create_timer(0.6).timeout
	for index in [0,1,2,8,9,3]:
		player.hybrid.set_principal(index)
		player.hybrid.mode = 1
		headings.clear()
		await air_input(2, Vector2(1, -1))
		check(not headings.is_empty() and Vector2(1,-1).normalized().is_equal_approx(headings[floori(headings.size() * 0.5)]), "Entrenamiento: arma %d dispara en diagonal aérea" % index)
		check(player.velocity.x > 0 and player.velocity.y < 0, "Entrenamiento: arma %d conserva desplazamiento aéreo" % index)
		await create_timer(0.7).timeout
	campaign.duel_training = false
	campaign._load_level(1, {"crew": [{"profile": 2}, {"profile": 0}]})
	await scene_changed
	await create_timer(0.7).timeout
	check(current_scene.crew.size() == 2, "Campaña cooperativa local")
	for member in current_scene.crew:
		player = member
		player.controls.remote = true
		player.hybrid.mode = 2
		headings.clear()
		await air_input(2, Vector2(1,-1), false)
		check(not headings.is_empty() and player.velocity.y > 0, "Campaña: %d dispara en caída" % member.profile_index)
		await air_input(1, Vector2.RIGHT, false)
		check(player.velocity.y < 0 and not player.air_jump_ready, "Campaña: %d puede ejecutar el segundo salto con el arma" % member.profile_index)
		if DisplayServer.get_name() != "headless" and member.profile_index == 2:
			await create_timer(0.43).timeout
			headings.clear()
			await air_input(2, Vector2(-1,-1))
			check(not headings.is_empty(), "Campaña: captura de un disparo aéreo real")
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R8/uribe-aire-coop.png")
	print("R8_AIRE_FAILS ", failures)
	quit(int(failures > 0))
