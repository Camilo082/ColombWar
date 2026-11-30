extends AcceptDialog

var readings: Label


func _ready() -> void:
	title = "DIAGNÓSTICO DE MANDOS"
	ok_button_text = "Cerrar"
	exclusive = true
	unresizable = false
	readings = Label.new()
	readings.custom_minimum_size = Vector2(440, 140)
	readings.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(readings)
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)
	refresh()
	popup_centered()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var lines := PackedStringArray()
	lines.append("Mueve un stick o pulsa un botón para comprobar la entrada.")
	for device in Input.get_connected_joypads():
		var buttons := PackedStringArray()
		for button in range(JOY_BUTTON_MAX):
			if Input.is_joy_button_pressed(device, button):
				buttons.append(str(button))
		var stick := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		lines.append("%d · %s · X %.2f Y %.2f · [%s]" % [device + 1, Input.get_joy_name(device), stick.x, stick.y, ", ".join(buttons)])
	if lines.size() == 1:
		lines.append("No se detectan mandos. Conecta uno por USB o Bluetooth.")
	readings.text = "\n".join(lines)
