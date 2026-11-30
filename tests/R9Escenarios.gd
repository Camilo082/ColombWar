extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var fails := 0
	for n in range(1, 8):
		var path := "res://scenes/Main.tscn" if n == 1 else "res://scenes/Level%d.tscn" % n
		var packed := load(path) as PackedScene
		if packed == null:
			push_error("R9: no carga " + path)
			fails += 1
			continue
		var level := packed.instantiate()
		var entry := level.get_node_or_null("R9Entrada")
		var spawn := level.get_node_or_null("R9SpawnPoint") as Marker2D
		var camera := level.get_node_or_null("LevelCamera") as Camera2D
		var player := level.get_node_or_null("Player") as Node2D
		if entry == null or spawn == null or camera == null or player == null or level.get_node_or_null("LevelGoal") == null:
			fails += 1
		else:
			var art_count := 0
			var collision_count := 0
			for node in entry.get_children():
				if node is Sprite2D and str(node.name).begins_with("Panorama") and node.texture != null:
					art_count += 1
				if node is StaticBody2D and node.get_node_or_null("Collision") is CollisionPolygon2D:
					collision_count += 1
			if art_count != (1 if n == 7 else 2) or collision_count < 5 or camera.limit_left >= 0 or player.position.distance_to(spawn.position) > 0.01:
				fails += 1
			print("R9 nivel ", n, " panoramas=", art_count, " superficies=", collision_count)
		level.free()
	print("R9_ESCENARIOS_FAILS ", fails)
	quit(fails)
