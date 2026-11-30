extends Node

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> void:
	print(("PASS " if condition else "FAIL ") + caption)
	failures += int(not condition)


func _run() -> void:
	_check(Campaign.has_method(&"create_slot"), "La campaña puede crear espacios independientes")
	if not Campaign.has_method(&"create_slot"):
		get_tree().quit(1)
		return
	var path := "res://.prototype-verification/renovacion-8/b1-fixture-%s.cfg" % OS.get_process_id()
	Campaign.save_path = path
	var fixture := ConfigFile.new()
	fixture.set_value("progress", "unlocked_level", 3)
	fixture.set_value("progress", "profile", 3)
	fixture.set_value("progress", "saved_run", {"level": 2, "crew": [{"profile": 3}, {"profile": 4}, {"profile": 5}], "checkpoint": "Control2/Marker"})
	fixture.set_value("market", "points", 500)
	fixture.set_value("market", "spent", 1)
	fixture.set_value("market", "inventory", {"health": 2})
	fixture.set_value("options", "difficulty", 2)
	fixture.set_value("audio", "music", 0.28)
	_check(fixture.save(path) == OK, "Preparar guardado anterior")
	var original := FileAccess.get_file_as_bytes(path)
	Campaign.load_progress()
	var migrated := ConfigFile.new()
	_check(migrated.load(path) == OK and migrated.has_section("slots"), "La migración escribe el formato actual")
	_check(FileAccess.get_file_as_bytes(path + ".legacy") == original, "El archivo anterior queda respaldado byte a byte")
	_check(Campaign.last_profile == 0 and Campaign.unlocked_level == 3 and Campaign.credits() == 4
		and Campaign.saved_run.get("checkpoint") == "Control2/Marker", "El primer espacio conserva el progreso anterior")
	var restored_player := preload("res://scenes/Player.tscn").instantiate()
	add_child(restored_player)
	var restored_names: Array[String] = []
	for member in Campaign.saved_run["crew"]:
		restored_player.set_profile(member.profile, true)
		restored_names.append(restored_player.profile.title)
	_check(restored_names == ["Abelardo", "Duque", "Cepeda"], "El guardado anterior conserva los IDs oficiales y sustituye el retirado")
	restored_player.queue_free()
	var crew: Array[Dictionary] = [{"profile": 2}]
	_check(Campaign.call("create_slot", 1, false, crew), "Crear una campaña en el segundo espacio")
	_check(Campaign.credits() == 0 and Campaign.unlocked_level == 1 and Campaign.last_profile == 2
		and Campaign.rank("health") == 0 and is_equal_approx(Campaign.music_volume, 0.28),
		"La nueva campaña aísla la economía y conserva el volumen general")
	_check(not Campaign.call("create_slot", 0, false, crew), "Un espacio ocupado exige confirmación")
	var data: Dictionary = Campaign.call("slot_summary", 0)
	_check(data.credits == 4 and data.unlocked == 3 and data.difficulty == 2, "Consultar un espacio inactivo conserva sus datos")
	Campaign.load_progress()
	_check(Campaign.call("slot_summary", 1).profile == 2 and Campaign.call("slot_summary", 0).profile == 0,
		"Recargar conserva ambas campañas")
	var before := FileAccess.get_file_as_bytes(path)
	_check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Simular un archivo temporal no escribible")
	_check(not Campaign.create_slot(2, false, crew) and Campaign.active_slot == 1
		and FileAccess.get_file_as_bytes(path) == before and not Campaign.slot_summary(2).occupied,
		"Una escritura fallida conserva el archivo y la campaña activa")
	_check(DirAccess.remove_absolute(path + ".tmp") == OK, "Retirar bloqueo temporal de la prueba")
	await _exercise_menu(path)
	_check(Campaign.create_slot(1, true, crew) and Campaign.slot_summary(0).profile == 0
		and Campaign.slot_summary(2).profile == 0, "Reemplazar un espacio mantiene intactos los otros dos")
	_check(Campaign._save_progress(), "Actualizar el respaldo con los tres espacios")
	var broken := ConfigFile.new()
	broken.set_value("progress", "unlocked_level", 1)
	broken.set_value("slots", "version", 1)
	broken.set_value("slots", "active", 9)
	_check(broken.save(path) == OK, "Simular un índice de guardado dañado")
	var damaged := FileAccess.get_file_as_bytes(path)
	Campaign.load_progress()
	_check(Campaign.active_slot == 1 and Campaign.slot_summary(0).profile == 0 and Campaign.slot_summary(2).profile == 0,
		"El respaldo recupera los tres espacios cuando el principal es inválido")
	_check(Campaign._save_progress() and FileAccess.get_file_as_bytes(path + ".corrupt") == damaged
		and FileAccess.get_file_as_bytes(path + ".legacy") == original, "La recuperación conserva los originales")
	broken.set_value("slots", "version", 2)
	_check(broken.save(path) == OK, "Simular un guardado de una versión posterior")
	var newer := FileAccess.get_file_as_bytes(path)
	Campaign.load_progress()
	_check(Campaign.slot_read_error and not Campaign._save_progress() and FileAccess.get_file_as_bytes(path) == newer,
		"Una versión desconocida queda protegida contra escritura")
	if get_tree().current_scene:
		get_tree().current_scene.queue_free()
	Sound.fade.kill()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await get_tree().create_timer(0.2).timeout
	print("ESPACIOS_B1 ", failures)
	get_tree().quit(int(failures > 0))


func _exercise_menu(path: String) -> void:
	var tree := get_tree()
	tree.current_scene = null
	get_window().size = Vector2i(960, 540)
	tree.change_scene_to_file(Campaign.MENU)
	await tree.scene_changed
	var menu := tree.current_scene
	menu.get_node("Home/Panel/Buttons/New").pressed.emit()
	menu.get_node("Center/Play/History").pressed.emit()
	menu.get_node("Center/History/New").pressed.emit()
	await tree.scene_changed
	var picker = tree.current_scene
	_check(picker.slots.size() == 3, "Nueva partida muestra tres espacios")
	picker.slots[0].grab_focus()
	await _capture("b1-espacios")
	_check(picker.get_viewport_rect().encloses(picker.get_node("Center/Panel").get_global_rect()),
		"Los espacios caben a 960×540")
	var prior := FileAccess.get_file_as_bytes(path)
	picker.confirm_button.pressed.emit()
	_check(picker.overwrite_dialog.visible and picker.cancel_replace.has_focus(),
		"Reemplazar pide confirmación con Cancelar enfocado")
	await _capture("b1-confirmacion")
	picker.cancel_replace.pressed.emit()
	_check(FileAccess.get_file_as_bytes(path) == prior and not picker.overwrite_dialog.visible,
		"Cancelar deja el guardado intacto")
	picker.confirm_button.pressed.emit()
	picker.replace_button.pressed.emit()
	await tree.scene_changed
	var roster = tree.current_scene
	_check(FileAccess.get_file_as_bytes(path) == prior, "Aceptar el aviso aún no reemplaza la partida")
	roster.back_button.pressed.emit()
	await tree.scene_changed
	picker = tree.current_scene
	_check(FileAccess.get_file_as_bytes(path) == prior, "Volver desde Personajes anula el reemplazo")
	var right := InputEventJoypadButton.new()
	right.button_index = JOY_BUTTON_DPAD_RIGHT
	right.pressed = true
	get_viewport().push_input(right, true)
	_check(picker.slots[2].has_focus(), "El mando selecciona el tercer espacio")
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MAXIMIZED
		await _capture("b1-espacios-maximizado")
		_check(picker.get_viewport_rect().encloses(picker.get_node("Center/Panel").get_global_rect()),
			"Los espacios caben con la ventana maximizada")
		get_window().mode = Window.MODE_WINDOWED
	picker.confirm_button.pressed.emit()
	await tree.scene_changed
	roster = tree.current_scene
	roster.confirm_button.pressed.emit()
	await tree.scene_changed
	await tree.create_timer(0.20).timeout
	_check(tree.current_scene.scene_file_path == Campaign.LEVELS[0] and Campaign.active_slot == 2
		and Campaign.slot_summary(2).seconds > 0, "Crear carga El Congreso y registra el tiempo de juego")
	_check(Campaign._save_progress(), "El tercer espacio se guarda")
	Campaign.close_slot_picker()
	await tree.scene_changed
	_check(tree.current_scene.get_node("Center/History/New").has_focus(), "Volver devuelve el foco a Nueva partida")


func _capture(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.22).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/%s.png" % name)
