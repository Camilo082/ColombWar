extends Node

const STAGE := preload("res://scenes/Level2.tscn")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	Campaign.save_path = "user://plaza-estacion-verificacion.cfg"
	var stage := STAGE.instantiate()
	add_child(stage)
	var player = stage.player
	var camera = stage.get_node("LevelCamera")
	var station: Sprite2D = stage.find_child("FacatativaStation", true, false)
	var sign: Label = station.get_parent().get_node("StationSign")
	var pixels := station.texture.get_image()
	var bounds := pixels.get_used_rect()
	check(pixels.get_pixel(100, bounds.end.y - 1).a > 0.5, "Alfa residual debajo de los cimientos")
	check(absf(station.position.y + bounds.end.y * station.scale.y - 445.0) < 0.6, "Fachada sin apoyo")
	check(bounds.size.x * station.scale.x > 1400.0 and station.scale.is_equal_approx(Vector2.ONE * station.scale.x),
		"El frente debe ser continuo y mantener sus proporciones")
	check(sign.text == "FACATATIVÁ" and sign.position.x > station.position.x, "Falta la placa de la entrada")
	check(stage.get_node("ShooterA").scene_file_path.ends_with("Revisor.tscn")
		and stage.get_node("PatrolB").scene_file_path.ends_with("Guardagujas.tscn"), "Actores ferroviarios ausentes")

	player.position = Vector2(4620, 420)
	player.damage_cooldown = 30.0
	# Se mide la continuidad del terreno sin que un enemigo bloquee el paso.
	for target in get_tree().get_nodes_in_group(&"aim_targets"):
		if target is PhysicsBody2D:
			target.collision_layer = 0
	camera._snap_to_target()
	var stops := [4775, 5110, 5480]
	Input.action_press(&"move_right")
	for tick in 360:
		await get_tree().physics_frame
		if not stops.is_empty() and player.position.x >= stops.front():
			var stop: int = stops.pop_front()
			check(player.is_on_floor() and absf(player.position.y - 420.0) < 1.0, "Interrupción del piso en %d" % stop)
			await capture(stop)
			if stops.is_empty():
				break
	Input.action_release(&"move_right")
	check(stops.is_empty(), "El recorrido a pie no alcanzó el andén: %s" % player.position)
	check(player.respawn_point == stage.get_node("CheckpointAnden/SpawnPoint")
		and stage.get_node("CheckpointAnden").get_child_count() == 2, "Checkpoint de andén ausente o visible")
	await check_platform(player, 5540, 343, "MedallaEquipajes", stage)
	await check_platform(player, 5750, 384, "SuministroServicio", stage)
	var train: Sprite2D = stage.find_child("LocomotoraAnden", true, false)
	var worker = stage.get_node("PregoneroAnden")
	var revisor = stage.get_node("RevisorEquipajes")
	var lift = stage.get_node("StreetLift")
	var before := Vector2(train.position.x, lift.position.y)
	await get_tree().create_timer(1.0).timeout
	check(Vector2(train.position.x, lift.position.y).distance_to(before) > 1.0, "Tren y montacargas inmóviles")
	check(is_instance_valid(worker.foot_support) and not worker.is_in_group(&"aim_targets")
		and absf(worker.position.x - worker.patrol_origin_x) > 1.0, "El viajero no patrulla el andén")
	check(revisor.foot_support == stage.get_node("Street/PasarelaEquipajes")
		and absf(revisor.position.y - 319.0) < 0.6, "Revisor sin apoyo en la pasarela")
	var lives_before: int = stage.lives
	player.damage_cooldown = 0.0
	player.health = 1
	player.take_contact_damage()
	for frame in 110:
		await get_tree().physics_frame
	check(stage.lives == lives_before - 1 and player.health > 0
		and player.position.distance_to(stage.get_node("CheckpointAnden/SpawnPoint").position
			+ stage.get_node("CheckpointAnden").position) < 1.0, "No reapareció en el andén")
	var cache = stage.get_node("CajaRemaches")
	cache.take_projectile_hit(2)
	await get_tree().process_frame
	await get_tree().process_frame
	check(stage.has_node("CajaRemachesDrop") and "CajaRemaches" in stage.removed_objects, "Secreto sin recompensa")
	var saved: Dictionary = stage._checkpoint_data()
	check(saved.checkpoint == "CheckpointAnden/SpawnPoint" and "MedallaEquipajes" in saved.removed,
		"El punto guardado no registra el progreso de la ruta")
	stage.save_checkpoint()

	player.set_physics_process(false)
	player.position = Vector2(6200, 420)
	camera._snap_to_target()
	await get_tree().create_timer(0.14).timeout
	await capture(6200)
	stage.queue_free()
	await get_tree().process_frame
	Campaign.load_progress()
	Campaign.pending_resume = Campaign.saved_run.duplicate(true)
	var restored := STAGE.instantiate()
	add_child(restored)
	await get_tree().process_frame
	check(restored.player.respawn_point == restored.get_node("CheckpointAnden/SpawnPoint")
		and restored.player.global_position.distance_to(Vector2(5125, 420)) < 2.0
		and not restored.has_node("MedallaEquipajes") and restored.has_node("CajaRemachesDrop"),
		"La recarga perdió el checkpoint o las recompensas")
	print("ACCESO_9A ", failures)
	get_tree().quit(failures)


func check_platform(player: CharacterBody2D, x: int, surface_y: int, reward: String, stage: Node) -> void:
	player.position = Vector2(x, 420)
	player.velocity = Vector2.ZERO
	for frame in 6:
		await get_tree().physics_frame
	Input.action_press(&"jump")
	for frame in 65:
		await get_tree().physics_frame
	Input.action_release(&"jump")
	check(player.is_on_floor() and absf(player.position.y + 24.0 - surface_y) < 1.0,
		"El salto no aterrizó en la ruta %s: %s" % [reward, player.position])
	check(reward in stage.removed_objects, "Recompensa inaccesible: %s" % reward)
	stage.get_node("LevelCamera")._snap_to_target()
	await capture(x)


func capture(x: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(
		"res://.prototype-verification/renovacion-10/9a-%d.png" % x) == OK, "No se guardó la captura")
