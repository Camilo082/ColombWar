extends SceneTree
## Godot --script res://tests/RevisionMenuFlow.gd -- 960 540 0

const Art := preload("res://scripts/DuelMasterArt.gd")
const Roster := preload("res://scripts/Roster.gd")
var failures := 0
var resolution: Vector2i

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", description])
	failures += int(not ok)

func click(control: Control, offset := Vector2.ZERO) -> void:
	var event := InputEventMouseButton.new()
	event.position = control.get_global_rect().get_center() + offset
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	resolution = Vector2i(int(args[0]), int(args[1]))
	root.mode = Window.MODE_WINDOWED
	root.size = resolution
	await create_timer(0.1).timeout
	check(root.size == resolution, "Ventana real %s" % str(root.size))
	var official_ids := Roster.PROFILES.keys()
	for lead in range(int(args[2]), mini(int(args[2]) + 2, official_ids.size())):
		var campaign = root.get_node("Campaign")
		campaign.duel_profiles.clear()
		campaign.duel_count = 2
		campaign.duel_round_target = 2
		campaign.duel_stage = lead % 3
		change_scene_to_file("res://scenes/MainMenu.tscn")
		await scene_changed
		await create_timer(0.42).timeout
		await click(current_scene.get_node("Home/Panel/Buttons/Versus"))
		await create_timer(0.18).timeout
		await click(current_scene.get_node("Center/Multiplayer/Duel"))
		await create_timer(0.18).timeout
		if not current_scene.scene_file_path.ends_with("CharacterSelect.tscn"):
			check(false, "El selector abrió desde el menú")
			break
		var selector = current_scene
		check(selector.cards.size() == 5, "Cinco fichas oficiales")
		verify_bounds(selector, "todos contra todos")
		selector.duel_mode.select(1)
		selector.duel_mode.item_selected.emit(1)
		await create_timer(0.12).timeout
		verify_bounds(selector, "equipos")
		await capture("equipos-%d" % lead)
		selector.duel_mode.select(0)
		selector.duel_mode.item_selected.emit(0)
		await create_timer(0.1).timeout
		var count := 2 + lead % 3
		for extra in count - 2:
			var spin: SpinBox = selector.duel_players
			await click(spin, Vector2(spin.size.x * 0.5 - 7, -8))
		var rounds: SpinBox = selector.duel_rounds
		await click(rounds, Vector2(rounds.size.x * 0.5 - 7, 8))
		check(int(selector.duel_players.value) == count and int(rounds.value) == 1, "Ajustes de %d jugadores y una victoria por clic" % count)
		if int(selector.duel_players.value) != count or int(rounds.value) != 1:
			break
		var chosen: Array[int] = []
		for slot in count:
			var index := (lead + slot) % Roster.PROFILES.size()
			var id: int = official_ids[index]
			var profile = Roster.profile(id)
			await click(selector.cards[index])
			check(selector.selected == index and selector.showcase.sprite_frames == Art.frames_for(id) and selector.showcase.is_playing(),
				"J%d seleccionó %s y cargó SpriteFrames" % [slot + 1, profile.title])
			var master: Texture2D = Roster.master_art(id)
			check(selector.master_showcase.visible == (master != null) and selector.showcase.visible == (master == null),
				"Diseño maestro o sprite jugable según perfil %s" % profile.title)
			if slot == 0:
				await capture("selector-%d" % lead)
			await click(selector.preview_button)
			var preview := &"special" if Art.frames_for(id).has_animation(&"special") else &"shoot"
			check(selector.showcase.animation == preview and selector.showcase.is_playing(), "Previsualización %s (%s)" % [profile.title, preview])
			chosen.append(id)
			await click(selector.confirm_button)
		await create_timer(1.35).timeout
		var arena = current_scene
		if not arena.scene_file_path.ends_with("DuelArena.tscn"):
			check(false, "Entró al combate con %s" % str(chosen))
			break
		check(arena.crew.size() == count and arena.state == arena.State.FIGHT, "Combate activo de %d jugadores" % count)
		check(is_instance_valid(arena.versus_hud) and arena.versus_hud.portraits.size() == count,
			"HUD común tiene un retrato por combatiente")
		for slot in count:
			var member = arena.crew[slot]
			var frames: SpriteFrames = member.sprite.sprite_frames
			check(member.profile_index == chosen[slot] and frames == Art.frames_for(chosen[slot])
				and frames.get_frame_count(&"death") > 0 and frames.get_frame_count(&"run") > 1
				and frames.get_frame_count(&"idle") > 1, "%s tiene reposo, carrera y derrota" % member.profile.title)
			member.controls.remote = true
		var fighter = arena.crew[0]
		fighter.controls.receive(0.0, 0.0, 4, 4)
		await create_timer(0.1).timeout
		check(fighter.ability_left > 0.0 or fighter.firmes_left > 0.0, "Habilidad real de %s por entrada de combate" % fighter.profile.title)
		await capture("combate-%d" % lead)
		var survivor: int = count - 1
		for slot in count - 1:
			var member = arena.crew[slot]
			for hit in 16:
				if member.health <= 0:
					break
				member.apply_rival_hit(survivor, 2)
				await create_timer(0.34).timeout
			check(member.health == 0 and member.sprite.animation == &"death", "Derrota animada de %s" % member.profile.title)
		await create_timer(1.3).timeout
		var retry := find_button(arena.overlay, "REVANCHA")
		check(retry != null, "Resultados muestran revancha")
		if retry == null:
			break
		await click(retry)
		await create_timer(1.35).timeout
		var replay = current_scene
		check(replay != arena and replay.crew.size() == count and replay.crew[0].profile_index == official_ids[lead]
			and replay.crew.all(func(member): return member.health == member.max_health),
			"Revancha desde el botón conserva el elenco y restaura la salud")
	print("REVISION_MENU %d" % failures)
	quit(mini(failures, 1))

func verify_bounds(selector: Control, mode: String) -> void:
	for control in [selector.round_config, selector.carousel, selector.back_button, selector.confirm_button]:
		var bounds: Rect2 = control.get_global_rect()
		check(selector.get_viewport_rect().encloses(bounds), "%s %s %s %s" % [root.size, mode, control.get_class(), bounds])
	check(not selector.round_config.get_global_rect().intersects(selector.stats_panel.get_global_rect()),
		"Opciones y estadísticas sin superposición")
	for nav in [selector.back_button, selector.confirm_button]:
		check(not selector.carousel.get_global_rect().intersects(nav.get_global_rect()), "Carrusel y %s sin superposición" % nav.text)

func find_button(parent: Node, caption: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.text == caption:
			return child
		var found := find_button(child, caption)
		if found:
			return found
	return null

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	if OS.has_environment("REVISION_CAPTURAS"):
		root.get_texture().get_image().save_png(OS.get_environment("REVISION_CAPTURAS").path_join("%d-%s.png" % [resolution.x, label]))
