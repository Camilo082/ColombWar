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
	Campaign.save_path = "user://transbordo-forja-verificacion.cfg"
	var stage := STAGE.instantiate()
	add_child(stage)
	var player = stage.player
	var camera = stage.get_node("LevelCamera")
	player.damage_cooldown = 20.0
	var wagon = stage.get_node("VagonTransbordo")
	player.position = wagon.position - Vector2(0, 34)
	player.velocity = Vector2.ZERO
	for frame in 20:
		await get_tree().physics_frame
	check(player.is_on_floor(), "El jugador no aterrizó sobre el vagón")
	var before: Vector2 = player.position
	for frame in 28:
		await get_tree().physics_frame
	check(player.is_on_floor() and absf(player.position.x - before.x) > 15.0
		and absf(player.position.x - wagon.position.x) < 45.0, "El vagón no llevó al jugador")
	camera._snap_to_target()
	await capture("vagon")

	var lift = stage.get_node("ElevadorForja")
	player.position = lift.position - Vector2(0, 33)
	player.velocity = Vector2.ZERO
	for frame in 12:
		await get_tree().physics_frame
	before = player.position
	for frame in 28:
		await get_tree().physics_frame
	check(absf(player.position.y - before.y) > 9.0 and absf(player.position.y - lift.position.y + 32.0) < 2.0,
		"El elevador no mantiene el apoyo")

	var valve = stage.get_node("ValvulaForjaA")
	player.set_physics_process(false)
	player.global_position = valve.global_position - Vector2(0, 24)
	player.damage_cooldown = 0.0
	valve.cycle = 0.0
	var health: int = player.health
	for frame in 26:
		await get_tree().physics_frame
	check(player.health == health and valve.cycle < valve.WARN, "El vapor dañó durante el aviso")
	camera._snap_to_target()
	await capture("aviso-vapor")
	for frame in 27:
		await get_tree().physics_frame
	check(player.health == health - 1 and valve.spent, "El chorro activo no causó exactamente un impacto")
	await capture("chorro")
	print("TRANSBORDO_FORJA ", failures)
	get_tree().quit(failures)


func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(
			"res://.prototype-verification/renovacion-10/9e-%s.png" % name) == OK, "Captura fallida")
