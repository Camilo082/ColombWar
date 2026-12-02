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
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = minf(490.0, maxf(260.0, get_viewport_rect().size.x - 32.0))
	panel.add_theme_constant_override("separation", 9)
	frame.add_child(panel)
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
	_button(panel, "Volver al menú", ArcadeButton.Symbol.BACK, LanSession.leave)
	LanSession.lobby_changed.connect(_refresh)
	_refresh()
	host_button.grab_focus()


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
	var rows: Array[String] = []
	var ids: Array = LanSession.roster.keys()
	ids.sort()
	for id in ids:
		var entry: Array = LanSession.roster[id]
		var profile = Roster.profile(entry[0])
		rows.append("%s · %s · %s" % ["Anfitrión" if id == 1 else "Jugador %s" % id, profile.title, "Preparado" if entry[1] else "Esperando"])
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
