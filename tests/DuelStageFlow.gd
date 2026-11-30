extends Node

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> void:
	print(("PASS " if condition else "FAIL ") + caption)
	failures += int(not condition)


func _run() -> void:
	var tree := get_tree()
	get_window().size = Vector2i(960, 540)
	tree.current_scene = null
	tree.change_scene_to_file("res://scenes/MainMenu.tscn")
	await tree.scene_changed
	var menu := tree.current_scene
	menu.get_node("Home/Panel/Buttons/Versus").pressed.emit()
	menu.get_node("Center/Multiplayer/Setup").pressed.emit()
	var arena_button := menu.get_node_or_null("Center/DuelSetup/Arena") as Button
	_check(arena_button != null, "Multijugador permite elegir arena")
	if arena_button == null:
		tree.quit(1)
		return
	arena_button.pressed.emit()
	await tree.scene_changed
	var selector = tree.current_scene
	_check(Sound.current_track == &"menu", "La selección conserva la música de menú")
	await _capture("a2-plaza")
	var right := InputEventJoypadButton.new()
	right.button_index = JOY_BUTTON_DPAD_RIGHT
	right.pressed = true
	get_viewport().push_input(right, true)
	_check(selector.stage_buttons[1].has_focus() and selector.stage_buttons[1].button_pressed,
		"La cruceta selecciona y destaca Los Faroles")
	_check(not selector.preview_street.get_node("SideWalk/CollisionShape2D").disabled,
		"La vista previa de Los Faroles muestra la segunda pasarela del combate")
	await _capture("a2-faroles-selector")
	_check(selector.get_viewport_rect().encloses(selector.get_node("Center/Panel").get_global_rect()),
		"El selector completo cabe a 960×540")
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MAXIMIZED
		await _capture("a2-faroles-maximizado")
		_check(selector.get_viewport_rect().encloses(selector.get_node("Center/Panel").get_global_rect()),
			"El selector completo cabe maximizado")
		get_window().mode = Window.MODE_WINDOWED
		await get_tree().process_frame
	selector.confirm_button.pressed.emit()
	await tree.scene_changed
	menu = tree.current_scene
	var returned := menu.get_node("Center/DuelSetup/Arena") as Button
	_check(Campaign.duel_stage == 1 and returned.has_focus(), "Confirmar conserva la arena y devuelve el foco")

	returned.pressed.emit()
	await tree.scene_changed
	selector = tree.current_scene
	selector.stage_buttons[0].grab_focus()
	selector.back_button.pressed.emit()
	await tree.scene_changed
	menu = tree.current_scene
	_check(Campaign.duel_stage == 1, "Volver descarta una arena sin confirmar")

	menu.get_node("Center/DuelSetup/Characters").pressed.emit()
	await tree.scene_changed
	var roster = tree.current_scene
	roster.cards[1].pressed.emit()
	roster.confirm_button.pressed.emit()
	roster.cards[2].pressed.emit()
	roster.confirm_button.pressed.emit()
	await tree.scene_changed
	menu = tree.current_scene
	_check(Campaign.duel_profiles == [1, 2] and menu.get_node("Center/DuelSetup/Characters").has_focus(),
		"Configurar personajes conserva el reparto sin iniciar combate")
	menu.get_node("Center/DuelSetup/Back").pressed.emit()
	menu.get_node("Center/Multiplayer/Duel").pressed.emit()
	await tree.scene_changed
	var arena = tree.current_scene
	_check(not arena.get_node("Street/SideWalk/CollisionShape2D").disabled, "La partida carga las dos pasarelas elegidas")
	_check(arena.crew[0].profile.title == "Petro" and arena.crew[1].profile.title == "Uribe", "La partida usa el reparto elegido")
	await tree.create_timer(1.6).timeout
	_check(arena.crew[0].is_on_floor() and arena.crew[1].is_on_floor(), "Los dos combatientes aterrizan en el suelo")
	for x in [560.0, 880.0]:
		var query := PhysicsRayQueryParameters2D.create(Vector2(x, 300), Vector2(x, 360), 1)
		var hit: Dictionary = arena.get_world_2d().direct_space_state.intersect_ray(query)
		_check(hit.has("position") and is_equal_approx(hit.position.y, 341.0), "Colisión en el borde visible de la terraza %d" % x)
	await _capture("a2-faroles-combate")
	Campaign.duel_round_wins[0] = 1
	Campaign.next_duel_round()
	await tree.scene_changed
	_check(Campaign.duel_stage == 1 and Campaign.duel_round_wins == [1, 0], "La siguiente ronda conserva arena y marcador")
	Campaign.restart_duel()
	await tree.scene_changed
	_check(Campaign.duel_stage == 1 and Campaign.duel_round_wins == [0, 0], "La revancha conserva arena y reinicia el marcador")
	tree.current_scene.queue_free()
	if Sound.fade and Sound.fade.is_valid():
		Sound.fade.kill()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await tree.create_timer(0.25).timeout
	print("DUELO_A2 ", failures)
	tree.quit(int(failures > 0))


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.30).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/%s.png" % name)
