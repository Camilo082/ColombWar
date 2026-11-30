extends Node

const STAGE := preload("res://scenes/Level7.tscn")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	Campaign.save_path = "user://llano-rutas-%d.cfg" % Time.get_ticks_usec()
	Campaign._apply_slot(ConfigFile.new())
	Campaign.complete_level(6, 700, {"boss": true})
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	await ride(stage, "Canoa", Vector2(11247, 420), Vector2(145, 0))
	await ride(stage, "Gabarra", Vector2(12150, 420), Vector2(110, 0))
	await ride(stage, "Elevador", Vector2(16050, 420), Vector2(0, -47))
	for profile in [0, 1, 2]:
		stage.player.set_profile(profile, false)
		stage.player.position = Vector2(17205.0, 376.0)
		stage.player.velocity = Vector2.ZERO
		await get_tree().physics_frame
		stage.player.position = Vector2(17260, 376)
		for frame in 4:
			await get_tree().physics_frame
		stage.save_checkpoint()
		Campaign.load_progress()
		check(Campaign.has_saved_run() and Campaign.saved_run.checkpoint == "Control17260/SpawnPoint"
			and Campaign.saved_run.crew[0].profile == profile, "Checkpoint del perfil %d" % profile)
		Campaign.pending_resume = Campaign.saved_run.duplicate(true)
		stage.queue_free()
		await get_tree().process_frame
		stage = STAGE.instantiate()
		add_child(stage)
		await get_tree().physics_frame
		check(stage.player.profile_index == profile and stage.player.position.distance_to(Vector2(17260, 376)) < 3,
			"Reaparición del perfil %d" % profile)
	stage.queue_free()
	await get_tree().process_frame
	print("LLANO_RUTAS ", failures)
	get_tree().quit(failures)


func ride(stage: Node2D, name: String, at: Vector2, distance: Vector2) -> void:
	var lift = stage.get_node(name)
	var player = stage.player
	while lift.elapsed > 0.029:
		await get_tree().physics_frame
	var dock: Vector2 = lift.position
	player.position = at
	player.velocity = Vector2.ZERO
	for frame in 4:
		await get_tree().physics_frame
	Input.action_press(&"jump")
	for frame in 27:
		await get_tree().physics_frame
	Input.action_release(&"jump")
	var carried := false
	var axis := distance.normalized()
	for frame in 230:
		await get_tree().physics_frame
		if player.is_on_floor() and (lift.position - dock).dot(axis) >= distance.length() \
			and absf(player.position.y + 24.0 - (lift.position.y - 8.0)) < 3.5:
			carried = true
			break
	check(carried, "La plataforma no transportó al jugador: " + name)
