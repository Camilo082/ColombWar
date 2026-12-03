extends Control

const TOUCH := preload("res://scripts/MobileControls.gd")
var preview
var frame: AspectRatioContainer
var selector: OptionButton
var scale_slider: HSlider
var opacity_slider: HSlider
var visible_toggle: CheckButton
var status: Label
var selected := -1


func _ready() -> void:
	theme = load("res://assets/ui/arcade/ArcadeTheme.tres")
	var bg := ColorRect.new()
	bg.color = Color("#25202c")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 5)
	var heading := Label.new()
	heading.text = "Personalizar controles táctiles · arrastra los botones"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var toolbar := HBoxContainer.new()
	box.add_child(toolbar)
	selector = OptionButton.new()
	for name_text in TOUCH.NAMES:
		selector.add_item(name_text)
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(selector)
	selector.item_selected.connect(func(index: int): _select(index - 1))
	var size_label := Label.new()
	size_label.text = "Tamaño"
	toolbar.add_child(size_label)
	scale_slider = HSlider.new()
	scale_slider.min_value = 0.65
	scale_slider.max_value = 1.65
	scale_slider.step = 0.05
	scale_slider.custom_minimum_size.x = 90
	toolbar.add_child(scale_slider)
	scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_slider.value_changed.connect(func(value: float):
		preview.set_control_value(selected, "scale", value)
		_validate_preview())
	visible_toggle = CheckButton.new()
	visible_toggle.text = "Visible"
	toolbar.add_child(visible_toggle)
	visible_toggle.toggled.connect(func(value: bool):
		preview.set_control_value(selected, "visible", value)
		_validate_preview())
	var appearance := HBoxContainer.new()
	box.add_child(appearance)
	var opacity_label := Label.new()
	opacity_label.text = "Opacidad"
	appearance.add_child(opacity_label)
	opacity_slider = HSlider.new()
	opacity_slider.min_value = 0.25
	opacity_slider.max_value = 1.0
	opacity_slider.step = 0.05
	opacity_slider.custom_minimum_size.x = 90
	appearance.add_child(opacity_slider)
	opacity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opacity_slider.value_changed.connect(func(value: float):
		preview.set_control_value(selected, "opacity", value))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	_button(actions, "Guardar", _save)
	_button(actions, "Restaurar diseño", _reset)
	_button(actions, "Cancelar", _back)
	status = Label.new()
	status.text = "Arrastra, cambia tamaño u oculta. Guarda al terminar."
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	preview = TOUCH.new()
	preview.editing = true
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame = AspectRatioContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(frame)
	frame.add_child(preview)
	resized.connect(_resize_preview)
	_resize_preview()
	preview.selected_control.connect(_select)
	preview.control_moved.connect(_validate_preview)
	preview.resized.connect(_validate_preview)
	_select(-1)


func _button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 36
	parent.add_child(button)
	button.pressed.connect(action)


func _select(index: int) -> void:
	selected = index
	selector.select(index + 1)
	preview.selected_index = index
	scale_slider.set_value_no_signal(float(preview._entry(index).get("scale", 1.0)))
	visible_toggle.set_pressed_no_signal(preview.is_visible_control(index))
	opacity_slider.set_value_no_signal(preview._opacity(index))
	preview.queue_redraw()


func _resize_preview() -> void:
	var available := get_viewport_rect().size
	if available.y > 0:
		frame.ratio = available.x / available.y
		preview.preview_reference = available
		preview.queue_redraw()


func _reset() -> void:
	preview.layout.clear()
	_select(-1)
	status.text = "Distribución restaurada. Guarda para aplicarla."


func _validate_preview() -> void:
	if is_instance_valid(preview) and preview.size.x > 0 and preview.size.y > 0:
		status.text = "Arrastra los iconos. Los atenuados están ocultos en partida." if preview.layout_valid() else "Hay botones superpuestos. Se activará el más cercano al toque."


func _save() -> void:
	if not preview.save_layout():
		status.text = "No se pudo guardar la distribución."
		return
	_back()


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
