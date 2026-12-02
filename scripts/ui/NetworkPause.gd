extends CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 28
	var shade := ColorRect.new()
	shade.color = Color("#171319d9")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	center.add_child(frame)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 320
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)
	var title := Label.new()
	title.text = "PARTIDA EN RED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	box.add_child(title)
	var note := Label.new()
	note.text = "La partida sigue en los demás dispositivos."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var resume := _button(box, "Continuar", LanSession.close_network_menu)
	if LanSession.is_host() and LanSession.online_bracket == null:
		_button(box, "Finalizar y volver todos a la sala", LanSession.return_network_room)
	_button(box, "Abandonar partida y desconectarme", _confirm.bind(box))
	resume.grab_focus()


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 44
	parent.add_child(button)
	button.pressed.connect(action)
	return button


func _confirm(parent: Control) -> void:
	for child in parent.get_children():
		child.hide()
	var note := Label.new()
	note.text = "¿Salir de la partida? Si alojas la sala, se cerrará para todos."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)
	_button(parent, "Sí, abandonar", LanSession.leave)
	_button(parent, "Cancelar y continuar", LanSession.close_network_menu).grab_focus()


func _input(event: InputEvent) -> void:
	if not event is InputEventJoypadButton or not event.pressed:
		return
	if LanSession.local_device >= 0 and event.device != LanSession.local_device:
		return
	if event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		var current := get_viewport().gui_get_focus_owner() as Control
		if current and is_ancestor_of(current):
			var next := current.find_valid_focus_neighbor(SIDE_TOP if event.button_index == JOY_BUTTON_DPAD_UP else SIDE_BOTTOM)
			if next and is_ancestor_of(next):
				next.grab_focus()
			get_viewport().set_input_as_handled()
	elif event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		LanSession.close_network_menu()
	elif event.button_index == JOY_BUTTON_A:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused and is_ancestor_of(focused) and not focused.disabled:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()
