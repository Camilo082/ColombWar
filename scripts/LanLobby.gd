extends Control

const Roster = preload("res://scripts/Roster.gd")
const MENU_THEME := preload("res://assets/ui/arcade/ArcadeTheme.tres")
const Discovery := preload("res://scripts/LanDiscovery.gd")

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
var discovery := Discovery.new()
var search_left := 0.0
var found_rooms: OptionButton
var search_button: ArcadeButton
var endpoint: Label
var connection_panel: VBoxContainer
var waiting_panel: VBoxContainer
var internet_mode := false
var network_poll := 0.0
var connection_info: Label
var public_host := ""
var public_port := 2143
var host_port: SpinBox


func _ready() -> void:
	theme = MENU_THEME
	internet_mode = LanSession.connection_mode == "internet"
	public_host = str(ProjectSettings.get_setting("network/colombwar/public_host", ""))
	public_port = clampi(int(ProjectSettings.get_setting("network/colombwar/public_port", 2143)), 1024, 65535)
	var scenery := TextureRect.new()
	scenery.texture = preload("res://assets/levels/campaign_art/faroles_panorama.png")
	scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scenery.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	scenery.self_modulate = Color("#302635")
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scenery.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(scenery)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#211921f5")
	surface.border_color = Color("#8e6a42")
	surface.set_border_width_all(1)
	surface.set_content_margin_all(16)
	frame.add_theme_stylebox_override("panel", surface)
	center.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_fit_scroll(scroll)
	resized.connect(_fit_scroll.bind(scroll))
	scroll.follow_focus = true
	frame.add_child(scroll)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", 9)
	scroll.add_child(panel)
	var title := Label.new()
	title.text = {"internet": "Partida por Internet", "tournament": "Torneo en red"}.get(LanSession.connection_mode, "Partida LAN")
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.97, 0.77, 0.52))
	panel.add_child(title)
	state = Label.new()
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(state)
	endpoint = Label.new()
	endpoint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(endpoint)
	connection_info = Label.new()
	connection_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(connection_info)
	connection_panel = VBoxContainer.new()
	panel.add_child(connection_panel)
	var connection := HBoxContainer.new()
	connection_panel.add_child(connection)
	address = LineEdit.new()
	address.placeholder_text = "Servidor (IP o dominio)" if internet_mode else "IP o nombre del anfitrión"
	if internet_mode:
		address.text = public_host
	address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	address.virtual_keyboard_enabled = true
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plain_field(address)
	connection.add_child(address)
	port = SpinBox.new()
	port.custom_minimum_size.x = 100
	port.min_value = 1024
	port.max_value = 65535
	port.value = public_port if internet_mode else 24680
	var advanced := CheckButton.new()
	advanced.text = "Conexión avanzada · puertos" if internet_mode else "Puerto avanzado"
	connection_panel.add_child(advanced)
	var port_row := HBoxContainer.new()
	connection_panel.add_child(port_row)
	var remote_label := Label.new()
	remote_label.text = "Puerto remoto" if internet_mode else "Puerto UDP"
	port_row.add_child(remote_label)
	port_row.add_child(port)
	host_port = SpinBox.new()
	host_port.min_value = 1024
	host_port.max_value = 65535
	host_port.value = 24680
	if internet_mode:
		var local_label := Label.new()
		local_label.text = "Puerto local"
		port_row.add_child(local_label)
		port_row.add_child(host_port)
	else:
		host_port.hide()
		port_row.add_child(host_port)
	port_row.hide()
	advanced.toggled.connect(func(enabled: bool) -> void: port_row.visible = enabled)
	var network_hint := Label.new()
	network_hint.text = "Conexión rápida al túnel de ColombWar: introduce el código del anfitrión. Para otra sala usa la dirección y puerto remoto. Alojar requiere Playit activo (o un endpoint accesible)." if internet_mode else "Conecta ambos dispositivos a la misma red. Si la búsqueda falla, escribe la IPv4 del anfitrión."
	network_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	connection_panel.add_child(network_hint)
	room_code = LineEdit.new()
	room_code.placeholder_text = "Código de invitación / contraseña" if internet_mode else "Contraseña de sala (opcional)"
	room_code.secret = true
	room_code.max_length = 64
	_plain_field(room_code)
	connection_panel.add_child(room_code)
	if internet_mode and not public_host.is_empty():
		_button(connection_panel, "Conectar a ColombWar", ArcadeButton.Symbol.PLAY, _quick_connect)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	connection_panel.add_child(buttons)
	var host_button := _button(buttons, "Alojar en mi equipo" if internet_mode else "Crear sala", ArcadeButton.Symbol.MULTIPLAYER,
		func() -> void: _host_room())
	_button(buttons, "Conectar manualmente" if internet_mode else "Unirse por IP", ArcadeButton.Symbol.PLAY, func() -> void: LanSession.join(address.text, int(port.value), room_code.text))
	search_button = _button(buttons, "Buscar salas", ArcadeButton.Symbol.MAP, _search)
	search_button.visible = not internet_mode
	found_rooms = OptionButton.new()
	found_rooms.item_selected.connect(_select_room)
	connection_panel.add_child(found_rooms)
	found_rooms.hide()
	waiting_panel = VBoxContainer.new()
	waiting_panel.add_theme_constant_override("separation", 8)
	panel.add_child(waiting_panel)
	var waiting_title := Label.new()
	waiting_title.text = "Sala de espera"
	waiting_title.theme_type_variation = &"GothicHeading"
	waiting_panel.add_child(waiting_title)
	listing = Label.new()
	listing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waiting_panel.add_child(listing)
	bracket_label = Label.new()
	bracket_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waiting_panel.add_child(bracket_label)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	waiting_panel.add_child(options)
	choice = OptionButton.new()
	for id in Roster.PROFILES:
		choice.add_item(Roster.profile(id).title, id)
	options.add_child(choice)
	choice.item_selected.connect(func(_index: int) -> void: LanSession.set_choice(choice.get_selected_id(), ready_button.button_pressed))
	ready_button = CheckButton.new()
	ready_button.text = "Preparado"
	options.add_child(ready_button)
	ready_button.toggled.connect(_toggle_ready)
	map_select = OptionButton.new()
	for level in range(1, Campaign.unlocked_level + 1):
		map_select.add_item("Nivel %d" % level)
	options.add_child(map_select)
	play_button = _button(waiting_panel, "Iniciar cooperativo", ArcadeButton.Symbol.PLAY,
		func() -> void: LanSession.start(map_select.selected + 1))
	var arenas := OptionButton.new()
	for title_text in preload("res://scripts/DuelStages.gd").TITLES:
		arenas.add_item(title_text)
	options.add_child(arenas)
	versus_button = _button(waiting_panel, "Iniciar combate", ArcadeButton.Symbol.MULTIPLAYER,
		func() -> void: LanSession.start_versus(arenas.selected))
	var tournament_panel := VBoxContainer.new()
	tournament_panel.visible = LanSession.connection_mode in ["tournament", "internet"]
	_button(waiting_panel, "Reglas y cuadro del torneo", ArcadeButton.Symbol.MULTIPLAYER, func() -> void:
		tournament_panel.visible = not tournament_panel.visible
		if tournament_panel.visible:
			scroll.ensure_control_visible.call_deferred(rules_select))
	waiting_panel.add_child(tournament_panel)
	_build_tournament(tournament_panel, arenas)
	var back := _button(panel, "Abandonar sala / Volver", ArcadeButton.Symbol.BACK, LanSession.leave)
	LanSession.lobby_changed.connect(_refresh)
	_refresh()
	(ready_button if waiting_panel.visible and not ready_button.disabled else host_button if connection_panel.visible else back).grab_focus()


func _host_room() -> void:
	if internet_mode and room_code.text.length() < 8:
		state.text = "Crea una contraseña de al menos 8 caracteres para alojar por Internet."
		room_code.grab_focus()
		return
	LanSession.host(int(host_port.value) if internet_mode else int(port.value), room_code.text)


func _quick_connect() -> void:
	if room_code.text.is_empty():
		state.text = "Introduce el código de la sala que te compartió el anfitrión."
		room_code.grab_focus()
		return
	address.text = public_host
	port.value = public_port
	LanSession.join(public_host, public_port, room_code.text)


func _fit_scroll(scroll: ScrollContainer) -> void:
	var viewport_size := get_viewport_rect().size
	scroll.custom_minimum_size = Vector2(minf(620.0, viewport_size.x - 52.0), minf(464.0, viewport_size.y - 52.0))


func _toggle_ready(value: bool) -> void:
	if not value:
		LanSession.set_choice(choice.get_selected_id(), false)
		return
	var local: Array = LanSession.roster.get(multiplayer.get_unique_id(), [])
	if local.size() >= 4 and alias_field.text.strip_edges().is_empty():
		LanSession.set_choice(choice.get_selected_id(), true)
	elif alias_field.text.strip_edges().is_empty():
		ready_button.set_pressed_no_signal(false)
		state.text = "Escribe un alias para confirmar tu participación."
		alias_field.grab_focus()
	else:
		ready_button.set_pressed_no_signal(false)
		LanSession.register_tournament(alias_field.text, device_select.get_selected_metadata(), choice.get_selected_id())


func _search() -> void:
	found_rooms.clear()
	found_rooms.add_item("Selecciona una sala")
	found_rooms.set_item_disabled(0, true)
	found_rooms.show()
	if discovery.search() != OK:
		state.text = "No se pudo iniciar la búsqueda UDP. Usa la IPv4 manual."
		return
	search_left = 2.0
	state.text = "Buscando salas en la red local…"


func _process(delta: float) -> void:
	network_poll -= delta
	if network_poll <= 0.0:
		network_poll = 1.0
		_refresh_connection_info()
	if search_left <= 0.0:
		return
	for room in discovery.results():
		var key := "%s:%d%s" % [room.ip, room.port, " · privada" if room.private else ""]
		var listed := false
		for index in found_rooms.item_count:
			listed = listed or found_rooms.get_item_text(index) == key
		if not listed and found_rooms.item_count < 20:
			found_rooms.add_item(key)
			found_rooms.set_item_metadata(found_rooms.item_count - 1, room)
	search_left -= delta
	if search_left <= 0.0:
		discovery.socket.close()
		state.text = "Selecciona la sala y pulsa Unirse." if found_rooms.item_count > 1 else "No se encontraron salas. Comprueba el Wi-Fi y el firewall o usa la IPv4 manual."


func _select_room(index: int) -> void:
	var room: Dictionary = found_rooms.get_item_metadata(index)
	address.text = room.ip
	port.value = room.port
	if room.private:
		room_code.grab_focus()


func _build_tournament(panel: VBoxContainer, arenas: OptionButton) -> void:
	alias_field = LineEdit.new()
	alias_field.placeholder_text = "Alias obligatorio"
	alias_field.max_length = 22
	_plain_field(alias_field)
	waiting_panel.add_child(alias_field)
	waiting_panel.move_child(alias_field, 2)
	device_select = OptionButton.new()
	device_select.add_item("Teclado")
	device_select.set_item_metadata(0, -1)
	if OS.has_feature("android"):
		device_select.add_item("Pantalla táctil")
		device_select.set_item_metadata(device_select.item_count - 1, -2)
	for device in Input.get_connected_joypads():
		device_select.add_item("Mando %d" % device)
		device_select.set_item_metadata(device_select.item_count - 1, device)
	var preferred_device := -2 if OS.has_feature("android") and LanSession.local_device == -1 else LanSession.local_device
	for index in device_select.item_count:
		if device_select.get_item_metadata(index) == preferred_device:
			device_select.select(index)
	waiting_panel.add_child(device_select)
	waiting_panel.move_child(device_select, 3)
	register_button = _button(waiting_panel, "Registrar alias y confirmar personaje", ArcadeButton.Symbol.PLAY,
		func() -> void: LanSession.register_tournament(alias_field.text,
			device_select.get_selected_metadata(), choice.get_selected_id()))
	waiting_panel.move_child(register_button, 7)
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
	button.add_theme_stylebox_override("normal", _surface(Color("#332532"), Color("#81613e")))
	button.add_theme_stylebox_override("hover", _surface(Color("#4a3040"), Color("#c29454")))
	button.add_theme_stylebox_override("pressed", _surface(Color("#5a353e"), Color("#e8b775")))
	button.add_theme_stylebox_override("disabled", _surface(Color("#271f27"), Color("#514151")))
	var focus := _surface(Color.TRANSPARENT, Color("#efbd76"))
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _surface(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(7)
	return box


func _plain_field(field: LineEdit) -> void:
	field.add_theme_stylebox_override("normal", _surface(Color("#19141c"), Color("#81613e")))
	var focus := _surface(Color.TRANSPARENT, Color("#efbd76"))
	focus.set_border_width_all(2)
	field.add_theme_stylebox_override("focus", focus)


func _refresh_connection_info() -> void:
	if not LanSession.active():
		connection_info.text = "Sin conexión · servidor no comprobado"
	elif LanSession.is_host():
		connection_info.text = "Sala abierta · %d participantes" % LanSession.roster.size()
	else:
		var ping: int = LanSession.latency_ms()
		connection_info.text = "Conectado · latencia %d ms" % ping if ping >= 0 else "Conectando / autenticando…"


func _refresh() -> void:
	_refresh_connection_info()
	state.text = LanSession.status
	endpoint.text = LanSession.host_endpoint
	if LanSession.is_host() and OS.has_feature("windows"):
		endpoint.text += "\nEn Windows, ejecuta Permitir-LAN.ps1 como administrador si el firewall bloquea la sala."
	if LanSession.dedicated_client:
		endpoint.text += "\nServidor dedicado · " + ("Organizas la sala" if LanSession.room_organizer == multiplayer.get_unique_id() else "Participante")
	if internet_mode and LanSession.is_host() and LanSession.hosting_port == 24680 and not public_host.is_empty():
		endpoint.text += "\nTúnel configurado: %s:%d (mantén Playit abierto)" % [public_host, public_port]
	endpoint.visible = not endpoint.text.is_empty()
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
	var was_waiting := waiting_panel.visible
	waiting_panel.visible = not local.is_empty()
	connection_panel.visible = local.is_empty()
	if waiting_panel.visible:
		search_left = 0.0
		discovery.socket.close()
		if not was_waiting:
			choice.grab_focus()
	choice.disabled = local.is_empty()
	ready_button.disabled = local.is_empty()
	if not local.is_empty():
		choice.select(choice.get_item_index(Roster.playable_id(local[0])))
		ready_button.set_pressed_no_signal(local[1])
	play_button.visible = not LanSession.dedicated_client
	play_button.disabled = not LanSession.can_start()
	versus_button.disabled = not LanSession.can_start_versus()
	map_select.visible = LanSession.is_host()
	register_button.disabled = local.is_empty() or alias_field.text.strip_edges().is_empty()
	var rules := _rules()
	tournament_button.disabled = not LanSession.can_start_tournament() or not (rules[0] or rules[1])
