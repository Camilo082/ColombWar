extends CanvasLayer

const ArcadeStyle := preload("res://scripts/ArcadeMenuStyle.gd")
const Action := preload("res://scripts/ui/ArcadeButton.gd")

var choices: Dictionary = {}
var fields: Array[Control] = []
var resolutions: Array = []
var focus_before: Control
var status: Label
var apply_button: Button
var back: Button
var draft: Dictionary
var countdown := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 25
	focus_before = get_viewport().gui_get_focus_owner()
	var scrim := ColorRect.new()
	scrim.theme = Action.SKIN
	scrim.color = Color("#101c24df")
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	scrim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ArcadeStyle.plaque(Color("#202e2d"), Color("#c79b65")))
	center.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	frame.add_child(body)
	var title := Label.new()
	title.text = "Pantalla y gráficos"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("#f5d591"))
	body.add_child(title)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	body.add_child(columns)
	var left := GridContainer.new()
	left.columns = 2
	left.add_theme_constant_override("v_separation", 7)
	columns.add_child(left)
	var right := GridContainer.new()
	right.columns = 2
	right.add_theme_constant_override("v_separation", 7)
	columns.add_child(right)
	var modes: Array = DisplayPreferences.MODE_NAMES.duplicate()
	if not DisplayPreferences.supports_exclusive():
		modes.pop_back()
	_option(left, "mode", "Ventana", modes)
	resolutions = DisplayPreferences.RESOLUTIONS.duplicate()
	var actual: Dictionary = DisplayPreferences.current_settings()
	if actual.resolution not in resolutions:
		resolutions.append(actual.resolution)
	var sizes: Array = []
	for size in resolutions:
		sizes.append("%d × %d" % [size.x, size.y])
	_option(left, "resolution", "Resolución", sizes)
	_option(left, "integer", "Escala", ["Adaptable", "Píxel entero"])
	_option(left, "vsync", "VSync", ["Desactivada", "Activada"])
	var limits: Array = DisplayPreferences.FPS_LIMITS.map(func(fps: int) -> String: return "Sin límite" if fps == 0 else str(fps))
	_option(left, "fps", "FPS máximos", limits)
	_option(right, "profile", "Perfil", DisplayPreferences.PROFILE_NAMES)
	for pair in [["particles", "Partículas"], ["lights", "Iluminación"], ["shadows", "Sombras"]]:
		_option(right, pair[0], pair[1], ["Bajo", "Medio", "Alto", "Ultra"])
	_option(right, "reduced_flashes", "Destellos", ["Normales", "Reducidos"])
	_option(right, "skip_cinematics", "Cinemáticas", ["Reproducir", "Omitir"])
	status = Label.new()
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", Color("#f5d591"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 37
	body.add_child(status)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	body.add_child(actions)
	back = Action.new()
	back.text = "VOLVER"
	back.set("symbol", Action.Symbol.BACK)
	back.custom_minimum_size = Vector2(156, 38)
	back.pressed.connect(_cancel)
	actions.add_child(back)
	apply_button = Action.new()
	apply_button.text = "APLICAR"
	apply_button.set("symbol", Action.Symbol.CONFIRM)
	apply_button.custom_minimum_size = Vector2(156, 38)
	apply_button.pressed.connect(_apply)
	actions.add_child(apply_button)
	DisplayPreferences.preview_finished.connect(_finished)
	_refresh()
	choices.mode.grab_focus()
	frame.modulate.a = 0.68
	create_tween().tween_property(frame, "modulate:a", 1.0, 0.16)

func _option(parent: Control, key: String, caption: String, names: Array) -> void:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 15)
	parent.add_child(label)
	var choice := OptionButton.new()
	choice.add_theme_font_size_override("font_size", 15)
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in names:
		choice.add_item(item)
	choice.item_selected.connect(_selected.bind(key))
	parent.add_child(choice)
	choices[key] = choice
	fields.append(choice)

func _refresh() -> void:
	draft = DisplayPreferences.current_settings()
	for key in ["mode", "particles", "lights", "shadows", "integer", "vsync", "reduced_flashes", "skip_cinematics"]:
		choices[key].select(int(draft[key]))
	choices.profile.select(DisplayPreferences.profile_index(draft))
	if not draft.resolution in resolutions:
		resolutions.append(draft.resolution)
		choices.resolution.add_item("%d × %d" % [draft.resolution.x, draft.resolution.y])
	choices.resolution.select(resolutions.find(draft.resolution))
	choices.fps.select(DisplayPreferences.FPS_LIMITS.find(draft.fps))
	choices.resolution.disabled = draft.mode != 0
	status.text = "F11 alterna la pantalla completa. Los modos de pantalla completa usan el tamaño del monitor."

func _selected(index: int, key: String) -> void:
	match key:
		"profile":
			if index < 4:
				for setting in ["particles", "lights", "shadows"]:
					draft[setting] = index
					choices[setting].select(index)
		"particles", "lights", "shadows":
			draft[key] = index
			choices.profile.select(DisplayPreferences.profile_index(draft))
		"fps":
			draft.fps = DisplayPreferences.FPS_LIMITS[index]
		"resolution":
			draft.resolution = resolutions[index]
		"mode":
			draft.mode = index
			choices.resolution.disabled = index != 0
		_:
			draft[key] = bool(index)

func _apply() -> void:
	if countdown:
		DisplayPreferences.confirm()
		return
	countdown = true
	for control in fields:
		control.disabled = true
	back.text = "RESTAURAR"
	apply_button.text = "CONSERVAR"
	DisplayPreferences.begin_preview(draft)
	apply_button.grab_focus()

func _finished(kept: bool) -> void:
	countdown = false
	for control in fields:
		control.disabled = false
	back.text = "VOLVER"
	apply_button.text = "APLICAR"
	_refresh()
	status.text = "Preferencias guardadas." if kept else "Se restauró la configuración anterior."
	back.grab_focus()

func _cancel() -> void:
	if countdown:
		DisplayPreferences.revert()
	else:
		queue_free()

func _input(event: InputEvent) -> void:
	var joy := event as InputEventJoypadButton
	if event.is_action_pressed("ui_cancel") or (joy and joy.pressed and joy.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_cancel()
	elif joy and joy.pressed and joy.button_index == JOY_BUTTON_A:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused and not focused.disabled and is_ancestor_of(focused):
			get_viewport().set_input_as_handled()
			if focused is OptionButton:
				focused.show_popup()
			else:
				focused.pressed.emit()

func _process(_delta: float) -> void:
	if countdown:
		status.text = "¿Conservar estos cambios? Se restaurarán en %d s." % ceili(DisplayPreferences.preview_timer.time_left)

func _exit_tree() -> void:
	if DisplayPreferences.preview_finished.is_connected(_finished):
		DisplayPreferences.preview_finished.disconnect(_finished)
	if countdown:
		DisplayPreferences.revert()
	if is_instance_valid(focus_before) and focus_before.is_visible_in_tree():
		focus_before.grab_focus.call_deferred()
