extends SceneTree
## Run after editor import: godot --headless --path . --script res://tests/R9Pintado.gd
func _initialize() -> void:
	var fails := 0
	var paintings := {}
	for i in range(1, 8):
		var path := "res://scenes/Main.tscn" if i == 1 else "res://scenes/Level%d.tscn" % i
		var packed := load(path) as PackedScene
		if packed == null:
			print("FAIL load ", path)
			fails += 1
			continue
		var stage := packed.instantiate()
		for name in ["Player", "LevelCamera", "StageHUD", "LevelGoal", "Boss", "R9PaintedTransit"]:
			if not stage.has_node(NodePath(name)):
				print("FAIL missing ", name, " ", path)
				fails += 1
		for j in range(1, 4):
			var room := stage.get_node_or_null("PaintedRoom%d" % j)
			if room == null:
				fails += 1
				continue
			var art := room.get_node_or_null("Artwork") as Sprite2D
			var ground := room.get_node_or_null("Terrain") as StaticBody2D
			if art == null or art.texture == null or ground == null or ground.get_child_count() < 3:
				fails += 1
			elif not art.texture.resource_path.begins_with("res://assets/levels/r9_pintado/") or art.scale != Vector2(1.5, 1.5) or art.region_enabled or art.material != null or art.modulate != Color.WHITE:
				fails += 1
			else:
				paintings[art.texture.resource_path] = true
		for child in stage.get_children():
			if String(child.name).begins_with("R9Enemy") and not child.scene_file_path.ends_with("/RegionalRaider.tscn"):
				fails += 1
		if not stage.get_node("Boss").scene_file_path.ends_with("/RegionalBoss.tscn"):
			fails += 1
		stage.free()
	fails += int(paintings.size() != 21)
	print("R9_PINTADO_ILUSTRACIONES ", paintings.size())
	print("R9_PINTADO_FAILS ", fails)
	quit(fails)
