extends Node

var failures := 0
var menu: Control

func verify(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func _ready() -> void:
	run.call_deferred()

func settle() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(0.18).timeout
	for frame in range(3):
		await get_tree().process_frame

func layout_check(label: String) -> void:
	var view := get_viewport().get_visible_rect()
	var buttons: Control = menu.get_node("Home/Panel/Buttons")
	verify(view.encloses(buttons.get_global_rect()), label + " botones visibles")
	verify(not menu.get_node("RetroTitle").get_global_rect().intersects(buttons.get_global_rect()),
		label + " título separado de los botones")
	var backdrop: Control = menu.get_node("Backdrop")
	verify(backdrop.size.is_equal_approx(view.size), label + " fondo cubre viewport")

func section_check(section: Control) -> void:
	await settle()
	verify(get_viewport().get_visible_rect().encloses(section.get_global_rect()),
		section.name + " visible a 960×540")
	for child in section.get_children():
		if child is ArcadeButton or child is OptionButton:
			verify(child.size.x >= child.get_minimum_size().x, "%s — %s cabe" % [section.name, child.name])

func run() -> void:
	Campaign.save_path = "res://.prototype-verification/ocaso-test-%d.cfg" % OS.get_process_id()
	Campaign.load_progress()
	menu = preload("res://scenes/MainMenu.tscn").instantiate()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(menu)
	await settle()
	var menu_music: Tween = Sound.fade
	await get_tree().create_timer(0.3).timeout
	await capture_retro("Despues")
	send_key(KEY_ENTER)
	await settle()
	verify(menu.play_page.visible, "Enter abre JUGAR desde la portada")
	send_key(KEY_ESCAPE)
	await settle()
	verify(menu.new_button.has_focus(), "Escape devuelve el foco a JUGAR")
	verify(menu.main_buttons.get_child_count() == 5, "Cinco botones")
	verify(menu.continue_button.disabled, "Continuar deshabilitado sin partida")
	var i := 0
	for title in ["VERSUS", "JUGAR", "PERSONAJES", "OPCIONES", "SALIR"]:
		verify(menu.main_buttons.get_child(i).text == title, title)
		verify(menu.main_buttons.get_child(i) is ArcadeButton, title + " usa el botón arcade")
		i += 1
	var backdrop: Control = menu.get_node("Backdrop")
	var initial_rect := backdrop.get_global_rect()
	var initial_texture: Texture2D = backdrop.texture
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(20,20)
	Input.parse_input_event(motion)
	await settle()
	motion.position = Vector2(900,500)
	Input.parse_input_event(motion)
	await settle()
	verify(backdrop.get_global_rect() == initial_rect and backdrop.texture == initial_texture, "Fondo fijo al mover el mouse")
	verify(backdrop.visible and backdrop.texture.resource_path.ends_with("/plaza_cine_colombiano.png"), "Fondo original de la plaza visible")
	for dimensions in DisplayPreferences.RESOLUTIONS:
		get_window().size = dimensions
		await settle()
		layout_check(str(get_window().size))
		for page_name in ["Play", "Multiplayer", "Roster", "Options", "DuelSetup", "CoopSetup"]:
			var page: VBoxContainer = menu.get_node("Center/" + page_name)
			menu._open_section(page)
			await settle()
			verify(get_viewport().get_visible_rect().encloses(page.get_global_rect()),
				"%s visible a %s" % [page_name, get_window().size])
			menu._on_back_pressed()
		menu.new_button.grab_focus()
	var native := DisplayServer.get_name() != "headless"
	if native:
		get_window().mode = Window.MODE_MAXIMIZED
		await settle()
		verify(get_window().mode == Window.MODE_MAXIMIZED, "Maximizar ventana")
		layout_check("Maximizada")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/a1-inicio-maximizado.png")
		get_window().mode = Window.MODE_WINDOWED
		await settle()
		get_window().size = Vector2i(1280,720)
		await settle()
		layout_check("Restaurada")
	get_window().size = Vector2i(960, 540)
	await settle()
	if native:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/a1-inicio.png")
	menu.new_button.pressed.emit()
	await settle()
	verify(menu.play_page.visible, "JUGAR abre submenú después de cambiar la resolución")
	await section_check(menu.play_page)
	await capture_retro("Jugar")
	var history: Button = menu.get_node_or_null("Center/Play/History")
	verify(history != null and history.has_focus() and menu.play_page.get_node("Training").visible and menu.continue_button.visible,
		"JUGAR ofrece Campaña, Continuar y Entrenamiento")
	if history == null:
		get_tree().quit(1)
		return
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	menu._input(confirm)
	var history_page: Control = menu.get_node("Center/History")
	verify(history_page.visible and history_page.get_node("New").has_focus(), "Botón A abre Modo Historia")
	await section_check(history_page)
	verify(history_page.get_node("Load").disabled, "Cargar partida deshabilitado sin guardado")
	if native:
		get_window().mode = Window.MODE_MAXIMIZED
		await settle()
		verify(get_viewport().get_visible_rect().encloses(history_page.get_global_rect()),
			"Historia completa con ventana maximizada")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/a1-historia-maximizada.png")
		get_window().mode = Window.MODE_WINDOWED
		await settle()
		get_window().size = Vector2i(960, 540)
		await settle()
	var difficulty: Button = history_page.get_node("Difficulty")
	difficulty.grab_focus()
	menu._input(confirm)
	verify(menu.difficulty_page.visible, "Botón A abre la dificultad")
	menu.difficulty_page.back_button.pressed.emit()
	verify(difficulty.has_focus(), "Volver desde dificultad recupera el foco")
	if native:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/a1-historia.png")
	var map: Button = history_page.get_node("Select")
	map.pressed.emit()
	verify(menu.level_page.visible, "Seleccionar nivel abre el mapa")
	menu.level_page.back_requested.emit()
	verify(history_page.visible and map.has_focus(), "El mapa devuelve el foco a Seleccionar nivel")
	var market: Button = history_page.get_node("Market")
	market.grab_focus()
	market.pressed.emit()
	verify(is_instance_valid(Campaign.market), "Mercado e inventario abre el mercado")
	Campaign.market.close()
	verify(market.has_focus(), "Cerrar el mercado recupera el foco")
	await settle()
	var cancel := InputEventKey.new()
	cancel.keycode = KEY_ESCAPE
	cancel.pressed = true
	get_viewport().push_input(cancel, true)
	cancel.pressed = false
	get_viewport().push_input(cancel, true)
	verify(history.has_focus(), "Volver devuelve el foco a Modo Historia")
	if native:
		await settle()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/a1-jugar.png")
	menu._on_back_pressed()
	verify(menu.new_button.has_focus(), "Volver devuelve el foco a JUGAR")
	send_pad(JOY_BUTTON_DPAD_UP)
	var multiplayer: Button = menu.get_node("Home/Panel/Buttons/Versus")
	verify(multiplayer.has_focus(), "Cruceta sube de JUGAR a VERSUS")
	send_pad(JOY_BUTTON_A)
	var local_page: Control = menu.get_node("Center/Multiplayer")
	verify(local_page.visible, "Multijugador abre su submenú")
	await section_check(local_page)
	await capture_retro("Versus")
	local_page.get_node("Coop").pressed.emit()
	await section_check(menu.get_node("Center/CoopSetup"))
	var local_players: OptionButton = menu.get_node("Center/CoopSetup/LocalPlayers")
	local_players.grab_focus()
	menu._input(confirm)
	verify(local_players.get_popup().visible, "Botón A abre la cantidad de jugadores locales")
	local_players.get_popup().hide()
	if native:
		await settle()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/a1-multijugador.png")
	send_pad(JOY_BUTTON_B)
	verify(local_page.get_node("Coop").has_focus(), "Volver devuelve el foco a Cooperativo")
	send_pad(JOY_BUTTON_B)
	verify(multiplayer.has_focus(), "Botón B devuelve el foco a VERSUS")
	send_key(KEY_DOWN)
	send_key(KEY_DOWN)
	var roster_button: Button = menu.get_node("Home/Panel/Buttons/Characters")
	verify(roster_button.has_focus(), "Flecha abajo enfoca PERSONAJES")
	send_key(KEY_ENTER)
	var roster_page: Control = menu.get_node("Center/Roster")
	verify(roster_page.visible and roster_page.get_node("Characters").has_focus(), "PERSONAJES abre su submenú")
	await section_check(roster_page)
	await capture_retro("Personajes")
	send_key(KEY_ESCAPE)
	verify(roster_button.has_focus(), "Escape devuelve el foco a PERSONAJES")
	var options: Button = menu.get_node("Home/Panel/Buttons/Options")
	send_pad(JOY_BUTTON_DPAD_DOWN)
	verify(options.has_focus(), "Cruceta enfoca OPCIONES")
	send_pad(JOY_BUTTON_A)
	verify(menu.options_page.visible and menu.get_node("Shade").visible, "OPCIONES y atenuación")
	await section_check(menu.options_page)
	await capture_retro("Opciones")
	for name in ["Controls", "Audio", "Credits"]:
		var origin: Button = menu.options_page.get_node(name)
		origin.pressed.emit()
		await section_check(menu.get_node("Center/" + name))
		menu._on_back_pressed()
		verify(origin.has_focus(), "Volver desde " + name + " devuelve el foco")
	menu._on_back_pressed()
	verify(menu.main_page.visible and not menu.get_node("Shade").visible and options.has_focus(), "Volver al menú devuelve el foco a OPCIONES")
	verify(Sound.current_track == &"menu" and Sound.fade == menu_music and Sound.music_players[0].playing,
		"La navegación conserva la reproducción del menú sin reiniciarla")
	menu.queue_free()
	await settle()
	await check_launches()
	await check_roster_routes()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await settle()
	print("MENU_CINE ", failures)
	get_tree().quit(1 if failures else 0)


func check_launches() -> void:
	var tree := get_tree()
	tree.current_scene = null
	for route in ["History/New", "Multiplayer/Duel", "Multiplayer/Coop", "Multiplayer/LAN"]:
		Campaign.saved_run = {"level": 1}
		verify(tree.change_scene_to_file("res://scenes/MainMenu.tscn") == OK, "Cargar el menú para " + route)
		await tree.scene_changed
		var host := tree.current_scene
		verify(not host.get_node("Center/History/Load").disabled, "Cargar partida habilitado con guardado")
		if route.begins_with("History"):
			host.get_node("Home/Panel/Buttons/New").pressed.emit()
			host.get_node("Center/Play/History").pressed.emit()
		else:
			host.get_node("Home/Panel/Buttons/Versus").pressed.emit()
		host.get_node("Center/" + route).pressed.emit()
		if route.ends_with("/Coop"):
			host.get_node("Center/CoopSetup/Launch").pressed.emit()
		await tree.scene_changed
		var expected := "CharacterSelect"
		if route == "History/New":
			expected = "NewGameSlots"
		elif route.ends_with("/LAN"):
			expected = "LanLobby"
		verify(tree.current_scene.scene_file_path == "res://scenes/%s.tscn" % expected, route + " abre " + expected)
		if expected == "CharacterSelect":
			verify(Campaign.duel_requested == route.ends_with("/Duel")
				and Campaign.requested_crew == (1 if route.begins_with("History") else 2),
				route + " configura el tipo de partida y el número de jugadores")
		verify(Sound.current_track == &"menu", "La música del menú sigue activa en " + expected)
	tree.current_scene.queue_free()
	await settle()

func send_key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	get_viewport().push_input(key, true)
	key.pressed = false
	get_viewport().push_input(key, true)


func send_pad(code: JoyButton) -> void:
	var pad := InputEventJoypadButton.new()
	pad.button_index = code
	pad.pressed = true
	get_viewport().push_input(pad, true)
	pad.pressed = false
	get_viewport().push_input(pad, true)


func capture_retro(name: String) -> void:
	if DisplayServer.get_name() != "headless" and OS.has_environment("REVISION_CAPTURAS"):
		await RenderingServer.frame_post_draw
		var target := OS.get_environment("REVISION_CAPTURAS").path_join(name + ".png")
		verify(get_viewport().get_texture().get_image().save_png(target) == OK, "Captura " + name)

func check_roster_routes() -> void:
	var tree := get_tree()
	tree.current_scene = null
	tree.change_scene_to_file("res://scenes/MainMenu.tscn")
	await tree.scene_changed
	for action in ["Characters", "Abilities", "Profiles"]:
		var home := tree.current_scene
		home.get_node("Home/Panel/Buttons/Characters").pressed.emit()
		home.get_node("Center/Roster/" + action).pressed.emit()
		await tree.scene_changed
		var gallery = tree.current_scene
		verify(gallery.cards.size() == 5 and gallery.stats_panel.visible, action + " abre la galería de cinco perfiles")
		if action == "Abilities":
			verify(gallery.preview_button.has_focus(), "Ver habilidades enfoca la previsualización")
		gallery.back_button.pressed.emit()
		await tree.scene_changed
		verify(tree.current_scene.get_node("Center/Roster/" + action).has_focus(), "La galería devuelve el foco a " + action)
	tree.current_scene.queue_free()
	await settle()
