extends Control

const Run := preload("res://scenes/RunMenu.tscn")
const Goal := preload("res://scenes/LevelGoal.tscn")
const Bindings := preload("res://scenes/InputOptions.tscn")

var failures := 0
var restarts := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	failures += int(not condition)


func _run() -> void:
	get_window().size = Vector2i(960, 540)
	var pause_menu := Run.instantiate()
	add_child(pause_menu)
	pause_menu.restart_requested.connect(func() -> void: restarts += 1)
	pause_menu.toggle_pause()
	await get_tree().process_frame
	_check(get_tree().paused and pause_menu.primary_button is ArcadeButton
		and pause_menu.primary_button.has_focus(), "Pausa abre con foco y tema")
	await _capture("pausa-ux")
	var display_button: ArcadeButton = pause_menu.get_node("Screen/Panel/Content/Display")
	display_button.grab_focus()
	display_button.pressed.emit()
	var display = DisplayPreferences.panel
	await get_tree().create_timer(0.20).timeout
	_check(display.apply_button is ArcadeButton and display.choices.mode.has_focus()
		and get_viewport_rect().encloses(display.status.get_parent().get_global_rect()), "Pantalla y gráficos encuadrada a 960×540")
	display._apply()
	await get_tree().process_frame
	_check(display.countdown and display.apply_button.has_focus()
		and display.apply_button.text == "CONSERVAR" and display.back.text == "RESTAURAR", "Diálogo de confirmación conserva foco y acciones")
	await _capture("confirmacion-pantalla-ux")
	display.back.pressed.emit()
	_check(not display.countdown, "Restaurar cancela la vista previa")
	display.back.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(display_button.has_focus(), "La ventana de pantalla devuelve el foco a Pausa")
	pause_menu.primary_button.pressed.emit()
	_check(not get_tree().paused, "Continuar reanuda")
	pause_menu.show_defeat()
	await get_tree().process_frame
	_check(pause_menu.primary_button.symbol == ArcadeButton.Symbol.RETRY
		and pause_menu.primary_button.has_focus(), "Game Over cambia el icono y el foco")
	pause_menu.primary_button.pressed.emit()
	_check(restarts == 1, "Game Over emite un reinicio")
	pause_menu.queue_free()
	get_tree().paused = false
	await get_tree().process_frame

	var options := Bindings.instantiate()
	add_child(options)
	await get_tree().create_timer(0.18).timeout
	var move_left: Button = options.buttons[&"move_left"][0]
	_check(move_left is ArcadeButton and move_left.has_focus() and move_left.text.contains("Izquierda"),
		"Controles conserva el nombre, la tecla y el foco")
	_check(get_viewport_rect().encloses(move_left.get_parent().get_parent().get_global_rect()), "Controles encuadrados a 960×540")
	move_left.pressed.emit()
	_check(options.pending == &"move_left" and options.status.text.contains("Escape"), "Asignación conserva su modo de escucha")
	options.queue_free()
	await get_tree().process_frame

	var goal := Goal.instantiate()
	add_child(goal)
	goal.show_results(1, 8000, 14)
	goal.show_statistics(117.0, 35, 20, true)
	goal.finish()
	await get_tree().create_timer(0.18).timeout
	var next: Button = goal.get_node("Overlay/NextButton")
	var menu: Button = goal.get_node("Overlay/MenuButton")
	var retry: Button = goal.get_node("Overlay/RestartButton")
	_check(next is ArcadeButton and menu is ArcadeButton and retry is ArcadeButton and next.has_focus(),
		"Victoria aplica el tema a las acciones y enfoca Siguiente")
	for button in [next, menu, retry]:
		var font: Font = button.get_theme_font("font")
		var pixels: int = button.get_theme_font_size("font_size")
		var caption := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels)
		var box: StyleBox = button.get_theme_stylebox("normal")
		_check(caption.x + box.get_minimum_size().x + button.icon.get_width() + button.get_theme_constant("h_separation") <= button.size.x,
			"Victoria muestra completo «%s»" % button.text)
	await _capture("victoria-ux")
	goal.queue_free()
	await get_tree().process_frame
	print("INTERFACES ", failures)
	get_tree().quit(int(failures > 0))


func _capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.18).timeout
		await RenderingServer.frame_post_draw
		_check(get_viewport().get_texture().get_image().save_png("res://.prototype-verification/%s.png" % name) == OK,
			"Captura %s" % name)
