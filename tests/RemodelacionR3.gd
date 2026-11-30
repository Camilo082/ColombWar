extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)

func run() -> void:
	var campaign = root.get_node("Campaign")
	campaign.duel_menu_focus = &""
	campaign.history_return = &""
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await scene_changed
	await create_timer(0.45).timeout
	var menu = current_scene
	var labels: Array[String] = []
	for button in menu.main_buttons.get_children():
		if button is Button and button.visible:
			labels.append(button.text)
	check(labels == ["VERSUS", "JUGAR", "PERSONAJES", "OPCIONES", "SALIR"], "Cinco entradas principales")
	check(menu.get_node("Backdrop").texture.resource_path == "res://assets/ui/menu/plaza_cine_colombiano.png", "Fondo retro original")
	check(menu.main_buttons.find_children("*", "TextureRect", true, false).is_empty(), "Sin retratos en los botones del menú")
	for child in menu.get_children():
		check(not child is TextureRect or child.name == &"Backdrop", "Sin retrato decorativo en raíz: %s" % child.name)
	for dimensions in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.mode = Window.MODE_WINDOWED
		root.size = dimensions
		await create_timer(0.15).timeout
		check(menu.get_viewport_rect().encloses(menu.main_buttons.get_global_rect()), "Inicio visible: %s" % dimensions)
		check(not menu.get_node("RetroTitle").get_global_rect().intersects(menu.main_buttons.get_global_rect()), "Título separado de botones")
	menu.new_button.pressed.emit()
	check(menu.play_page.visible and menu.continue_button.get_parent() == menu.play_page, "Continuar agrupado dentro de Jugar")
	menu.get_node("Center/Play/Back").pressed.emit()
	menu.get_node("Home/Panel/Buttons/Versus").pressed.emit()
	menu.get_node("Center/Multiplayer/Setup").pressed.emit()
	check(menu.get_node("Center/DuelSetup").visible, "Configuración de combate agrupada")
	menu.get_node("Center/DuelSetup/Back").pressed.emit()
	check(menu.get_node("Center/Multiplayer/Setup").has_focus(), "Volver restaura foco de configuración")
	menu.get_node("Center/Multiplayer/Coop").pressed.emit()
	check(menu.get_node("Center/CoopSetup").visible and menu.local_count.item_count == 3, "Cooperativo conserva 2 a 4 jugadores")
	menu.get_node("Center/CoopSetup/Back").pressed.emit()
	menu.get_node("Center/Multiplayer/Back").pressed.emit()
	check(menu.main_page.visible and menu.get_node("Home/Panel/Buttons/Versus").has_focus(), "Regreso al menú principal")
	campaign.duel_team_mode = false
	campaign.duel_training = false
	campaign.duel_devices.assign([-1, -1])
	campaign.duel_stage = 0
	var contestants: Array[int] = [4, 5]
	campaign.start_duel(contestants, 120)
	await scene_changed
	await create_timer(1.4).timeout
	var arena = current_scene
	var attacker = arena.crew[0]
	var defender = arena.crew[1]
	attacker.controls.remote = true
	defender.controls.remote = true
	attacker.global_position = Vector2(600, 420)
	defender.global_position = Vector2(900, 420)
	await physics_frame
	await physics_frame
	attacker.facing = 1.0
	attacker.controls.aim = 0.0
	attacker.combo_step = 1
	attacker.combo_left = 0.5
	attacker._melee()
	await create_timer(0.13).timeout
	check(attacker.combo_step == 0 and attacker.combo_left == 0.0, "Ataque fallido interrumpe combo")
	await create_timer(0.45).timeout
	attacker.global_position = Vector2(600, 420)
	defender.global_position = Vector2(630, 420)
	await physics_frame
	await physics_frame
	attacker.facing = 1.0
	defender.damage_cooldown = 0.0
	defender.shield_left = 0.0
	defender.dodge_guard_left = 0.0
	defender.guarding = false
	attacker._melee()
	await create_timer(0.13).timeout
	check(attacker.combo_step == 1 and attacker.combo_left > 0.0, "Impacto válido inicia combo")
	defender.health = 3
	defender.damage_cooldown = 0.0
	defender.shield_left = 0.0
	defender.guarding = true
	defender.guard_left = 0.0
	defender.combat_energy = 0.1
	defender.facing = -1.0
	check(not defender.apply_rival_hit(0, 1), "Guardia bloquea último golpe")
	check(not defender.guarding and defender.combat_energy == 0.0, "Guardia agotada se desactiva")
	check(defender.apply_rival_hit(0, 1), "Golpe posterior entra sin energía de guardia")
	print("R3_FAILS %d" % failures)
	quit(int(failures > 0))

