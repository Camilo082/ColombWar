extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var failures := 0
	var inventory := {}
	for level in range(1, 8):
		var path := "res://scenes/Main.tscn" if level == 1 else "res://scenes/Level%d.tscn" % level
		var packed := load(path) as PackedScene
		if packed == null:
			failures += 1
			continue
		var stage := packed.instantiate()
		var landscape := stage.get_node("HorizonteRegional")
		var textures: Array[Texture2D] = [landscape.get("sky"), landscape.get("mountains"), landscape.get("horizon")]
		for art in stage.get_node("Escenografia").get_children():
			if art is Sprite2D:
				textures.append(art.texture)
		var valid := true
		for artwork in textures:
			if artwork == null or not artwork.resource_path.begins_with("res://assets/levels/r9_modular_nuevo/"):
				valid = false
			else:
				inventory[artwork.resource_path] = true
		var raiders := 0
		for child in stage.get_children():
			if String(child.name).begins_with("R9Enemy"):
				raiders += int(child.scene_file_path.ends_with("/RegionalRaider.tscn"))
		valid = valid and raiders == 17
		valid = valid and stage.get_node("Boss").scene_file_path.ends_with("/RegionalBoss.tscn")
		valid = valid and stage.get_node("StageHUD").scene_file_path == "res://scenes/StageHUD.tscn"
		valid = valid and stage.get_node("LevelCamera").limit_right >= 44800
		for district in range(1, 7):
			valid = valid and stage.has_node("Distrito%d" % district)
		stage.free()
		failures += int(not valid)
		print("R9_MODULAR_ESCENA ", path, " ok=", valid)
	if OS.get_cmdline_user_args().has("exportado"):
		for old in ["r9_extensos", "r9_pintado", "r9_continuo"]:
			var directory := DirAccess.open("res://assets/levels/" + old)
			failures += int(directory != null and (directory.get_files().size() > 0 or directory.get_directories().size() > 0))
	failures += int(inventory.size() != 360)
	print("R9_MODULAR_RECURSOS ", inventory.size(), " fallos=", failures)
	quit(failures)
