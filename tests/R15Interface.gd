extends SceneTree

var q := "user://"
var failures := 0
var menu: Node
const ExtraScreens := {
	"NewGameSlots": "R15-Partidas",
	"DuelStageSelect": "R15-Arenas",
	"LanLobby": "R15-LAN",
	"InputOptions": "R15-Controles",
}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, context: String) -> void:
	print("PASS " if ok else "FAIL ", context)
	failures += int(not ok)

func capture(label: String) -> void:
	await create_timer(0.38).timeout
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	check(shot.save_png(q.path_join(label + ".png")) == OK, label + " " + str(shot.get_size()))

func click(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func keyboard_down() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_DOWN
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func load_menu() -> void:
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await scene_changed
	menu = current_scene

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		q = args[0]
	root.mode = Window.MODE_WINDOWED
	await load_menu()
	var page: VBoxContainer = menu.get_node("Home/Panel/Buttons")
	check(page.get_children().map(func(button: Button): return button.text) == ["CAMPAÑA", "MULTIJUGADOR", "OPCIONES", "CRÉDITOS", "SALIR"], "Cinco rutas activas en orden")
	check(root.theme != null and root.theme.default_font.has_char(0x00F1) and root.theme.default_font.has_char(0x00C9), "Tipografía global y caracteres españoles")
	var logo: TextureRect = menu.get_node("RetroTitle")
	for resolution: Vector2i in [Vector2i(1280,720), Vector2i(1366,768), Vector2i(1920,1080), Vector2i(2560,1440)]:
		root.size = resolution
		await create_timer(0.16).timeout
		check(root.size == resolution and root.get_visible_rect().encloses(page.get_global_rect()) and not page.get_global_rect().intersects(logo.get_global_rect()), "Encuadre %dx%d" % [resolution.x, resolution.y])
		await capture("R15-Menú-%d" % resolution.x)
	root.size = Vector2i(1280,720)
	for mode in [Window.MODE_MAXIMIZED, Window.MODE_FULLSCREEN]:
		root.mode = mode
		await create_timer(0.2).timeout
		check(root.mode == mode and root.get_visible_rect().encloses(page.get_global_rect()), "Vista " + str(mode))
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	await create_timer(0.3).timeout
	page.get_node("New").grab_focus()
	await keyboard_down()
	check(page.get_node("Versus").has_focus(), "Teclado avanza de Campaña a Multijugador")
	await click(page.get_node("Credits"))
	check(menu.get_node("Center/Credits").visible, "Ratón abre Créditos")
	await capture("R15-Créditos")
	menu._on_back_pressed()
	check(page.get_node("Credits").has_focus(), "Volver de créditos conserva el foco")
	page.get_node("New").pressed.emit()
	menu.get_node("Center/Play/Characters").pressed.emit()
	check(menu.get_node("Center/Roster").visible, "Personajes accesibles desde campaña")
	menu._on_back_pressed()
	menu._on_back_pressed()
	page.get_node("Options").pressed.emit()
	await capture("R15-Opciones")
	menu.get_node("Center/Options/Display").pressed.emit()
	await capture("R15-Pantalla")
	var preferences = root.get_node("DisplayPreferences")
	preferences.panel._cancel()
	menu._on_back_pressed()
	page.get_node("Versus").pressed.emit()
	await capture("R15-Multijugador")
	var controller := InputEventJoypadButton.new()
	controller.button_index = JOY_BUTTON_B
	controller.pressed = true
	root.push_input(controller, true)
	await process_frame
	check(menu.get_node("Home").visible, "Cancelación mediante evento de mando")
	menu.get_node("Home/Panel/Buttons/New").pressed.emit()
	menu.get_node("Center/Play/History").pressed.emit()
	await capture("R15-Campaña")
	menu.get_node("Center/History/Difficulty").pressed.emit()
	await capture("R15-Dificultad")
	root.get_node("Campaign").request_selection(1, 2)
	await scene_changed
	await capture("R15-Selección")
	var selector = current_scene
	for index in 2:
		var device: int = selector.campaign_devices[index]
		if device < 0:
			selector._choose(index)
		else:
			selector._select(index)
			var confirm := InputEventJoypadButton.new()
			confirm.device = device
			confirm.button_index = JOY_BUTTON_A
			confirm.pressed = true
			selector._input(confirm)
	await scene_changed
	await create_timer(2.5).timeout
	check(current_scene.crew.size() == 2, "Inicio de campaña cooperativa")
	await capture("R15-Campaña-HUD")
	current_scene.get_node("StageHUD/RunMenu").toggle_pause()
	await capture("R15-Pausa")
	paused = false
	var campaign = root.get_node("Campaign")
	campaign.open_market(current_scene, "Mercado")
	await capture("R15-Mercado")
	campaign.market.queue_free()
	paused = false
	campaign.duel_devices.assign([-2, -2, -2, -2])
	var fighters: Array[int] = [0, 1, 4, 5]
	campaign.start_duel(fighters, 90)
	await scene_changed
	await create_timer(1.4).timeout
	await capture("R15-HUD-Multijugador")
	current_scene._finish(0)
	await capture("R15-Resultados")
	for scene_path: String in ExtraScreens:
		var loaded := change_scene_to_file("res://scenes/" + scene_path + ".tscn")
		check(loaded == OK, "Carga de " + scene_path)
		if loaded == OK:
			await scene_changed
			await capture(ExtraScreens[scene_path])
	print("R15_INTERFAZ_FAILS ", failures)
	if failures == 0:
		root.get_node("Sound").request_quit()
	else:
		quit(1)
