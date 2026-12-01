extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r121-ammo-%d.cfg" % OS.get_process_id()
	campaign._load_level(1, {"crew": [{"profile": 1}]})
	await scene_changed
	var stage = current_scene
	var player = stage.player
	var crate = stage.get_node("AmmoBox")
	player.hybrid.magazines.fill(0)
	player.hybrid.reserves.fill(0)
	player.global_position = crate.global_position
	player.velocity = Vector2.ZERO
	for tick in 5:
		await physics_frame
	var replenished: bool = player.hybrid.reserves[1] > 0 and player.hybrid.reserves[2] > 0
	print("MUNICION_HIBRIDA ", replenished, " reservas=", player.hybrid.reserves, " clasica=", player.special_ammo)
	var ledge: Node2D = stage.get_node("Platforms/TribunaTaquigrafos")
	player.global_position = ledge.global_position + Vector2(87, -73)
	player.velocity = Vector2.ZERO
	player.controls.remote = true
	for tick in 28:
		player.controls.receive(0, 0, 0, 0)
		await physics_frame
	var before: Vector2 = player.global_position
	var on_ledge: bool = player.is_on_floor() and absf(before.y - ledge.global_position.y) < 35
	player.controls.receive(0, 1, 1, 1)
	for tick in 12:
		await physics_frame
	var dropped: bool = on_ledge and player.global_position.y > before.y + 16.0
	print("BAJADA_TRIBUNA ", dropped, " suelo=", on_ledge, " desde=", before, " ahora=", player.global_position)
	quit(int(not (replenished and dropped)))