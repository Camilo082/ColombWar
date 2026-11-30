extends Control

const ArcadeStyle = preload("res://scripts/ArcadeMenuStyle.gd")
const TITLES := ["El Congreso", "Plaza y Estación", "Medayork", "Bogotham", "El Caribe de los Discursos", "El Reino del Café", "La Ley del Llano"]
const SHORT := ["Congreso", "Plaza", "Medayork", "Bogotham", "Caribe", "Café", "Llano"]
const REGIONS := ["BOGOTÁ / CAPITAL ANDINA", "TUNJA / CORREDOR ANDINO", "MEDELLÍN / LADERAS DE ANTIOQUIA", "BOGOTÁ / CENTRO Y CERROS ORIENTALES", "CARTAGENA / COSTA CARIBE", "SALENTO / QUINDÍO", "YOPAL Y AGUAZUL / CASANARE"]
const OBJECTIVES := ["Cruza el Congreso y derrota a Doctor Promesas.", "Llega a la estación y detén al Capataz Mecánico.", "Cruza la ladera y derrota al Senador Eterno en la Torre del Valle.", "Cruza el centro de Bogotá y enfrenta al Gran Manipulador en el santuario.", "Cruza el puerto y vence a Polo Polo en la Plaza del Discurso.", "Cruza el Cocora y detén el Molino de la Cumbre.", "Cruza el Cravo Sur y detén al Custodio del Pozo."]
const REWARDS := ["Desbloquea Plaza y Estación.", "Desbloquea Medayork.", "Desbloquea Bogotham.", "Desbloquea El Caribe de los Discursos.", "15.000 puntos, acceso al cañón de energía y al Reino del Café.", "7.500 puntos y acceso a La Ley del Llano.", "7.500 puntos y registro de paso al Pacífico."]
const DIFFICULTIES := ["Normal", "Difícil", "Arcade extremo"]
const ART := [
	preload("res://assets/levels/campaign_art/congreso_panorama.png"),
	preload("res://assets/levels/campaign_art/estacion_panorama.png"),
	preload("res://assets/levels/campaign_art/faroles_panorama.png"),
	preload("res://assets/levels/bogotham/miniatura.png"),
	preload("res://assets/levels/caribe/plaza_discurso.png"),
	preload("res://assets/levels/reino_cafe/miniatura.png"),
	preload("res://assets/levels/ley_llano/miniatura.png"),
]
const LANDSCAPE := preload("res://assets/ui/mapa_colombia_geografico.png")
# Longitude and latitude. Cities and the mountain pass anchor fictional missions.
const STOPS := [Vector2(-74.08,4.61),Vector2(-73.36,5.54),Vector2(-75.57,6.25),Vector2(-74.071,4.603),Vector2(-75.49,10.40), Vector2(-75.57,4.64), Vector2(-72.40,5.34)]
const ROUTES := [
	[Vector2(-73.94,4.92),Vector2(-73.69,5.31)],
	[Vector2(-73.98,5.76),Vector2(-74.79,5.86)],
	[Vector2(-75.19,5.96),Vector2(-74.45,5.08)],
	[Vector2(-74.28,5.35),Vector2(-74.73,6.45),Vector2(-74.95,7.65),Vector2(-75.28,8.75),Vector2(-75.47,9.50)],
	[Vector2(-76.09,8.85), Vector2(-76.03,7.47), Vector2(-76.04,5.52)],
	[Vector2(-74.82,4.35), Vector2(-73.69,4.53), Vector2(-72.87,5.00)],
]
const LABEL_LEFT := [false,false,true,true,false,true,false]
const PIN_RADIUS := 10.5
const CAPTION_FONT_SIZE := 12
const GOLD := Color("#f5c77a")
const MINT := Color("#9dd8a8")
const INK := Color("#111f25")
const MUTED := Color("#aebebc")

signal back_requested

var markers: Array[Button] = []
var selected := 0
var board: Control
var details: VBoxContainer
var title: Label
var region: Label
var status: Label
var objective: Label
var reward: Label
var preview: TextureRect
var play: Button
var market: Button
var back: Button
var transition: Tween
var briefing_entry: Tween
var chart := Rect2()
var pulse_time := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var row := HBoxContainer.new()
	add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 16)
	var frame := _panel(Color("#14232a"))
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(frame)
	var map_column := _column(frame, 5)
	_label(map_column, "MAPA DE CAMPAÑA", 20, GOLD)
	board = Control.new()
	board.size_flags_vertical = SIZE_EXPAND_FILL
	board.mouse_filter = MOUSE_FILTER_IGNORE
	map_column.add_child(board)
	board.draw.connect(_draw_chart)
	board.resized.connect(_layout_nodes)

	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 14)
	map_column.add_child(legend)
	_label(legend, "✓  Completado", 12, MINT)
	_label(legend, "●  Disponible", 12, GOLD)
	_label(legend, "×  Bloqueado", 12, MUTED)
	_label(legend, "◆  Jefe", 12, GOLD)

	var briefing := _panel(Color("#212a2d"))
	briefing.custom_minimum_size.x = 322
	row.add_child(briefing)
	details = _column(briefing, 6)
	region = _label(details, "", 12, GOLD)
	title = _label(details, "", 23, Color("#fff0d3"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(290, 30)
	preview = TextureRect.new()
	preview.custom_minimum_size.y = 147
	preview.size_flags_vertical = SIZE_EXPAND_FILL
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	var photograph := _panel(Color("#101b21"))
	var trim := ArcadeStyle.plaque(Color("#101b21"),Color("#80744e"))
	trim.set_corner_radius_all(2)
	trim.set_content_margin_all(3)
	photograph.add_theme_stylebox_override("panel",trim)
	photograph.size_flags_vertical = SIZE_EXPAND_FILL
	details.add_child(photograph)
	photograph.add_child(preview)
	status = _label(details, "", 13, GOLD)
	objective = _label(details, "", 15, Color("#f2e5ca"))
	objective.add_theme_font_override("font",ThemeDB.fallback_font)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.custom_minimum_size.y = 41
	reward = _label(details, "", 13, MINT)
	reward.add_theme_font_override("font",ThemeDB.fallback_font)
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward.custom_minimum_size.y = 28
	play = _action(details, "JUGAR", ArcadeButton.Symbol.PLAY, _play)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	details.add_child(actions)
	market = _action(actions, "MERCADO", ArcadeButton.Symbol.SHOP, func() -> void: Campaign.open_market(get_parent().get_parent()))
	back = _action(actions, "VOLVER", ArcadeButton.Symbol.BACK, func() -> void: back_requested.emit())
	for index in TITLES.size():
		var marker := Button.new()
		marker.flat = true
		marker.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			marker.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		marker.pressed.connect(_select.bind(index))
		marker.focus_entered.connect(_select.bind(index))
		marker.mouse_entered.connect(board.queue_redraw)
		marker.mouse_exited.connect(board.queue_redraw)
		board.add_child(marker)
		markers.append(marker)
		# Visible text is drawn beside the geographic pin. The name remains available to accessibility tools.
		marker.accessibility_name = TITLES[index]
		marker.tooltip_text = TITLES[index]
	for index in markers.size():
		var marker := markers[index]
		marker.focus_neighbor_top = marker.get_path_to(markers[posmod(index-1,markers.size())])
		marker.focus_neighbor_bottom = marker.get_path_to(markers[(index+1)%markers.size()])
	get_viewport().size_changed.connect(_fit)
	_fit()

func _panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var skin := ArcadeStyle.plaque(color, Color("#97774d"))
	skin.set_corner_radius_all(3)
	skin.content_margin_top = 12
	skin.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", skin)
	return panel

func _column(panel: PanelContainer, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	panel.add_child(column)
	return column

func _label(parent: Control, caption: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _action(parent: Control, caption: String, symbol: ArcadeButton.Symbol, action: Callable) -> ArcadeButton:
	var button := ArcadeButton.new()
	button.text = caption
	button.symbol = symbol
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _fit() -> void:
	var viewport := get_viewport_rect().size
	custom_minimum_size = Vector2(clampf(viewport.x-70,884,1050),clampf(viewport.y-54,470,580))

func _layout_nodes() -> void:
	var image_size := LANDSCAPE.get_size()
	var scale_factor := minf((board.size.x-36)/image_size.x, (board.size.y-16)/image_size.y)
	var extent := image_size*scale_factor
	chart = Rect2((board.size-extent)*0.5,extent)
	var font := get_theme_default_font()
	for index in markers.size():
		var at := _pin(index)
		var radius := Vector2.ONE * PIN_RADIUS
		var pin_rect := Rect2(at - radius, radius * 2)
		var hit_rect := pin_rect.merge(_caption_rect(index, at, font))
		markers[index].position = hit_rect.position
		markers[index].size = hit_rect.size
	board.queue_redraw()

func _caption(index: int) -> String:
	return "%d. %s" % [index + 1, SHORT[index]]

func _caption_rect(index: int, at: Vector2, font: Font) -> Rect2:
	var width := ceilf(font.get_string_size(_caption(index), HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE).x)
	var x := at.x - 20 - width if LABEL_LEFT[index] else at.x + 12
	return Rect2(x, at.y - 9, width + 8, 18)

func _pin(index: int) -> Vector2:
	var anchor := _geographic_point(STOPS[index])
	# Separate the two Bogotá buttons while keeping both geographic anchors.
	if index == 6:
		return anchor + Vector2(9, 48)
	return anchor + Vector2(0, 30) if index == 3 else anchor

func _geographic_point(lon_lat: Vector2) -> Vector2:
	var pixel := Vector2(lon_lat.x + 80.2, 12.95 - lon_lat.y) * 15.0
	return (chart.position + pixel * (chart.size / LANDSCAPE.get_size())).round()

func open() -> void:
	show()
	_select(clampi(Campaign.requested_level - 1,0,markers.size()-1))
	if briefing_entry and briefing_entry.is_valid():
		briefing_entry.kill()
	details.modulate.a = 0.75
	briefing_entry = create_tween()
	briefing_entry.tween_property(details,"modulate:a",1.0,0.18)
	markers[selected].grab_focus()
	_layout_nodes()

func _completed(index: int) -> bool:
	return index + 1 < Campaign.unlocked_level or Campaign.level_entries.has(index + 2) \
		or (index == TITLES.size() - 1 and Campaign.campaign_cleared)

func _status(index: int) -> String:
	if _completed(index):
		return "Completado"
	return "Disponible" if index+1 <= Campaign.unlocked_level else "Bloqueado"

func _select(index: int) -> void:
	if selected != index and visible:
		Sound.play(&"menu")
	selected = index
	region.text = REGIONS[index]
	title.text = "%02d · %s" % [index+1,TITLES[index]]
	preview.texture = ART[index]
	var state := _status(index)
	status.text = "%s   ·   Jefe   ·   %s" % [state,DIFFICULTIES[clampi(Campaign.difficulty,0,2)]]
	status.modulate = Color.WHITE if index+1 <= Campaign.unlocked_level else Color("#c8c1ba")
	objective.text = OBJECTIVES[index]
	reward.text = REWARDS[index]
	play.disabled = index+1 > Campaign.unlocked_level
	play.focus_mode = Control.FOCUS_NONE if play.disabled else Control.FOCUS_ALL
	var next := market if play.disabled else play
	for marker in markers:
		marker.accessibility_description = _status(markers.find(marker)) + " · Jefe"
		marker.focus_neighbor_right = marker.get_path_to(next)
		marker.focus_neighbor_left = marker.focus_neighbor_top
		marker.focus_next = marker.get_path_to(next)
	for button in [play,market,back]:
		button.focus_previous = button.get_path_to(markers[index])
		button.focus_neighbor_left = button.get_path_to(markers[index])
	market.focus_neighbor_right = market.get_path_to(back)
	back.focus_neighbor_left = back.get_path_to(market)
	var above_actions := markers[index] if play.disabled else play
	market.focus_neighbor_top = market.get_path_to(above_actions)
	back.focus_neighbor_top = back.get_path_to(above_actions)
	play.focus_neighbor_bottom = play.get_path_to(market)
	if transition and transition.is_valid():
		transition.kill()
	preview.modulate.a = 0.62
	transition = create_tween()
	transition.tween_property(preview,"modulate:a",1.0,0.22)
	board.queue_redraw()

func _play() -> void:
	if not play.disabled:
		Campaign.request_map_selection(selected+1)

func _process(delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(board):
		pulse_time = fposmod(pulse_time + delta,TAU)
		board.queue_redraw()

func _draw_chart() -> void:
	if chart.size.x <= 0.0:
		return
	board.draw_rect(Rect2(Vector2.ZERO,board.size),Color("#1f454c"))
	var grid := Color(0.70,0.83,0.76,0.10)
	for x in range(12,int(board.size.x),30):
		board.draw_line(Vector2(x,0),Vector2(x,board.size.y),grid)
	for y in range(12,int(board.size.y),30):
		board.draw_line(Vector2(0,y),Vector2(board.size.x,y),grid)
	board.draw_texture_rect(LANDSCAPE,chart,false)
	var font := get_theme_default_font()
	_chart_word(font,"MAR CARIBE",Vector2(19,27))
	_chart_word(font,"PACÍFICO",Vector2(19,board.size.y*0.74))
	_chart_word(font,"ORINOQUÍA",_geographic_point(Vector2(-70.85,3.2)))
	_chart_word(font,"ANDES",_geographic_point(Vector2(-76.9,2.3)))
	_chart_word(font,"AMAZONÍA",_geographic_point(Vector2(-72.85,0.3)))
	var north := Vector2(board.size.x-29,29)
	board.draw_line(north+Vector2(0,-8),north+Vector2(0,12),Color("#77a198"))
	board.draw_colored_polygon(PackedVector2Array([north+Vector2(0,-8),north+Vector2(4,1),north+Vector2(-4,1)]),GOLD)
	_chart_word(font,"N",north+Vector2(-4,25))
	for index in range(STOPS.size()-1):
		_draw_route(index)
	for moved in [3, 6]:
		board.draw_line(_geographic_point(STOPS[moved]), _pin(moved), Color("#78908a"), 1.5, true)
	for index in markers.size():
		_draw_pin(index,font)

func _draw_route(index: int) -> void:
	var points := PackedVector2Array([_geographic_point(STOPS[index])])
	for waypoint in ROUTES[index]:
		points.append(_geographic_point(waypoint))
	points.append(_geographic_point(STOPS[index+1]))
	var complete := _completed(index+1)
	var accessible := index+2 <= Campaign.unlocked_level
	var color := GOLD if complete else Color("#cbc19a") if accessible else Color("#78908a")
	board.draw_polyline(points,Color("#263836"),4.5,true)
	var offset := 5.0
	for i in range(points.size()-1):
		var start := points[i]
		var finish := points[i+1]
		var length := start.distance_to(finish)
		while offset < length:
			var point := start.lerp(finish,offset/length)
			board.draw_circle(point,1.9,color,true,-1,true)
			offset += 7.0
		offset -= length

func _chart_word(font: Font, word: String, at: Vector2) -> void:
	board.draw_string(font,at,word,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#c0d9ce"))

func _draw_pin(index: int, font: Font) -> void:
	var at := _pin(index)
	var complete := _completed(index)
	var locked := index+1 > Campaign.unlocked_level
	var active := index == selected
	var hot := markers[index].is_hovered() or markers[index].has_focus()
	var color := MINT if complete else MUTED if locked else GOLD
	if active or hot or complete:
		var pulse := 0.5 + 0.5*sin(pulse_time*3.0)
		board.draw_circle(at,15+2*pulse,Color(color,0.19 if active or hot else 0.06*pulse),true,-1,true)
	board.draw_circle(at,PIN_RADIUS,INK,true,-1,true)
	board.draw_arc(at,10.0,0,TAU,28,color,2.0,true)
	board.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-15),at+Vector2(3,-12),at+Vector2(0,-9),at+Vector2(-3,-12)]),color)
	var badge := "✓" if complete else "×" if locked else str(index+1)
	var width := font.get_string_size(badge,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	board.draw_string(font,at+Vector2(-width/2,4),badge,HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
	var caption_rect := _caption_rect(index, at, font)
	board.draw_rect(caption_rect, Color("#202c2e") if active else Color("#182d32de"))
	board.draw_string(font,caption_rect.position + Vector2(4,13),_caption(index),HORIZONTAL_ALIGNMENT_LEFT,-1,CAPTION_FONT_SIZE,color)

