extends Node

const ENEMY := preload("res://scripts/Enemy.gd")
const FLYING := preload("res://scripts/FlyingEnemy.gd")
const SHOOTER := preload("res://scripts/ShooterEnemy.gd")

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> void:
	print(("PASS " if condition else "FAIL ") + caption)
	failures += int(not condition)


func _run() -> void:
	Campaign.save_path = "res://.prototype-verification/renovacion-8/b3-fixture-%d.cfg" % OS.get_process_id()
	Campaign.load_progress()
	get_window().size = Vector2i(960, 540)
	var menu := preload("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	_check(menu.has_node("Center/Difficulty"), "Historia ofrece una pantalla de dificultad dedicada")
	await _ui(menu)
	menu.queue_free()
	await get_tree().process_frame
	for index in Campaign.LEVELS.size():
		await _check_encounter(index)
	if Sound.fade and Sound.fade.is_valid():
		Sound.fade.kill()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await get_tree().create_timer(0.2).timeout
	print("DIFICULTAD_B3 ", failures)
	get_tree().quit(int(failures > 0))


func _ui(menu: Control) -> void:
	menu.get_node("Home/Panel/Buttons/New").pressed.emit()
	menu.get_node("Center/Play/History").pressed.emit()
	var button: Button = menu.get_node("Center/History/Difficulty")
	button.pressed.emit()
	var panel = menu.get_node("Center/Difficulty")
	await get_tree().process_frame
	_check(panel.tabs[0].has_focus(), "El selector enfoca el modo guardado")
	var right := InputEventJoypadButton.new()
	right.button_index = JOY_BUTTON_DPAD_RIGHT
	right.pressed = true
	get_viewport().push_input(right, true)
	_check(panel.selected == 1 and Campaign.difficulty == 0, "El mando permite previsualizar sin guardar")
	panel.tabs[2].grab_focus()
	await _capture("b3-dificultad")
	_check(menu.get_viewport_rect().encloses(panel.get_global_rect()), "La ficha cabe a 960×540")
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MAXIMIZED
		await _capture("b3-dificultad-maximizada")
		_check(menu.get_viewport_rect().encloses(panel.get_global_rect()), "La ficha cabe maximizada")
		get_window().mode = Window.MODE_WINDOWED
		await get_tree().process_frame
	panel.back_button.pressed.emit()
	_check(Campaign.difficulty == 0 and button.has_focus(), "Volver descarta la vista previa y recupera el foco")
	button.pressed.emit()
	panel.tabs[2].grab_focus()
	_check(DirAccess.make_dir_absolute(Campaign.save_path + ".tmp") == OK, "Impedir una escritura de prueba")
	panel.apply_button.pressed.emit()
	_check(Campaign.difficulty == 0 and panel.get_node("%Notice").visible, "Una escritura fallida conserva el modo anterior")
	_check(DirAccess.remove_absolute(Campaign.save_path + ".tmp") == OK, "Retirar el bloqueo de escritura")
	panel.apply_button.pressed.emit()
	_check(button.has_focus() and button.text.contains("Arcade extremo"), "Aplicar refresca Historia y devuelve el foco")
	Campaign.load_progress()
	_check(Campaign.difficulty == 2, "La dificultad aplicada se recupera del guardado")


func _check_encounter(index: int) -> void:
	var scene := load(Campaign.LEVELS[index]) as PackedScene
	var counts: Array[int] = []
	var maximum_health: Array[int] = []
	for tier in 3:
		Campaign.difficulty = tier
		var stage = scene.instantiate()
		add_child(stage)
		if index == 0:
			var guard: SHOOTER = stage.get_node("ShooterEnemy")
			_check(guard.difficulty_tier == tier, "El tirador del Congreso recibe la dificultad")
			stage.queue_free()
			await get_tree().process_frame
			continue
		var boss = stage.get_node("Boss")
		boss.set_physics_process(false)
		boss.player = stage.player
		boss.entry_shown = true
		stage.player.global_position = boss.global_position + Vector2(-230, 0)
		boss.phase = boss.phase_count
		counts.append(boss._attack_cycle().size())
		maximum_health.append(boss.max_health)
		if tier == 2:
			var cycle: Array[int] = boss._attack_cycle()
			boss.strikes.assign(cycle)
			boss.get_node("HealthBar").show()
			boss._warn_next_strike()
			_check(boss.attack_timer >= 0.45 and (boss.warning.visible or boss.attack == boss.Attack.WARNING),
				"Nivel %d conserva la preparación del jefe" % (index + 1))
			if index == 1:
				_check(boss.mark.visible and boss.mark.z_index > 0, "La franja del Capataz se dibuja delante del suelo")
				var charger: ENEMY
				for child in stage.get_children():
					if child is ENEMY and child.charge_attack:
						charger = child
						break
				_check(charger != null, "La Estación incluye una embestida")
				if charger:
					charger.charge_state = charger.Charge.WINDUP
					charger.charge_timer = 0.0
					charger.detected_player = stage.player
					charger._update_charge(0.01)
					_check(charger.charge_timer > 0.40, "La embestida de la Estación cubre más distancia")
				await _capture("b3-aviso-capataz")
				boss._physics_process(boss.attack_timer + 0.01)
				_check(boss.attack == boss.Attack.FIRING, "El Capataz ejecuta el primer ataque de la cadena")
				boss._physics_process(boss.attack_timer + 0.01)
				_check(boss.attack == boss.Attack.WARNING and boss.warning.visible,
					"El remache adicional recibe su aviso propio antes de disparar")
			elif index == 2:
				for child in stage.get_children():
					if child is FLYING:
						child.windup_left = 0.20
						child.origin = child.global_position + Vector2(10, 0)
						stage.player.global_position = child.global_position + Vector2(100, 0)
						var hovering: Vector2 = child.global_position
						child._physics_process(0.016)
						_check(child.global_position.is_equal_approx(hovering), "El dron de Faroles se estabiliza al apuntar")
						break
			elif index == 3:
				_check(boss.attack_spacing >= 0.30 and is_equal_approx(boss.warning_scale, 1.0),
					"El Túnel separa alertas y mantiene el tiempo de lectura")
			elif index == 4:
				_check(boss.attack_timer >= 0.85 and boss.recovery_scale < 0.90,
					"El Caribe acorta las pausas sin recortar el aviso del Megáfono Supremo")
		stage.queue_free()
		await get_tree().process_frame
	if index == 0:
		return
	_check(counts[1] == counts[0] + 1 and counts[2] == counts[0] + 1
		and maximum_health[0] == maximum_health[1] and maximum_health[1] == maximum_health[2],
		"Nivel %d añade un ataque a los modos altos sin aumentar la salud" % (index + 1))


func _capture(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.28).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/%s.png" % name)
