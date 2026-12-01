extends Control

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	failures += int(not condition)


func _run() -> void:
	var original_path := Campaign.save_path
	var test_path := "user://mercado-prueba-%s.cfg" % OS.get_process_id()
	Campaign.save_path = test_path
	Campaign.load_progress()
	Campaign.total_points = 40000
	Campaign.spent = 0
	Campaign.inventory = {"life": 9}
	Campaign.best_score = 18230
	Campaign.achievements = {"Ruta completa": true}
	Campaign.records = {1: 6145}
	var launcher := Button.new()
	launcher.text = "Abrir Mercado"
	add_child(launcher)
	launcher.grab_focus()
	Campaign.open_market(self)
	var market = Campaign.market
	await get_tree().process_frame
	_check(market.get("grid") is GridContainer and market.get("scroll") is ScrollContainer, "Cuadrícula de tarjetas y desplazamiento")
	if failures == 0:
		await _exercise(market)
		market._show_page("Armas")
		_check(market._weapon_stats(0).contains("Alcance 374 px")
			and market._weapon_stats(7).contains("Alcance 218 px"),
			"La ficha compara el alcance del rifle y la pistola")
		var cryo: String = market._weapon_stats(12)
		_check(cryo.contains("Daño 0.40") and cryo.contains("Ralentiza 2 s"),
			"El efecto especial conserva visible el daño base")
		var all_count: int = market.weapon_cards.size()
		_check(not market.weapon_cards.has(14) and not market.weapon_cards.has(3), "El catálogo activo oculta armas retiradas")
		await _capture("armeria-r8")
		market.arsenal_filter.pressed.emit()
		_check(market.weapon_cards.size() < all_count and market.weapon_cards.has(7), "Filtro de principales")
		market.arsenal_filter.pressed.emit()
		_check(not market.weapon_cards.has(7) and market.weapon_cards.has(13), "Filtro de secundarias")
		market.arsenal_filter.pressed.emit()
		_check(market.weapon_cards.keys().all(market._owns_weapon), "Filtro de armas adquiridas")
		market.arsenal_filter.pressed.emit()
		_check(market.weapon_cards.keys().all(market._is_equipped), "Filtro de armas equipadas")
		Campaign.total_points = 40000
		Campaign.spent = 0
		Campaign.unlocked_level = 5
		market.arsenal_filter.pressed.emit()
		_check(market.filter_index == 5, "Categoría de armas blancas")
		market.purchase_at = -500
		market._change_blade("sable")
		market.purchase_at = -500
		market._change_blade("sable")
		Campaign.load_progress()
		_check(Campaign.owns_blade("sable") and Campaign.equipped_blade == "sable", "Compra, equipo y persistencia del sable")
		market.arsenal_filter.pressed.emit()
		market.purchase_at = -500
		_check(Campaign.buy_secondary(14), "Simula una compra de Tricolor anterior a R13")
		market.filter_index = 3
		market._show_page("Armas")
		_check(market.weapon_cards.has(14) and not market.weapon_cards[14].button.disabled, "El equipo anterior sigue disponible entre las compras")
		market.purchase_at = -500
		market.weapon_cards[14].button.pressed.emit()
		_check(Campaign.equipped_secondary_index() == 14, "Equipa Tricolor en la ranura secundaria")
		Campaign.load_progress()
		_check(Campaign.equipped_secondary_index() == 14, "Conserva la secundaria equipada al recargar progreso")
		market.filter_index = 0
		market._show_page("Armas")
		market.purchase_at = -500
		market.weapon_cards[18].button.pressed.emit()
		_check(Campaign.owns_primary(18), "Adquiere el lanzador activo en la armería")
		market.purchase_at = -500
		market.weapon_cards[18].button.pressed.emit()
		_check(Campaign.equipped_primary_index() == 18 and Campaign.equipped_secondary_index() == 14, "Las ranuras mantienen sus armas por separado")
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	market._input(back)
	await get_tree().process_frame
	_check(not get_tree().paused, "El mercado restablece la pausa anterior")
	_check(launcher.has_focus(), "Volver con B simulado restaura el foco previo")
	Campaign.save_path = original_path
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(test_path + suffix)
	print("MERCADO ", failures)
	get_tree().quit(int(failures > 0))


func _exercise(market) -> void:
	var scroll: ScrollContainer = market.scroll
	var grid: GridContainer = market.grid
	for dimensions in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(2560, 1080)]:
		get_window().size = dimensions
		await get_tree().create_timer(0.17).timeout
		_check(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
			and grid.size.x <= scroll.size.x and grid.get_child_count() == 4
			and get_viewport_rect().encloses(market.return_button.get_global_rect()), "Tarjetas y navegación a %s" % str(dimensions))
		_check(grid.size.y <= scroll.size.y, "Las cuatro tarjetas se muestran completas a %s" % str(dimensions))
	get_window().size = Vector2i(1280, 720)
	await get_tree().create_timer(0.17).timeout
	_check(market.buy_buttons["life"].disabled, "Bloquea productos al máximo")
	market.buy_buttons["health"].grab_focus()
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	market._input(confirm)
	market._input(confirm)
	_check(Campaign.rank("health") == 1 and Campaign.price("health") == 113
		and Campaign.credits() == 325 and market.buy_buttons["health"].has_focus(), "Una compra descuenta el precio y conserva el foco")
	_check(market.balance.text.contains("325") and market.notice.text.contains("Salud máxima"), "Saldo y confirmación inmediatos")
	if DisplayServer.get_name() != "headless":
		_check(Sound.last_play.has(&"ui_market_coin"), "La compra dispara la moneda de interfaz")
	var saved := ConfigFile.new()
	_check(saved.load(Campaign.save_path) == OK and saved.get_value("market", "spent", 0) == 75, "Compra persistida en archivo aislado")
	await _capture("mercado-ux")
	market.purchase_at = -500
	Campaign.spent = 400
	market._show_page("Mercado")
	_check(market.buy_buttons["ammo"].disabled, "Bloquea compra sin saldo")
	market._buy("ammo")
	_check(Campaign.rank("ammo") == 0 and market.notice.text.contains("créditos"), "Aviso de saldo insuficiente sin cargo")
	market.tabs["Inventario"].grab_focus()
	market._input(confirm)
	_check(grid.get_child_count() == 4 and _has_only_tab(market, "Inventario"), "Inventario conserva las cuatro fichas y la pestaña activa")
	await _capture("inventario-ux")
	market.tabs["Estadísticas"].grab_focus()
	market._input(confirm)
	_check(grid.get_child_count() >= 4 and _has_only_tab(market, "Estadísticas"), "Estadísticas incluye récords y logros y marca una sola pestaña")
	await _capture("estadisticas-ux")


func _has_only_tab(market, selected: String) -> bool:
	for name in market.tabs:
		if market.tabs[name].button_pressed != (name == selected):
			return false
	return true


func _capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.17).timeout
		await RenderingServer.frame_post_draw
		_check(get_viewport().get_texture().get_image().save_png("res://.prototype-verification/%s.png" % name) == OK,
			"Captura %s" % name)
