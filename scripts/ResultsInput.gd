extends CanvasLayer


func _input(event: InputEvent) -> void:
	var button := event as InputEventJoypadButton
	if not visible or button == null or not button.pressed or button.button_index != JOY_BUTTON_A:
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null and focused.get_parent() == self and not focused.disabled:
		get_viewport().set_input_as_handled()
		focused.pressed.emit()
