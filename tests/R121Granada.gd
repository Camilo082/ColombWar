extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r121-granada-%d.cfg" % OS.get_process_id()
	campaign._load_level(1, {"crew":[{"profile":1}]})
	await scene_changed
	await create_timer(1.9).timeout
	var player = current_scene.player
	player.controls.remote = true
	player.grant_grenades(1)
	player.controls.receive(0, 0, 32, 32)
	for tick in 6:
		await physics_frame
	var thrown: bool = player.grenades == 0 and current_scene.get_children().any(func(node: Node) -> bool: return node.scene_file_path == "res://scenes/Grenade.tscn")
	print("GRANADA_CAMPAÑA ", thrown, " stock=", player.grenades)
	player.controls.receive(0, 1, 64, 64)
	for tick in 35:
		await physics_frame
	var guard: bool = player.guarding
	print("GUARDIA_CAMPAÑA ", guard)
	quit(int(not (thrown and guard)))