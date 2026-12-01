extends SceneTree

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r111-interface-%d.cfg" % OS.get_process_id()
	var capture := OS.get_cmdline_user_args().has("capturas") and DisplayServer.get_name() != "headless"
	check(ProjectSettings.get_setting("application/config/name") == "ColombWar", "marca de la aplicación")
	check(OS.get_user_data_dir().replace("\\", "/").ends_with("/Godot/app_userdata/Videojuego Colombia"),
		"directorios de guardado compatibles")
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await scene_changed
	await create_timer(0.50).timeout
	var menu := current_scene
	var play := menu.get_node("Home/Panel/Buttons/New") as Button
	check(menu.get_node("RetroTitle").text == "ColombWar", "marca visible en la portada")
	check(menu.get_node("Backdrop").texture.resource_path.ends_with("/plaza_cine_colombiano.png"), "fondo aprobado")
	check(play.theme_type_variation == &"HomeArcadeButton" and play.has_focus(), "estilo y foco inicial")
	var states := {}
	for state in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var frame := play.get_theme_stylebox(state)
		check(frame is StyleBoxTexture and not states.has(frame), "marco independiente " + state)
		states[frame] = true
	await save_shot("portada", capture)
	play.pressed.emit()
	await create_timer(0.25).timeout
	check(menu.get_node("Center/Play").visible and not menu.get_node("Home").visible, "navegación a modos")
	check(root.gui_get_focus_owner() != null, "foco en la página de modos")
	await save_shot("modos", capture)
	for count in range(1, 5):
		var members := []
		for id in range(count):
			members.append({"profile": id})
		campaign._load_level(1, {"crew": members})
		await scene_changed
		if count == 1:
			await create_timer(0.08).timeout
			await save_shot("entrada-congreso", capture)
		await create_timer(1.75).timeout
		check(current_scene.crew.size() == count, "grupo de %d" % count)
		var hud: CanvasLayer
		for child in current_scene.get_children():
			var script: Script = child.get_script()
			if script != null and script.resource_path == "res://scripts/CrewHUD.gd":
				hud = child
				break
		if count == 1:
			check(hud == null or hud.labels.is_empty(), "HUD individual sin tarjetas duplicadas")
		elif check(hud != null and hud.labels.size() == count, "tarjetas del grupo de %d" % count):
			var bounds: Array[Rect2] = []
			for title in hud.titles:
				var card := title.get_parent().get_parent() as Control
				var rectangle := card.get_global_rect()
				check(root.get_visible_rect().encloses(rectangle), "tarjeta dentro de pantalla")
				for previous in bounds:
					check(not previous.intersects(rectangle), "tarjetas separadas")
				bounds.append(rectangle)
			check(hud.labels[0].text.contains("Energía") and hud.labels[0].text.contains("Vida"), "datos del equipo")
		await save_shot("hud-%d" % count, capture)
		if count == 1:
			var pause_menu := current_scene.get_node("StageHUD/RunMenu")
			pause_menu.toggle_pause()
			await create_timer(0.22).timeout
			check(paused and pause_menu.primary_button.has_focus(), "pausa con foco en continuar")
			await save_shot("pausa", capture)
			pause_menu.primary_button.pressed.emit()
			check(not paused, "continuar reanuda la partida")
			pause_menu.show_defeat()
			await create_timer(0.22).timeout
			check(paused and pause_menu.primary_button.theme_type_variation == &"ArcadeConfirmButton",
				"derrota con estilo y acción de reintento")
			var modal := pause_menu.get_node("Screen/Panel") as Control
			check(absf(modal.get_global_rect().get_center().x - root.get_visible_rect().get_center().x) <= 2.0,
				"la pantalla de derrota queda centrada")
			await save_shot("derrota", capture)
			pause_menu._close()
	print("R111_PRESENTACION_FAILS ", failures)
	quit(int(failures > 0))


func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		printerr("R111 FAIL ", label)
	return ok


func save_shot(label: String, enabled: bool) -> void:
	if enabled:
		await RenderingServer.frame_post_draw
		var args := OS.get_cmdline_user_args()
		var filename := args[args.find("capturas") + 1].path_join(label+".png")
		check(root.get_texture().get_image().save_png(filename) == OK, "captura " + label)
