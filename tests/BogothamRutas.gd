extends Node

const STAGE := preload("res://scenes/Level4.tscn")
const BUS := preload("res://scripts/Articulado.gd")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	Campaign.save_path = "user://bogotham-rutas-%d.cfg" % Time.get_ticks_usec()
	await verify_resume()
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	await verify_platform(stage, "AscensorPuente", 8170.0, 50.0)
	await verify_platform(stage, "CabinaCerros", 14945.0, 330.0)
	await verify_miniboss(stage)
	print("BOGOTHAM_RUTAS ", failures)
	get_tree().quit(failures)


func verify_resume() -> void:
	for checkpoint in ["Checkpoint", "MaintenanceCheckpoint", "ArenaCheckpoint"]:
		Campaign.pending_resume = {"level": 4, "checkpoint": checkpoint + "/SpawnPoint",
			"removed": ["Pursuer"], "health": 2, "score": 160, "boss_hp": 22}
		var stage := STAGE.instantiate()
		add_child(stage)
		await get_tree().physics_frame
		check(str(stage.player.respawn_point.get_parent().name) == checkpoint
			and stage.player.health == 2 and not stage.has_node("Pursuer")
			and stage.finish_enemy.hit_points == 22, "Continuar partida anterior en " + checkpoint)
		stage.queue_free()
		await get_tree().process_frame


func verify_platform(stage: Node2D, path: String, start_x: float, distance: float) -> void:
	var player = stage.player
	var platform = stage.get_node(path)
	while platform.elapsed > 0.027:
		await get_tree().physics_frame
	player.global_position = Vector2(start_x, 419)
	player.velocity = Vector2.ZERO
	for tick in 4:
		await get_tree().physics_frame
	Input.action_press(&"jump")
	for tick in 33:
		await get_tree().physics_frame
	Input.action_release(&"jump")
	var carried := false
	var origin: Vector2 = player.position
	for tick in 280:
		await get_tree().physics_frame
		if path == "CabinaCerros":
			carried = carried or (player.is_on_floor() and player.position.x - start_x > distance)
			if platform.position.x > 15364:
				break
		else:
			carried = carried or (player.is_on_floor() and origin.y - player.position.y > distance)
			if carried:
				break
	if carried and path == "CabinaCerros":
		await capture("11-cabina-desembarco")
	check(carried, "No transportó al jugador " + path)
	if path == "CabinaCerros":
		var medals: int = stage.medals_collected
		Input.action_press(&"jump")
		for tick in 64:
			if player.position.x < 15464:
				Input.action_press(&"move_right")
			else:
				Input.action_release(&"move_right")
			await get_tree().physics_frame
			if tick == 24:
				Input.action_release(&"jump")
		Input.action_release(&"move_right")
		check(stage.medals_collected == medals + 1, "Falta la medalla de desembarco")


func verify_miniboss(stage: Node2D) -> void:
	var bus := stage.get_node("Articulado") as BUS
	var player = stage.player
	player.global_position = bus.global_position + Vector2(-210, 22)
	player.velocity = Vector2.ZERO
	var armored := false
	var exposed := false
	var near_warning := false
	for tick in 360:
		await get_tree().physics_frame
		if bus.attack == BUS.Attack.WARNING and not armored:
			var hp := bus.hit_points
			bus.take_projectile_hit(2)
			armored = bus.hit_points == hp and bus.blocks_projectile(player.global_position)
			near_warning = bus.warning.visible or bus.strikes[0] == BUS.Strike.RUPTURE
		if bus.attack == BUS.Attack.RECOVERY and bus.body_art.open_core:
			await capture("11-articulado-nucleo")
			var hp := bus.hit_points
			bus.take_projectile_hit(2)
			exposed = bus.hit_points == hp - 4 and not bus.blocks_projectile(player.global_position)
			break
	check(armored and exposed and near_warning, "Blindaje, aviso y bonificación del núcleo")


func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			"res://.prototype-verification/renovacion-10/" + name + ".png")
