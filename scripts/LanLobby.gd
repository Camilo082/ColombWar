extends Control

const Roster = preload("res://scripts/Roster.gd")
const ArcadeStyle := preload("res://scripts/ArcadeMenuStyle.gd")
const MENU_THEME := preload("res://assets/ui/arcade/ArcadeTheme.tres")

var address: LineEdit
var room_code: LineEdit
var port: SpinBox
var state: Label
var listing: Label
var choice: OptionButton
var map_select: OptionButton
var ready_button: CheckButton
var play_button: ArcadeButton
var versus_button: ArcadeButton
var tournament_button: ArcadeButton
var register_button: ArcadeButton
var bracket_label: Label
var alias_field: LineEdit
var device_select: OptionButton
var rules_select: OptionButton
var custom_rules: Array[CheckBox] = []


func _ready() -> void:
	theme = MENU_THEME
	var scenery := TextureRect.new()
	scenery.texture = preload("res://assets/levels/campaign_art/faroles_panorama.png")
	scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scenery.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	scenery.self_modulate = Color("#51414d")
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scenery.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(scenery)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ArcadeStyle.window_frame(Color("#241c28")))
	center.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(510, 474)
	frame.add_child(scroll)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = minf(490.0, maxf(260.0, get_viewport_rect().size.x - 32.0))
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", 9)
	scroll.add_child(panel)
	var title := Label.new()
	title.text = "Sala de red"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.97, 0.77, 0.52))
	panel.add_child(title)
	var connection := HBoxContainer.new()
	panel.add_child(connection)
	address = LineEdit.new()
	address.placeholder_text = "IP o nombre del anfitrión"
	address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	address.virtual_keyboard_enabled = true
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	connection.add_child(address)
	port = SpinBox.new()
	port.custom_minimum_size.x = 100
	port.min_value = 1024
	port.max_value = 65535
	port.value = 24680
	connection.add_child(port)
	var network_hint := Label.new()
	network_hint.text = "El anfitrión comparte la IP y el puerto UDP indicados en esta sala. 127.0.0.1 solo sirve en el mismo equipo."
	network_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(network_hint)
	room_code = LineEdit.new()
	room_code.placeholder_text = "Código de sala privado (opcional)"
	room_code.secret = true
	room_code.max_length = 64
	panel.add_child(room_code)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	panel.add_child(buttons)
	var host_button := _button(buttons, "Alojar por UDP", ArcadeButton.Symbol.MULTIPLAYER,
		func() -> void: LanSession.host(int(port.value), room_code.text))
	_button(buttons, "Unirse", ArcadeButton.Symbol.PLAY, func() -> void: LanSession.join(address.text, int(port.value), room_code.text))
	state = Label.new()
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(state)
	listing = Label.new()
	listing.custom_minimum_size.y = 78
	panel.add_child(listing)
	bracket_label = Label.new()
	bracket_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(bracket_label)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	panel.add_child(options)
	choice = OptionButton.new()
	for id in Roster.PROFILES:
		choice.add_item(Roster.profile(id).title, id)
	options.add_child(choice)
	choice.item_selected.connect(func(_index: int) -> void: LanSession.set_choice(choice.get_selected_id(), ready_button.button_pressed))
	ready_button = CheckButton.new()
	ready_button.text = "Preparado"
	options.add_child(ready_button)
	ready_button.toggled.connect(func(value: bool) -> void: LanSession.set_choice(choice.get_selected_id(), value))
	map_select = OptionButton.new()
	for level in range(1, Campaign.unlocked_level + 1):
		map_select.add_item("Nivel %d" % level)
	options.add_child(map_select)
	play_button = _button(panel, "Iniciar misión", ArcadeButton.Symbol.PLAY,
		func() -> void: LanSession.start(map_select.selected + 1))
	var arenas := OptionButton.new()
	for title_text in preload("res://scripts/DuelStages.gd").TITLES:
		arenas.add_item(title_text)
	options.add_child(arenas)
	versus_button = _button(panel, "Iniciar multijugador", ArcadeButton.Symbol.MULTIPLAYER,
		func() -> void: LanSession.start_versus(arenas.selected))
	var tournament_panel := VBoxContainer.new()
	tournament_panel.hide()
	_button(panel, "Opciones de torneo ENet", ArcadeButton.Symbol.MULTIPLAYER, func() -> void:
		tournament_panel.visible = not tournament_panel.visible
		if tournament_panel.visible:
			scroll.ensure_control_visible(alias_field))
	panel.add_child(tournament_panel)
	_build_tournament(tournament_panel, arenas)
	_button(panel, "Volver al menú", ArcadeButton.Symbol.BACK, LanSession.leave)
	LanSession.lobby_changed.connect(_refresh)
	_refresh()
	host_button.grab_focus()


func _build_tournament(panel: VBoxContainer, arenas: OptionButton) -> void:
	alias_field = LineEdit.new()
	alias_field.placeholder_text = "Alias obligatorio"
	alias_field.max_length = 22
	panel.add_child(alias_field)
	device_select = OptionButton.new()
	device_select.add_item("Teclado")
	device_select.set_item_metadata(0, -1)
	if OS.has_feature("android"):
		device_select.add_item("Pantalla táctil")
		device_select.set_item_metadata(device_select.item_count - 1, -2)
	for device in Input.get_connected_joypads():
		device_select.add_item("Mando %d" % device)
		device_select.set_item_metadata(device_select.item_count - 1, device)
	for index in device_select.item_count:
		if device_select.get_item_metadata(index) == LanSession.local_device:
			device_select.select(index)
	panel.add_child(device_select)
	register_button = _button(panel, "Registrar alias y confirmar personaje", ArcadeButton.Symbol.PLAY,
		func() -> void: LanSession.register_tournament(alias_field.text,
			device_select.get_selected_metadata(), choice.get_selected_id()))
	alias_field.text_changed.connect(func(_value: String) -> void: _refresh())
	rules_select = OptionButton.new()
	for name_text in ["Combate libre", "Solo armas de fuego", "Solo cuerpo a cuerpo", "Armas y cuerpo a cuerpo sin poderes", "Reglas personalizadas"]:
		rules_select.add_item(name_text)
	panel.add_child(rules_select)
	var custom := HBoxContainer.new()
	panel.add_child(custom)
	for caption in ["Armas", "Cuerpo a cuerpo", "Poderes"]:
		var setting := CheckBox.new()
		setting.text = caption
		setting.button_pressed = true
		custom.add_child(setting)
		custom_rules.append(setting)
		setting.toggled.connect(func(_enabled: bool) -> void: _refresh())
	custom.hide()
	rules_select.item_selected.connect(func(index: int) -> void:
		custom.visible = index == 4
		_refresh())
	var timing := HBoxContainer.new()
	panel.add_child(timing)
	var rounds := _tournament_number(timing, "Victorias", 1, 5, 2)
	var duration := _tournament_number(timing, "Segundos", 30, 300, 90)
	tournament_button = _button(panel, "Iniciar torneo (usa la arena de arriba)", ArcadeButton.Symbol.PLAY,
		func() -> void: LanSession.start_tournament(arenas.selected, int(rounds.value), int(duration.value), _rules()))


func _tournament_number(row: HBoxContainer, caption: String, minimum: int, maximum: int, initial: int) -> SpinBox:
	var label := Label.new()
	label.text = caption
	row.add_child(label)
	var value := SpinBox.new()
	value.min_value = minimum
	value.max_value = maximum
	value.value = initial
	row.add_child(value)
	return value


func _rules() -> Array:
	var preset := [[true, true, true], [true, false, false], [false, true, false], [true, true, false]]
	if rules_select.selected < 4:
		return preset[rules_select.selected]
	return custom_rules.map(func(setting: CheckBox) -> bool: return setting.button_pressed)


func _button(parent: Control, label: String, symbol: ArcadeButton.Symbol, callback: Callable) -> ArcadeButton:
	var button := ArcadeButton.new()
	button.text = label
	button.symbol = symbol
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _refresh() -> void:
	state.text = LanSession.status
	bracket_label.text = LanSession.bracket_text
	bracket_label.visible = not bracket_label.text.is_empty()
	var rows: Array[String] = []
	var ids: Array = LanSession.roster.keys()
	ids.sort()
	for id in ids:
		var entry: Array = LanSession.roster[id]
		var profile = Roster.profile(entry[0])
		var origin := "Local" if id == multiplayer.get_unique_id() else "Remoto"
		var player_name: String = "%s · %s (%s)" % [entry[2], entry[3], origin] if entry.size() >= 4 else ("Anfitrión" if id == 1 else "Jugador %s" % id)
		rows.append("%s · %s · %s" % [player_name, profile.title, "Preparado" if entry[1] else "Esperando"])
	listing.text = "\n".join(rows) if not rows.is_empty() else "Aún no hay jugadores conectados."
	var local: Array = LanSession.roster.get(multiplayer.get_unique_id(), [])
	choice.disabled = local.is_empty()
	ready_button.disabled = local.is_empty()
	if not local.is_empty():
		choice.select(choice.get_item_index(Roster.playable_id(local[0])))
		ready_button.set_pressed_no_signal(local[1])
	play_button.disabled = not LanSession.can_start()
	versus_button.disabled = not LanSession.can_start()
	map_select.visible = LanSession.is_host()
	register_button.disabled = local.is_empty() or alias_field.text.strip_edges().is_empty()
	var rules := _rules()
	tournament_button.disabled = not LanSession.can_start_tournament() or not (rules[0] or rules[1])
