extends Node

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	failures += int(not condition)


func _run() -> void:
	Campaign.pending_resume = {"crew": [{"profile": 0}]}
	var stage := preload("res://scenes/Main.tscn").instantiate()
	add_child(stage)
	await get_tree().process_frame
	var art := stage.get_node("CongressPresentation")
	var walls := art.get_node("InstitutionalArchitecture")
	var walkable := 0
	var aligned := true
	for node in stage.get_node("Platforms").get_children() + stage.get_node("Depot").get_children():
		var collider := node.get_node("CollisionShape2D") as CollisionShape2D
		var shape := collider.shape as RectangleShape2D
		if shape.size.y != 16.0:
			continue
		var ledge := node.get_node_or_null("WalkableLedge") as Sprite2D
		walkable += 1
		var offset := collider.position - shape.size * 0.5
		if ledge == null or not ledge.position.is_equal_approx(offset):
			print("Plataforma ", node.name, " esperada ", offset, " encontrada ", ledge.position if ledge else "sin arte")
			aligned = false
		if ledge:
			aligned = aligned and is_equal_approx(ledge.texture.get_width() * ledge.scale.x, shape.size.x)
	_check(walkable == 33 and aligned, "Las plataformas visibles coinciden con su colisión (%d)" % walkable)
	var chamber := walls.get_node("Hemiciclo") as Sprite2D
	_check(is_equal_approx(chamber.position.x, 6520.0) and chamber.scale.is_equal_approx(Vector2.ONE * chamber.scale.x)
		and is_equal_approx(chamber.position.y + chamber.texture.get_height() * chamber.scale.y, 444.0), "Continuidad de escala y suelo en el hemiciclo")
	var portal := walls.get_node("PortadaDelCondor") as Sprite2D
	_check(is_equal_approx(portal.scale.x, portal.scale.y) and is_equal_approx(portal.position.y + portal.texture.get_height() * portal.scale.y, 444.0), "Portada proporcionada y apoyada en el piso")

	if DisplayServer.get_name() != "headless":
		stage.player.set_physics_process(false)
		var camera = stage.get_node("LevelCamera")
		for sample in [["vestibulo",160], ["galerias",1075], ["empalme-d2",1320], ["vitrales-d2",1960], ["tribuna-d2",2220], ["empalme-d3",2610], ["biblioteca-d3",3160], ["reserva-d3",4490], ["empalme-d4",5216], ["escalera-d4",5620], ["embajada-d4",6180], ["empalme-d5",6520], ["hemiciclo-d5",7040], ["presidencia-d5",7550]]:
			stage.player.position = Vector2(sample[1], 420)
			camera._snap_to_target()
			await get_tree().create_timer(0.14).timeout
			await RenderingServer.frame_post_draw
			_check(get_viewport().get_texture().get_image().save_png("res://.prototype-verification/congreso-limpio-%s.png" % sample[0]) == OK,
				"Captura %s" % sample[0])
	await get_tree().create_timer(0.2).timeout
	var florist = stage.get_node("FloristaDeLaGaleria")
	_check(florist.foot_support == stage.get_node("Platforms/TribunaPrensa"), "Florista sobre la tribuna")
	var cache = stage.get_node("LegajoReservado")
	cache.take_projectile_hit(cache.hit_points)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(stage.removed_objects.has("LegajoReservado") and stage.has_node("LegajoReservadoDrop"), "El legajo registra la apertura y entrega su recompensa")
	var archivist = stage.get_node("ArchiveraMayor")
	_check(archivist.foot_support == stage.get_node("Platforms/MesaDeConsultas") and archivist.animation.is_playing(), "Archivista animada y apoyada en el escritorio")
	var cover = stage.get_node("PasoDeDuplicados/Frente")
	stage.player.global_position = Vector2(4520, 420)
	await get_tree().create_timer(0.45).timeout
	_check(cover.modulate.a >= 0.35 and cover.modulate.a <= 0.55 and cover.position.x < -30.0, "El pasadizo se revela y sus libreros siguen visibles")
	var sealed = stage.get_node("ExpedienteDuplicado")
	sealed.take_projectile_hit(2)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(stage.removed_objects.has("ExpedienteDuplicado"), "Rotura del expediente registrada")
	stage.player.global_position = Vector2(4900, 420)
	await get_tree().create_timer(0.45).timeout
	_check(cover.modulate.a > 0.95, "La estantería se cierra al salir")
	for actor_name in ["ShooterEnemy", "CensorDeMapas"]:
		var hostile = stage.get_node(actor_name)
		hostile.take_projectile_hit(1)
		_check(hostile.animated.animation == &"hit", "Reacción de " + actor_name)
		hostile.take_projectile_hit(100)
		await get_tree().create_timer(0.85).timeout
		_check(stage.removed_objects.has(actor_name), "Derrota registrada de " + actor_name)
	_check(stage.get_node("LevelCamera").limit_right == 7824 and stage.level_goal.global_position.x == 7754, "Salida y cámara tras la ampliación")
	var walker = stage.player
	walker.global_position = Vector2(2880, 350)
	walker.velocity = Vector2.ZERO
	walker.set_physics_process(true)
	for tick in 12:
		await get_tree().physics_frame
	for landing_x in [2998, 3110]:
		Input.action_press("move_right")
		Input.action_press("jump")
		for tick in 62:
			await get_tree().physics_frame
			if walker.position.x >= landing_x:
				Input.action_release("move_right")
		Input.action_release("move_right")
		Input.action_release("jump")
		var shelf = stage.get_node("Platforms/IndicePublico" if landing_x == 2998 else "Platforms/ActasReservadas")
		var landed := false
		for collision_index in walker.get_slide_collision_count():
			landed = landed or walker.get_slide_collision(collision_index).get_collider() == shelf
		_check(landed, "Salto jugable hasta " + str(shelf.name))
		await get_tree().physics_frame

	var tender = stage.get_node("FaroleraDeProtocolo")
	_check(tender.foot_support == stage.get_node("FloorRight") and tender.animation.is_playing(), "Farolero animado y apoyado")
	walker.set_physics_process(false)
	walker.global_position = Vector2(6222, 420)
	await get_tree().create_timer(0.45).timeout
	_check(stage.get_node("AlcobaDeProtocolo/Frente").modulate.a < 0.15, "Se descubre la alcoba")
	_check(stage.removed_objects.has("MedallaDeProtocolo"), "Medalla secreta recogida")
	walker.global_position = Vector2(5275, 420)
	await get_tree().create_timer(0.25).timeout
	_check(walker.respawn_point == stage.get_node("CheckpointSalones/SpawnPoint"), "Punto de control de los salones")
	walker.global_position = Vector2(5390, 420)
	walker.velocity = Vector2.ZERO
	walker.set_physics_process(true)
	Input.action_press("move_right")
	for tick in 58:
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check(walker.position.x > 5580 and walker.position.y < 355 and walker.is_on_floor(), "Escalera transitable con movimiento normal")

	Input.action_press("move_right")
	for tick in 58:
		if walker.position.x >= 5760:
			break
		await get_tree().physics_frame
	_check(walker.is_on_floor() and walker.position.x >= 5760, "Despegue desde el Descanso de Honor")
	Input.action_press("jump")
	for tick in 62:
		await get_tree().physics_frame
		if walker.position.x >= 5895:
			Input.action_release("move_right")
	Input.action_release("jump")
	Input.action_release("move_right")
	var embassy := stage.get_node("Platforms/BalconDeEmbajadores") as Node2D
	var reached: bool = walker.is_on_floor() and absf(walker.position.y + 24.0 - embassy.position.y) < 1.0
	_check(reached and walker.position.x > embassy.position.x, "Salto desde la escalera al balcón de embajadores")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(get_viewport().get_texture().get_image().save_png("res://.prototype-verification/congreso-balcon-d4.png") == OK, "Captura desde el balcón")

	walker.set_physics_process(false)
	walker.global_position = Vector2(6530, 420)
	await get_tree().create_timer(0.2).timeout
	_check(walker.respawn_point == stage.get_node("CheckpointRecinto/SpawnPoint"), "Checkpoint del recinto")
	walker.velocity = Vector2.ZERO
	walker.set_physics_process(true)
	for tick in 30:
		await get_tree().physics_frame
		if walker.is_on_floor() and walker.duel_stun_left <= 0.0:
			break
	Input.action_press("move_right")
	Input.action_press("jump")
	for tick in 62:
		await get_tree().physics_frame
		if walker.position.x >= 6645:
			Input.action_release("move_right")
	Input.action_release("move_right")
	Input.action_release("jump")
	_check(walker.is_on_floor() and absf(walker.position.y + 24.0 - 374.0) < 1.0, "Salto a la primera tribuna del recinto")
	walker.set_physics_process(false)
	walker.global_position = Vector2(6951, 228)
	await get_tree().create_timer(0.3).timeout
	_check(stage.removed_objects.has("MedallaDelRecinto"), "Recompensa de la tribuna")
	walker.global_position = Vector2(7770, 420)
	await get_tree().create_timer(0.2).timeout
	_check(stage.finish_enemy == null and not stage.level_goal.monitoring and not stage.completed, "La guardia impide la salida")
	for guard_name in stage.exit_guards:
		var guard = stage.get_node(guard_name)
		guard.take_projectile_hit(100)
		await get_tree().create_timer(0.75).timeout
		_check(stage.removed_objects.has(guard_name), "Baja de " + guard_name)
	await get_tree().create_timer(0.2).timeout
	_check(stage.completed and stage.level_goal.overlay.visible and Campaign.unlocked_level >= 2, "Victoria y desbloqueo de la Estación")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/congreso-victoria-d5.png")

	stage.queue_free()
	await get_tree().process_frame
	print("CONGRESO ", failures)
	get_tree().quit(int(failures > 0))
