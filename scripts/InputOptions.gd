extends Control

const Action := preload("res://scripts/ui/ArcadeButton.gd")
const ArcadeStyle := preload("res://scripts/ArcadeMenuStyle.gd")
const BACKDROP = preload("res://scripts/MenuBackdrop.gd")
const CAPTIONS := ["Izquierda", "Derecha", "Saltar", "Disparo / Ligero", "Apuntar arriba", "Apuntar abajo", "Cambiar arma", "Habilidad", "Golpe / Fuerte", "Granada / Guardia", "Deslizamiento", "Esquiva"]

var buttons: Dictionary = {}
var pending: StringName = &""
var status: Label


func _ready() -> void:
	theme = Action.SKIN
	var backdrop := BACKDROP.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ArcadeStyle.plaque(Color("#192724f4"), Color("#b98f52")))
	center.add_child(frame)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 540
	panel.add_theme_constant_override("separation", 6)
	frame.add_child(panel)
	var title := Label.new()
	title.text = "Opciones de control"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#f5d591"))
	panel.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	panel.add_child(grid)
	var index := 0
	for action in Campaign.DEFAULT_KEYS:
		var entry := Action.new()
		entry.custom_minimum_size = Vector2(255, 35)
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.add_theme_font_size_override("font_size", 14)
		entry.pressed.connect(_choose.bind(action))
		grid.add_child(entry)
		buttons[action] = [entry, CAPTIONS[index]]
		index += 1
	var aim := CheckButton.new()
	aim.text = "Asistencia de apuntado con mando · campaña"
	aim.add_theme_font_size_override("font_size", 14)
	aim.set_pressed_no_signal(Campaign.aim_assist)
	aim.toggled.connect(Campaign.set_assist)
	panel.add_child(aim)
	var shake := CheckButton.new()
	shake.text = "Sacudida de cámara"
	shake.add_theme_font_size_override("font_size", 14)
	shake.set_pressed_no_signal(Campaign.camera_shake)
	shake.toggled.connect(Campaign.set_camera_shake)
	panel.add_child(shake)
	status = Label.new()
	status.text = "Selecciona una acción para cambiar su tecla."
	status.add_theme_font_override("font", ThemeDB.fallback_font)
	status.add_theme_color_override("font_color", Color("#a1cfb9"))
	panel.add_child(status)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	panel.add_child(actions)
	var reset := Action.new()
	reset.text = "Restaurar teclado"
	reset.symbol = Action.Symbol.RETRY
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(_reset)
	actions.add_child(reset)
	var back := Action.new()
	back.text = "Volver"
	back.symbol = Action.Symbol.BACK
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void: Campaign.return_to_menu(0, {}))
	actions.add_child(back)
	_refresh()
	buttons[&"move_left"][0].grab_focus()
	frame.modulate.a = 0.65
	create_tween().tween_property(frame, "modulate:a", 1.0, 0.16)


func _choose(action: StringName) -> void:
	pending = action
	status.text = "Pulsa una tecla libre. Escape cancela."


func _input(event: InputEvent) -> void:
	var joy := event as InputEventJoypadButton
	if joy and joy.pressed and joy.button_index == JOY_BUTTON_A and pending.is_empty():
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused and not focused.disabled and is_ancestor_of(focused):
			get_viewport().set_input_as_handled()
			if focused is CheckButton:
				focused.button_pressed = not focused.button_pressed
			else:
				focused.pressed.emit()
		return
	var key := event as InputEventKey
	if pending.is_empty() or key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	if key.physical_keycode == KEY_ESCAPE:
		status.text = "Cambio cancelado."
	elif Campaign.set_binding(pending, key.physical_keycode):
		status.text = "Asignación guardada."
		_refresh()
	else:
		status.text = "Tecla reservada o en uso. Prueba otra."
		return
	pending = &""


func _reset() -> void:
	Campaign.reset_bindings()
	pending = &""
	status.text = "Controles restaurados."
	_refresh()


func _refresh() -> void:
	for action in buttons:
		buttons[action][0].text = "%s: %s" % [buttons[action][1], OS.get_keycode_string(Campaign.key_for(action))]
