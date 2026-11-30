extends Node

var failures := 0
var capture_dir := ProjectSettings.globalize_path("res://.prototype-verification/edition4")
var native := false

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout

func capture(label: String) -> void:
	if native:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		check(img.save_png(capture_dir.path_join(label + ".png")) == OK,label + " PNG")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(capture_dir)
	native = DisplayServer.get_name() != "headless"
	var id := str(Time.get_ticks_usec())
	Campaign.save_path = capture_dir.path_join(id + "-campaign.cfg")
	DisplayPreferences.config_path = capture_dir.path_join(id + "-display.cfg")
	Campaign.load_progress()
	DisplayPreferences.load_preferences()
	var menu := preload("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await settle()
	for dims in DisplayPreferences.RESOLUTIONS:
		if native:
			get_window().size = dims
			await settle()
			var buttons: Control = menu.get_node("Home/Panel/Buttons")
			check(get_viewport().get_visible_rect().encloses(buttons.get_global_rect()), "Menú visible %s solicitado, %s efectivo" % [dims,get_window().size])
	if native:
		get_window().size = Vector2i(1280,720)
		get_window().mode = Window.MODE_MAXIMIZED
		await settle()
		check(get_window().mode == Window.MODE_MAXIMIZED,"Maximizar")
		await capture("menu-maximizado")
		var key := InputEventKey.new()
		key.keycode = KEY_F11
		key.pressed = true
		DisplayPreferences._input(key)
		await settle()
		check(get_window().mode == Window.MODE_FULLSCREEN,"F11 pantalla completa")
		DisplayPreferences._input(key)
		await settle()
		check(get_window().mode == Window.MODE_MAXIMIZED,"F11 restaura maximizada")
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1280,720)
	var settings := DisplayPreferences.current_settings()
	var candidate := settings.duplicate()
	candidate.fps = 30
	DisplayPreferences.begin_preview(candidate)
	check(Engine.max_fps == 30,"Aplicar FPS")
	DisplayPreferences.preview_timer.timeout.emit()
	check(Engine.max_fps == settings.fps,"Restaurar FPS al expirar")
	DisplayPreferences.begin_preview(candidate)
	check(DisplayPreferences.confirm(),"Confirmar opciones")
	DisplayPreferences.load_preferences()
	check(Engine.max_fps == 30,"Preferencias persistidas")
	check(not Campaign.purchase("health"),"Saldo insuficiente")
	menu.get_node("Home/Panel/Buttons/New").pressed.emit()
	menu.get_node("Center/Play/History").pressed.emit()
	menu.get_node("Center/History/Market").pressed.emit()
	await settle()
	check(is_instance_valid(Campaign.market) and Campaign.market.visible,"Mercado desde Jugar")
	await capture("mercado")
	Campaign.market.close()
	menu._on_select_pressed()
	await settle()
	await capture("mapa")
	menu.queue_free()
	await settle()
	var level := preload("res://scenes/Main.tscn").instantiate()
	add_child(level)
	await settle()
	await capture("nivel-1")
	var target: Node = level.get_node("DronRadicador")
	var hp: int = target.hit_points
	target.take_projectile_hit(1)
	check(target.hit_points == hp-1, "Daño de proyectil al dron")
	target.take_projectile_hit(hp)
	check(Campaign.credits() >= 1 and target.is_queued_for_deletion(),"Baja del dron acredita puntos")
	var prior := Campaign.total_points
	target.take_projectile_hit(hp)
	check(Campaign.total_points == prior,"Baja sin duplicar")
	level.save_checkpoint()
	check(Campaign.has_saved_run(),"Checkpoint persistido")
	check(level.finish_enemy == null, "El Congreso termina con la guardia del recinto")
	level.player.set_physics_process(false)
	level.player.global_position = Vector2(7770, 420)
	for guard_name in level.exit_guards:
		level.get_node(guard_name).take_projectile_hit(100)
	await get_tree().create_timer(1.4).timeout
	check(level.completed, "Derrotar a la guardia habilita la salida del recinto")
	check(Campaign.unlocked_level == 2 and Campaign.total_points >= 5000,"Victoria y desbloqueo")
	check(not Campaign.purchase("inexistente"),"Producto desconocido rechazado")
	check(Campaign.purchase("life") and Campaign.rank("life") == 1,"Compra de vida")
	var balance := Campaign.credits()
	Campaign.load_progress()
	check(Campaign.credits() == balance and Campaign.rank("life") == 1,"Inventario persistente")
	check(Campaign.consume("life") and not Campaign.consume("life"),"Consumo único")
	level.queue_free()
	await settle()
	var selector := preload("res://scenes/CharacterSelect.tscn").instantiate()
	add_child(selector)
	await settle()
	check(selector.cards.size() == 3, "Selector con tres protagonistas")
	await capture("selector")
	selector.queue_free()
	await settle()
	for path in Campaign.LEVELS.slice(1):
		var stage: Node = load(path).instantiate()
		add_child(stage)
		await settle()
		check(stage.crew.size() == 1 and stage.level_goal != null, "Arranque " + path)
		await capture("nivel-%d" % stage.level_number)
		stage.queue_free()
		await settle()
	var arena := preload("res://scenes/DuelArena.tscn").instantiate()
	add_child(arena)
	await settle()
	check(arena.crew.size() == 2 and arena.crew[0].duel,"Duelo local")
	await capture("duelo")
	arena.queue_free()
	await settle()
	print("RESULT ",failures)
	get_tree().quit(1 if failures else 0)

