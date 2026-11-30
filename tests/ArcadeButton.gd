extends Control

const THEME_PATH := "res://assets/ui/arcade/ArcadeTheme.tres"
const BUTTON_PATH := "res://scripts/ui/ArcadeButton.gd"

var failures := 0
var activations := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	failures += int(not condition)


func _run() -> void:
	_check(ResourceLoader.exists(THEME_PATH), "Theme compartido")
	_check(ResourceLoader.exists(BUTTON_PATH), "Componente reutilizable")
	if failures:
		get_tree().quit(1)
		return
	var skin := load(THEME_PATH) as Theme
	var component := load(BUTTON_PATH) as Script
	for state in [&"normal", &"hover", &"focus", &"pressed", &"hover_pressed", &"disabled"]:
		_check(skin.has_stylebox(state, &"Button"), "Estilo nativo %s" % state)
	theme = skin
	var background := ColorRect.new()
	background.color = Color("#122426")
	background.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)
	var title := Label.new()
	title.text = "VIDEOJUEGO COLOMBIA"
	title.add_theme_font_size_override("font_size", 29)
	title.add_theme_color_override("font_color", Color("#ffe1a0"))
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	column.add_child(grid)
	var normal := _sample(grid, component, "NORMAL", "Jugar", 1)
	var hovering := _sample(grid, component, "CURSOR", "Continuar", 2)
	var focused := _sample(grid, component, "FOCO", "Personajes", 3)
	var selected := _sample(grid, component, "SELECCIONADO", "Inventario", 8)
	selected.toggle_mode = true
	selected.set_pressed_no_signal(true)
	var disabled := _sample(grid, component, "DESHABILITADO", "Mercado", 7)
	disabled.disabled = true
	var plain := _sample(grid, null, "THEME NATIVO", "Volver", 0)
	var symbols := HBoxContainer.new()
	symbols.add_theme_constant_override("separation", 11)
	column.add_child(symbols)
	for symbol in [4, 5, 6, 9, 10, 11, 12, 13, 14]:
		var sample := _button(symbols, component, "", symbol)
		sample.size_flags_horizontal = SIZE_EXPAND_FILL
		sample.focus_mode = FOCUS_NONE
	await get_tree().process_frame
	await get_tree().process_frame
	_check(normal.theme == skin and normal.icon != null and hovering.icon != normal.icon, "Tema compartido e iconos independientes")
	_check(plain.get_theme_stylebox("normal") == normal.get_theme_stylebox("normal"), "Theme aplicable a Button nativo")
	_check(selected.get_draw_mode() == Button.DRAW_PRESSED and selected.get_theme_stylebox("pressed") == skin.get_stylebox("pressed", "ArcadeSelectedButton"),
		"Estado seleccionado distinto del hundimiento")
	hovering.pressed.connect(func() -> void: activations += 1)
	disabled.pressed.connect(func() -> void: activations += 1)
	var base_margin := (hovering.icon as AtlasTexture).margin
	focused.grab_focus()
	_move_mouse(hovering.get_global_rect().get_center())
	await get_tree().create_timer(0.20).timeout
	_check(hovering.is_hovered() and hovering.scale.x > 1.02 and hovering.self_modulate.r > 1.0, "Hover con escala y brillo interpolados")
	_check(focused.has_focus() and focused.scale.x > 1.02, "Foco visible y animado")
	(focused.get_parent() as Container).queue_sort()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(focused.has_focus() and focused.scale.x > 1.02, "El foco animado se conserva al reordenar el contenedor")
	_check((hovering.icon as AtlasTexture).margin.position.x > base_margin.position.x and hovering.icon.get_size() == Vector2(16, 16),
		"Icono animado sin alterar su tamaño")
	if DisplayServer.get_name() != "headless":
		await _capture("botones-arcade")
		var captured := get_viewport().get_texture().get_image()
		var ratio := Vector2(captured.get_size()) / get_viewport_rect().size
		var selected_color := captured.get_pixelv(Vector2i((selected.get_global_rect().position + Vector2(47, 21)) * ratio))
		_check(selected_color.g > selected_color.r, "La captura muestra el acabado verde del estado seleccionado")

	_mouse_button(hovering.get_global_rect().get_center(), true)
	await get_tree().create_timer(0.20).timeout
	_check(hovering.get_draw_mode() in [Button.DRAW_PRESSED, Button.DRAW_HOVER_PRESSED]
		and is_equal_approx(hovering.scale.x, 1.0) and (hovering.icon as AtlasTexture).margin.position.y > base_margin.position.y,
		"Hundimiento mientras se mantiene el clic")
	if DisplayServer.get_name() != "headless":
		await _capture("boton-arcade-presionado")
	_mouse_button(hovering.get_global_rect().get_center(), false)
	_check(activations == 1, "Un clic emite una sola confirmación")
	_mouse_button(disabled.get_global_rect().get_center(), true)
	_mouse_button(disabled.get_global_rect().get_center(), false)
	_check(activations == 1, "El botón deshabilitado no confirma")
	hovering.grab_focus()
	_key(KEY_ENTER)
	_check(activations == 2, "Enter usa la activación nativa")
	_key(KEY_TAB)
	_check(focused.has_focus(), "Tab conserva el orden de foco nativo")
	var selected_at := selected.get_global_rect().get_center()
	selected.set_pressed_no_signal(false)
	_mouse_button(selected_at, true)
	_move_mouse(hovering.get_global_rect().get_center())
	_mouse_button(hovering.get_global_rect().get_center(), false)
	_check(not selected.button_pressed and activations == 2, "Soltar fuera cancela una pulsación")
	_move_mouse(selected_at)
	_mouse_button(selected_at, true)
	await get_tree().create_timer(0.20).timeout
	_check(selected.get_theme_stylebox("pressed") == normal.get_theme_stylebox("pressed"), "Un toggle sin confirmar usa el marco hundido")
	_mouse_button(selected.get_global_rect().get_center(), false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(selected.button_pressed and selected.get_theme_stylebox("pressed") == skin.get_stylebox("pressed", "ArcadeSelectedButton"),
		"Al soltar, el toggle adquiere el marco seleccionado")
	if DisplayServer.get_name() != "headless":
		_check(Sound.last_play.has(&"ui_button_select") and Sound.last_play.has(&"ui_button_confirm"),
			"El reproductor recibió selección y confirmación")
	for dimensions in [Vector2i(960, 540), Vector2i(1920, 1080), Vector2i(2560, 1080)]:
		get_window().size = dimensions
		await get_tree().create_timer(0.16).timeout
		_check(get_viewport_rect().encloses(column.get_global_rect()), "Muestra dentro de la ventana a %s" % str(dimensions))
	print("BOTONES ", failures)
	get_tree().quit(int(failures > 0))


func _sample(grid: GridContainer, component: Script, tag: String, caption: String, symbol: int) -> Button:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 6)
	grid.add_child(cell)
	var label := Label.new()
	label.text = tag
	label.add_theme_color_override("font_color", Color("#adcbc0"))
	label.add_theme_font_size_override("font_size", 12)
	cell.add_child(label)
	var button := _button(cell, component, caption, symbol)
	button.custom_minimum_size.x = 216
	return button


func _button(parent: Container, component: Script, caption: String, symbol: int) -> Button:
	var button := Button.new()
	if component:
		button.set_script(component)
		button.set("symbol", symbol)
	button.text = caption
	button.custom_minimum_size.y = 42
	parent.add_child(button)
	return button


func _move_mouse(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	get_viewport().push_input(event, true)


func _mouse_button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	get_viewport().push_input(event, true)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	get_viewport().push_input(event, true)
	event.pressed = false
	get_viewport().push_input(event, true)


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "res://.prototype-verification/%s.png" % name
	_check(get_viewport().get_texture().get_image().save_png(file) == OK, "Captura %s" % name)
