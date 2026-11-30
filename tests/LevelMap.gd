extends Node

var failures := 0

func _ready() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func run() -> void:
	var tree := get_tree()
	var menu = preload("res://scenes/MainMenu.tscn").instantiate()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(menu)
	Campaign.unlocked_level = 3
	Campaign.requested_level = 3
	Campaign.campaign_cleared = false
	menu._on_select_pressed()
	var map = menu.level_page
	await tree.process_frame
	check(map.play is ArcadeButton and map.market is ArcadeButton and map.back is ArcadeButton,
		"Acciones del mapa con botones arcade")
	check(map.markers.size() == Campaign.LEVELS.size() and map._status(1) == "Completado"
		and map._status(2) == "Disponible" and map._status(3) == "Bloqueado","Estados de progreso")
	for index in map.markers.size():
		map.markers[index].grab_focus()
		check(map.selected == index and map.title.text.contains(map.TITLES[index]) and map.preview.texture == map.ART[index]
			and map.objective.text == map.OBJECTIVES[index] and map.play.disabled == (index >= 3),"Ficha y acceso de nivel %d" % (index+1))
	var land: Image = map.LANDSCAPE.get_image()
	for stop: Vector2 in map.STOPS:
		var pixel := Vector2i((Vector2(stop.x+80.2,12.95-stop.y)*15.0).round())
		check(is_equal_approx(land.get_pixelv(pixel).a,1.0),"Ancla en tierra %s" % str(stop))
	map.markers[2].grab_focus()
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	get_viewport().push_input(down)
	await tree.process_frame
	check(map.selected == 3 and map.markers[3].has_focus(),"Flecha abajo mueve el foco")
	map.market.grab_focus()
	var up := InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	get_viewport().push_input(up)
	await tree.process_frame
	check(map.markers[3].has_focus(),"Flecha arriba vuelve al nivel bloqueado seleccionado")
	var pin: Vector2 = map._pin(2)
	check(not map.markers[2].get_rect().has_point(pin - Vector2(110,0)),"Zona clicable ajustada a la etiqueta Medayork")
	map.markers[4].grab_focus()
	Campaign.difficulty = 2
	map._select(4)
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080)]:
		get_window().size = dims
		await tree.create_timer(0.17).timeout
		var screenspace := get_viewport().get_visible_rect()
		check(screenspace.encloses(map.get_global_rect()) and screenspace.encloses(map.back.get_global_rect())
			and screenspace.encloses(map.status.get_global_rect()),"Paneles con el título y la dificultad más largos en %s" % str(dims))
		var clear_targets := true
		for index in map.markers.size():
			var target: Rect2 = map.markers[index].get_rect()
			var caption: Rect2 = map._caption_rect(index, map._pin(index), map.get_theme_default_font())
			if not Rect2(Vector2.ZERO, map.board.size).encloses(target) or not target.encloses(caption) or not target.has_point(map._pin(index)):
				print("Nodo ",index+1,": ",target," etiqueta ",caption," tablero ",map.board.size)
				clear_targets = false
			for other in range(index):
				if target.intersects(map.markers[other].get_rect()):
					print("Intersección entre nodos ",other+1," y ",index+1,": ", map.markers[other].get_rect(), " / ", target, " mínimos ", map.markers[index].get_minimum_size())
					clear_targets = false
		check(clear_targets, "Nodos y etiquetas clicables sin cruces en %s" % str(dims))
	for index in [0, 1]:
		var caption: Rect2 = map._caption_rect(index, map._pin(index), map.get_theme_default_font())
		var click := InputEventMouseButton.new()
		click.position = map.board.get_global_transform_with_canvas() * caption.get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		get_viewport().push_input(click, true)
		click.pressed = false
		get_viewport().push_input(click, true)
		check(map.selected == index, "Clic sobre etiqueta selecciona el nivel %d" % (index+1))
	map.markers[2].grab_focus()
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MAXIMIZED
		await tree.create_timer(0.24).timeout
		check(get_viewport().get_visible_rect().encloses(map.get_global_rect()),"Mapa maximizado")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/mapa-arcade.png")
	map.market.grab_focus()
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	menu._input(confirm)
	check(is_instance_valid(Campaign.market),"Abrir Mercado con el botón A simulado")
	Campaign.market.close()
	await tree.process_frame
	map.back.pressed.emit()
	check(not map.visible and menu.history_page.visible,"Volver a Historia")
	check(menu.history_page.get_node("Select").has_focus(),"Volver devuelve el foco a Seleccionar nivel")
	Campaign.unlocked_level = Campaign.LEVELS.size()
	menu._on_select_pressed()
	# Allow a real scene change without freeing this harness.
	tree.current_scene = null
	for index in map.markers.size():
		map.markers[index].pressed.emit()
		map.play.pressed.emit()
		await tree.scene_changed
		check(Campaign.requested_level == index+1 and tree.current_scene.scene_file_path.ends_with("CharacterSelect.tscn"),"JUGAR abre nivel %d" % (index+1))
	print("MAPA ",failures)
	tree.quit(int(failures > 0))
