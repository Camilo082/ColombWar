extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var failures: int = 0
	for level in range(1, 8):
		var path := "res://scenes/Main.tscn" if level == 1 else "res://scenes/Level%d.tscn" % level
		var packed := load(path) as PackedScene
		if packed == null:
			failures += 1
			continue
		var stage := packed.instantiate()
		var valid: bool = stage.has_node("Player") and stage.has_node("StageHUD") and stage.has_node("Boss") and stage.has_node("LevelGoal") and stage.has_node("Transiciones")
		var raiders: int = 0
		var checkpoints: int = 0
		for child in stage.get_children():
			raiders += int(String(child.name).begins_with("R9Enemy") and child.scene_file_path.ends_with("/RegionalRaider.tscn"))
			checkpoints += int(child.scene_file_path.ends_with("/Checkpoint.tscn"))
		valid = valid and raiders == 17 and checkpoints == 6
		valid = valid and stage.get_node("Boss").scene_file_path.ends_with("/RegionalBoss.tscn")
		var seen: Dictionary = {}
		for i in range(1, 5):
			var art := stage.get_node_or_null("Zona%d/Arte" % i) as Sprite2D
			var terrain := stage.get_node_or_null("Zona%d/Terreno" % i)
			if art == null or art.texture == null or terrain == null:
				valid = false
				continue
			valid = valid and art.texture.resource_path.begins_with("res://assets/levels/r9_escenas_directas/") and art.scale.x == art.scale.y and terrain.get_child_count() > 2
			seen[art.texture.resource_path] = true
		valid = valid and seen.size() == 4 and not stage.has_node("Escenografia") and not stage.has_node("HorizonteRegional")
		print("R9_DIRECTA ", path, " ok=", valid, " enemigos=", raiders, " checkpoints=", checkpoints)
		failures += int(not valid)
		stage.free()
	print("R9_DIRECTA_FAILS ", failures)
	quit(failures)
