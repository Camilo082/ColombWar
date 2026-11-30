extends SceneTree

const ROSTER := preload("res://scripts/Roster.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)

func run() -> void:
	check(ROSTER.PROFILES.keys() == [0, 1, 2, 4, 5], "Cinco IDs oficiales sin renumerar")
	var names: Array[String] = []
	for id in ROSTER.PROFILES.keys():
		names.append(ROSTER.profile(id).title)
		check(ROSTER.master_art(id) != null and ROSTER.profile(id).frames.has_animation(&"run"), "Arte y carrera: %s" % ROSTER.profile(id).title)
	check(names == ["Abelardo", "Petro", "Uribe", "Duque", "Cepeda"], "Elenco oficial")
	check(ROSTER.playable_id(3) == 0 and ROSTER.playable_id(99) == 0, "Guardados antiguos y entradas inválidas")
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await scene_changed
	await process_frame
	var menu := current_scene
	for resolution in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
		root.mode = Window.MODE_WINDOWED
		root.size = resolution
		await create_timer(0.18).timeout
		for button in menu.get_node("Home/Panel/Buttons").get_children():
			if button is Button:
				check(root.get_visible_rect().encloses(button.get_global_rect()), "Botón dentro de pantalla: %s %s" % [resolution, button.name])
	if OS.has_environment("REVISION_CAPTURAS") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("REVISION_CAPTURAS").path_join("Menu-R2.png"))
	menu.get_node("Home/Panel/Buttons/Versus").pressed.emit()
	await process_frame
	check(menu.get_node("Center/Multiplayer").visible, "Versus abre el menú competitivo")
	var campaign = root.get_node("Campaign")
	campaign.duel_profiles.clear()
	menu.get_node("Center/Multiplayer/Duel").pressed.emit()
	await scene_changed
	await process_frame
	var selector = current_scene
	check(selector.cards.size() == 5, "Selector con cinco fichas")
	for index in range(5):
		selector._select(index)
		await process_frame
		check(selector.master_showcase.texture == ROSTER.master_art(ROSTER.PROFILES.keys()[index]), "Correspondencia ficha / diseño %d" % index)
	print("R2_FAILS %d" % failures)
	quit(int(failures > 0))

