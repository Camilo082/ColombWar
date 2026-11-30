extends Node

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)


func _run() -> void:
	var tree := get_tree()
	var path := "res://.prototype-verification/renovacion-8/b2-fixture-%d.cfg" % OS.get_process_id()
	Campaign.save_path = path
	var first := ConfigFile.new()
	first.set_value("progress", "unlocked_level", 2)
	first.set_value("progress", "profile", 1)
	first.set_value("progress", "saved_run", {"level": 2, "checkpoint": "Checkpoint/SpawnPoint",
		"score": 740, "lives": 2, "crew": [{"profile": 1, "health": 3}]})
	first.set_value("options", "difficulty", 2)
	first.set_value("market", "points", 900)
	first.set_value("market", "spent", 2)
	first.set_value("market", "inventory", {"health": 1})
	_check(first.save(path) == OK, "Preparar una partida con punto de control en el nivel 2")
	Campaign.load_progress()
	var crew: Array[Dictionary] = [{"profile": 2}]
	_check(Campaign.create_slot(1, false, crew), "Crear otra partida con Uribe en el nivel 1")
	Campaign.set_difficulty(0)
	_check(Campaign.has_method(&"load_slot"), "Se puede cargar una partida por espacio")
	if not Campaign.has_method(&"load_slot"):
		tree.quit(1)
		return
	tree.current_scene = null
	await _exercise_routes(path)
	print("CARGAR_B2 ", failures)
	tree.quit(int(failures > 0))


func _exercise_routes(path: String) -> void:
	var tree := get_tree()
	get_window().size = Vector2i(960, 540)
	tree.change_scene_to_file(Campaign.MENU)
	await tree.scene_changed
	var picker = await _open_load()
	_check(picker.loading_mode and picker.slots[1].has_focus(), "Cargar muestra el selector enfocado en el último espacio")
	picker.slots[2].grab_focus()
	_check(picker.confirm_button.disabled and not Campaign.load_slot(2), "Los espacios vacíos no se pueden cargar")
	picker.back_button.pressed.emit()
	await tree.scene_changed
	_check(Campaign.active_slot == 1 and tree.current_scene.get_node("Center/History/Load").has_focus(),
		"Volver conserva la partida activa y devuelve el foco a Cargar partida")
	picker = await _open_load()
	await tree.process_frame
	await tree.process_frame
	var left := InputEventKey.new()
	left.keycode = KEY_LEFT
	left.pressed = true
	get_viewport().push_input(left, true)
	left.pressed = false
	get_viewport().push_input(left, true)
	_check(picker.slots[0].has_focus() and picker.get_node("%LoadStatus").text.contains("Nivel 02"),
		"El teclado selecciona el espacio y la interfaz muestra el punto de control")
	picker.slots[0].grab_focus()
	await _capture("b2-cargar")
	_check(picker.get_viewport_rect().encloses(picker.get_node("Center/Panel").get_global_rect()),
		"El selector cabe a 960×540")
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MAXIMIZED
		await _capture("b2-cargar-maximizado")
		_check(picker.get_viewport_rect().encloses(picker.get_node("Center/Panel").get_global_rect()),
			"El selector cabe maximizado")
		get_window().mode = Window.MODE_WINDOWED
		await tree.process_frame
	var before := FileAccess.get_file_as_bytes(path)
	_check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Simular un archivo temporal no escribible")
	picker.confirm_button.pressed.emit()
	_check(Campaign.active_slot == 1 and Campaign.last_profile == 2
		and before == FileAccess.get_file_as_bytes(path) and picker.get_node("%LoadStatus").text.begins_with("No se pudo"),
		"Ante un fallo de escritura, la selección avisa y conserva la partida activa")
	_check(DirAccess.remove_absolute(path + ".tmp") == OK, "Retirar bloqueo temporal de la prueba")
	picker.confirm_button.pressed.emit()
	await tree.scene_changed
	var level = tree.current_scene
	_check(level.scene_file_path == Campaign.LEVELS[1] and level.player.respawn_point == level.get_node("R9Checkpoint0/SpawnPoint"),
		"Cargar recupera el nivel y el punto de control del espacio seleccionado")
	_check(level.player.profile.title == "Petro" and level.lives == 2 and level.score == 740
		and Campaign.credits() == 7 and Campaign.rank("health") == 1 and Campaign.difficulty == 2,
		"Restaurar conserva personaje, vidas, puntos, economía y dificultad del espacio")
	_check(Campaign.slot_summary(1).profile == 2 and Campaign.slot_summary(1).difficulty == 0,
		"El espacio anterior conserva su personaje y su dificultad")
	await _capture("b2-punto-de-control")
	level._return_to_menu()
	await tree.scene_changed
	Campaign.load_progress()
	_check(Campaign.active_slot == 0 and Campaign.can_continue(), "La recarga del archivo conserva el último espacio usado")
	tree.current_scene.get_node("Home/Panel/Buttons/New").pressed.emit()
	tree.current_scene.get_node("Center/Play/Continue").pressed.emit()
	await tree.scene_changed
	level = tree.current_scene
	_check(level.scene_file_path == Campaign.LEVELS[1] and level.player.respawn_point == level.get_node("R9Checkpoint0/SpawnPoint"),
		"Continuar vuelve al último espacio y al mismo punto de control")
	level._return_to_menu()
	await tree.scene_changed
	Campaign.complete_level(2, 900, {"crew": [{"profile": 1}], "score": 900})
	tree.current_scene.get_node("Home/Panel/Buttons/New").pressed.emit()
	tree.current_scene.get_node("Center/Play/Continue").pressed.emit()
	await tree.scene_changed
	_check(tree.current_scene.scene_file_path == Campaign.LEVELS[2] and tree.current_scene.player.profile.title == "Petro",
		"Una victoria sin punto de control permite continuar al siguiente nivel")
	Campaign.return_to_menu(0, {})
	await tree.scene_changed
	Campaign.complete_level(Campaign.FINAL_STORY_LEVEL, 1300, {})
	tree.current_scene.get_node("Home/Panel/Buttons/New").pressed.emit()
	tree.current_scene.get_node("Center/Play/Continue").pressed.emit()
	await tree.scene_changed
	var finished_menu := tree.current_scene
	_check(finished_menu is Control and finished_menu.get("level_page") != null
		and finished_menu.level_page.visible and finished_menu.level_page.selected == Campaign.unlocked_level - 1,
		"Una campaña completada abre el mapa en el último nivel alcanzado")
	tree.current_scene.queue_free()
	if Sound.fade and Sound.fade.is_valid():
		Sound.fade.kill()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await tree.create_timer(0.25).timeout


func _open_load() -> Node:
	var menu := get_tree().current_scene
	menu.get_node("Home/Panel/Buttons/New").pressed.emit()
	menu.get_node("Center/Play/History").pressed.emit()
	menu.get_node("Center/History/Load").pressed.emit()
	await get_tree().scene_changed
	return get_tree().current_scene


func _capture(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/%s.png" % name)
