extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var lan := root.get_node("LanSession")
	lan.playing = true
	lan.toggle_network_menu()
	await process_frame
	assert(lan.network_menu_open and is_instance_valid(lan.network_menu))
	assert(not paused)
	lan.close_network_menu()
	assert(not lan.network_menu_open)
	lan.playing = false
	await process_frame
	for path in ["Enemy", "SlowEnemy", "FastEnemy", "ArmoredEnemy"]:
		var scene := load("res://scenes/%s.tscn" % path) as PackedScene
		var actor = scene.instantiate()
		root.add_child(actor)
		await process_frame
		var art := actor.get_node_or_null("RegionalEnemyVisual")
		assert(art != null and art.visible and not actor.sprite.visible)
		actor.queue_free()
		await process_frame
	print("R23_UI_ART OK")
	quit()
