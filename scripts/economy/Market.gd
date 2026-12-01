extends CanvasLayer

const GOODS := {
	"life": ["Vida de reserva", 40, 9, "Se usa al agotar la última vida."],
	"health": ["Salud máxima", 75, 3, "+1 corazón por rango desde el próximo despliegue."],
	"speed": ["Movilidad", 90, 3, "+4 % de velocidad por rango desde el próximo despliegue."],
	"ammo": ["Cartuchos especiales", 15, 9, "Una caja aporta 12 cartuchos al iniciar un nivel."],
}
const WeaponCatalog := preload("res://scripts/WeaponCatalog.gd")
const MarketStyle := preload("res://scripts/ArcadeMenuStyle.gd")
const ModularArt := preload("res://scripts/R8ModularArt.gd")
const VisualBridge := preload("res://scripts/R8VisualBridge.gd")
const Kit := preload("res://scripts/HybridLoadout.gd")
const Action := preload("res://scripts/ui/ArcadeButton.gd")
const PRODUCT_ICONS := preload("res://assets/ui/arcade/productos.png")
const GOLD := Color("#efbd73")
const CREAM := Color("#fff0d9")
const MINT := Color("#9dddbe")
const MUTED := Color("#b7c7c2")
const WARNING := Color("#ffbc92")

var page := "Mercado"
var was_paused := false
var previous_focus: Control
var panel: PanelContainer
var scroll: ScrollContainer
var arsenal_filter: Button
var filter_index := 0
const FILTERS := ["Todas", "Principales", "Secundarias", "Adquiridas", "Equipadas", "Armas blancas"]
var grid: GridContainer
var balance: Label
var history: Label
var notice: Label
var return_button: Button
var tabs: Dictionary[String, Button] = {}
var buy_buttons: Dictionary[String, Button] = {}
var weapon_cards: Dictionary = {}
var cards: Dictionary[String, Dictionary] = {}
var page_fade: Tween
var purchase_flash: Tween
var purchase_at := -500
var closing := false


func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	previous_focus = get_viewport().gui_get_focus_owner()
	was_paused = get_tree().paused
	get_tree().paused = true
	add_to_group("market_overlay")

	var art := TextureRect.new()
	art.texture = preload("res://assets/ui/mercado_nocturno.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#111a2090")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	art.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 22)
	var center := CenterContainer.new()
	margin.add_child(center)
	panel = _panel(Color("#37241af9"), Color("#d0a05c"))
	panel.theme = Action.SKIN
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	center.add_child(panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	stack.add_child(header)
	var title := _label(header, "Armería Colombiana", 22, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var wallet := VBoxContainer.new()
	wallet.add_theme_constant_override("separation", 3)
	header.add_child(wallet)
	balance = _label(wallet, "", 16, GOLD)
	history = _label(wallet, "", 13, MUTED)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	history.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 12)
	stack.add_child(tab_row)
	var group := ButtonGroup.new()
	var symbols := [Action.Symbol.SHOP, Action.Symbol.CONFIRM, Action.Symbol.INVENTORY, Action.Symbol.STATS]
	var names := ["Mercado", "Armas", "Inventario", "Estadísticas"]
	for index in names.size():
		var key: String = names[index]
		var tab := _action(tab_row, key, symbols[index], _show_page.bind(key))
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs[key] = tab

	arsenal_filter = _action(stack, "Mostrar: Todas", Action.Symbol.INVENTORY, _cycle_filter)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	stack.add_child(scroll)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#2a1b15")
	track.content_margin_left = 5
	track.content_margin_right = 5
	var thumb := StyleBoxFlat.new()
	thumb.bg_color = Color("#c89c5f")
	thumb.set_corner_radius_all(2)
	var vertical := scroll.get_v_scroll_bar()
	vertical.add_theme_stylebox_override("scroll", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		vertical.add_theme_stylebox_override(state, thumb)
	grid = GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	stack.add_child(footer)
	notice = _label(footer, "", 14, MINT, true)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return_button = _action(footer, "Volver", Action.Symbol.BACK, close)
	return_button.custom_minimum_size.x = 134
	get_viewport().size_changed.connect(_layout)
	scroll.resized.connect(_fit_columns)
	_layout()
	_show_page(page if tabs.has(page) else "Mercado")
	tabs[page].grab_focus()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.17)


func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	panel.custom_minimum_size = Vector2(minf(1110.0, viewport_size.x - 44), minf(650.0, viewport_size.y - 44))


func _fit_columns() -> void:
	grid.columns = 2 if scroll.size.x >= 590.0 else 1


func _panel(fill: Color, edge: Color) -> PanelContainer:
	var container := PanelContainer.new()
	var frame := MarketStyle.plaque(fill, edge)
	frame.set_corner_radius_all(5)
	frame.content_margin_top = 10
	frame.content_margin_bottom = 10
	container.add_theme_stylebox_override("panel", frame)
	return container


func _label(parent: Control, caption: String, pixels: int, color: Color, body := false) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", pixels)
	if body:
		label.add_theme_font_override("font", ThemeDB.fallback_font)
	parent.add_child(label)
	return label


func _action(parent: Control, caption: String, symbol: Action.Symbol, callback: Callable) -> Action:
	var button := Action.new()
	button.text = caption
	button.symbol = symbol
	button.custom_minimum_size.y = 36
	parent.add_child(button)
	button.pressed.connect(callback)
	return button


func _cycle_filter() -> void:
	filter_index = (filter_index + 1) % FILTERS.size()
	arsenal_filter.text = "Mostrar: " + FILTERS[filter_index]
	_show_page("Armas")
	arsenal_filter.grab_focus()

func _show_page(tab: String) -> void:
	if page != tab:
		notice.text = ""
	page = tab
	arsenal_filter.visible = tab == "Armas"
	for key in tabs:
		tabs[key].set_pressed_no_signal(key == tab)
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	cards.clear()
	weapon_cards.clear()
	buy_buttons.clear()
	_scroll_reset.call_deferred()
	if page == "Estadísticas":
		_stat("Récord de campaña", str(Campaign.best_score))
		_stat("Créditos gastados", str(Campaign.spent))
		_stat("Logros", str(Campaign.achievements.size()))
		_stat("Niveles con récord", str(Campaign.records.size()))
		if not Campaign.achievements.is_empty():
			_stat("Logros obtenidos", "\n".join(PackedStringArray(Campaign.achievements.keys())))
		var levels := Campaign.records.keys()
		levels.sort()
		for level in levels:
			_stat("Nivel %d · Récord" % level, str(Campaign.records[level]))
	elif page == "Armas":
		for index: int in WeaponCatalog.MARKET_PRIMARY + WeaponCatalog.MARKET_SECONDARY:
			if filter_index == 5:
				continue
			if filter_index < 3 and index not in Kit.ACTIVE_FIREARMS:
				continue
			if filter_index == 1 and index not in WeaponCatalog.MARKET_PRIMARY:
				continue
			if filter_index == 2 and index not in WeaponCatalog.MARKET_SECONDARY:
				continue
			if filter_index == 3 and not _owns_weapon(index):
				continue
			if filter_index == 4 and not _is_equipped(index):
				continue
			_weapon_card(index)
		if filter_index in [3, 4, 5]:
			for id: String in Kit.BLADES:
				if filter_index in [3, 5] and not Campaign.owns_blade(id):
					continue
				if filter_index == 4 and id != Campaign.equipped_blade:
					continue
				_blade_card(id)
	else:
		if page == "Inventario" and (Campaign.starter_armory or Campaign.equipped_primary_index() >= 0 or Campaign.equipped_secondary_index() >= 0 or WeaponCatalog.MARKET_SECONDARY.any(Campaign.owns_secondary)):
			_loadout_comparison()
		if page == "Inventario":
			for blade_id: String in Kit.BLADES:
				if blade_id != Kit.KNIFE and Campaign.owns_blade(blade_id):
					_blade_card(blade_id, false)
		for index in GOODS.size():
			_product(GOODS.keys()[index], index, page == "Mercado")
	_refresh()
	if page_fade and page_fade.is_valid():
		page_fade.kill()
	grid.modulate.a = 0.68
	page_fade = create_tween()
	page_fade.tween_property(grid, "modulate:a", 1.0, 0.15)


func _scroll_reset() -> void:
	scroll.scroll_vertical = 0


func _card() -> VBoxContainer:
	var frame := _panel(Color("#233431"), Color("#657667"))
	var style := frame.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_child(frame)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	frame.add_child(content)
	return content


func _product(item: String, index: int, can_buy: bool) -> void:
	var data: Array = GOODS[item]
	var content := _card()
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var emblem := TextureRect.new()
	var glyph := AtlasTexture.new()
	glyph.atlas = PRODUCT_ICONS
	glyph.region = Rect2(index * 16, 0, 16, 16)
	glyph.filter_clip = true
	emblem.texture = glyph
	emblem.custom_minimum_size = Vector2(27, 27)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(emblem)
	var name_label := _label(heading, data[0], 16, CREAM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var description := _label(content, data[3], 14, MUTED, true)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 22
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var metrics := HBoxContainer.new()
	content.add_child(metrics)
	var rank := _label(metrics, "", 13, MINT)
	rank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var price := _label(metrics, "", 13, GOLD)
	var segments := HBoxContainer.new()
	segments.add_theme_constant_override("separation", 3)
	content.add_child(segments)
	for _index in int(data[2]):
		var segment := ColorRect.new()
		segment.custom_minimum_size.y = 4
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segments.add_child(segment)
	var availability := _label(content, "", 13, MUTED, true)
	if can_buy:
		var button := _action(content, "Comprar", Action.Symbol.CONFIRM, _buy.bind(item))
		button.confirmation_sound = false
		buy_buttons[item] = button
	cards[item] = {"frame": content.get_parent(), "rank": rank, "price": price, "segments": segments, "state": availability}


func _blade_card(id: String, actionable := true) -> void:
	var data: Array = Kit.BLADES[id]
	var content := _card()
	_label(content, data[0], 16, GOLD)
	var icon := TextureRect.new()
	icon.texture = ModularArt.weapon_texture(id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size.y = 88
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(icon)
	_label(content, "+%d alcance · ×%.2f impacto · ×%.2f duración" % [data[1], data[2], data[3]], 13, MUTED, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var owned := Campaign.owns_blade(id)
	var equipped := Campaign.equipped_blade == id
	if not actionable:
		_label(content, "Equipada" if equipped else "Adquirida", 13, MINT, true)
		return
	var cost: int = data[4]
	var button := _action(content, "Equipada" if equipped else ("Equipar" if owned else "Comprar · %d cr." % cost), Action.Symbol.CONFIRM, _change_blade.bind(id))
	button.disabled = equipped or LanSession.playing or (not owned and Campaign.credits() < cost)

func _change_blade(id: String) -> void:
	if closing or page != "Armas" or Time.get_ticks_msec() - purchase_at < 450:
		return
	var owned := Campaign.owns_blade(id)
	var success := Campaign.equip_blade(id) if owned else Campaign.purchase_blade(id)
	if success:
		purchase_at = Time.get_ticks_msec()
		Sound.play(&"supplies")
		_show_page("Armas")
		arsenal_filter.grab_focus()
		_feedback("Arma blanca equipada." if owned else "Arma blanca adquirida.", MINT)
	else:
		_feedback("No se pudo guardar la operación.", WARNING)


func _weapon_card(index: int) -> void:
	var definition := WeaponCatalog.ENTRIES[index]
	var loadout := Kit.catalog_spec(index, true)
	var content := _card()
	var heading := _label(content, Kit.ACTIVE_TITLES.get(index, definition.title), 16, GOLD)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var preview := TextureRect.new()
	preview.texture = preload("res://scripts/HybridLoadout.gd").ICONS.get(index, definition.texture)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.custom_minimum_size.y = 96
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(preview)
	_add_equipped_preview(content, index)

	if not loadout.is_empty():
		var caption := "Secundaria" if Kit.slot_for_catalog(index) == Kit.SECONDARY else "Principal"
		var motion := "Automática" if loadout.get("automatic", false) else "Disparo por pulsación"
		_label(content, "%s · %s" % [caption, motion], 12, MINT, true)
	var detail := _label(content, _weapon_stats(index), 13, MUTED, true)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var state := _label(content, "", 13, MINT, true)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var button := _action(content, "", Action.Symbol.CONFIRM, _change_weapon.bind(index))
	button.confirmation_sound = false
	weapon_cards[index] = {"state": state, "button": button}


func _is_equipped(index: int) -> bool:
	var primary := Campaign.equipped_primary_index()
	if primary < 0 and Campaign.starter_armory:
		primary = WeaponCatalog.PISTOL
	return index == primary or index == Campaign.equipped_secondary_index()

func _refresh_weapons(balance_available: int) -> void:
	for index: int in weapon_cards:
		var card: Dictionary = weapon_cards[index]
		var owned := _owns_weapon(index)
		var price: int = WeaponCatalog.PRICES.get(index, 0)
		var required: int = WeaponCatalog.REQUIRED_LEVEL.get(index, 1)
		var selected := _is_equipped(index)
		var supported := Kit.slot_for_catalog(index) != Kit.HANDS
		var locked := not owned and not Campaign.weapon_available(index)
		var button: Button = card.button
		var had_focus := button.has_focus()
		button.disabled = not supported or LanSession.playing or selected or locked or (not owned and balance_available < price)
		button.text = "Equipada" if selected else ("Equipar" if owned else "Comprar · %d cr." % price)
		card.state.text = "Próximo despliegue" if selected else ("Disponible para equipar" if owned
			else ("Faltan %d créditos" % (price - balance_available) if balance_available < price else "Disponible"))
		if not supported:
			button.text = "Pendiente"
			card.state.text = "Integración híbrida pendiente"
		elif locked:
			button.text = "Bloqueada"
			card.state.text = "Vence al Megáfono Supremo" if index == WeaponCatalog.ENERGY else "Desbloquea el nivel %d" % required
		if had_focus and button.disabled:
			tabs[page].grab_focus()


func _change_weapon(index: int) -> void:
	if closing or page != "Armas" or Kit.slot_for_catalog(index) == Kit.HANDS:
		return
	var now := Time.get_ticks_msec()
	if now - purchase_at < 450:
		return
	var owned := _owns_weapon(index)
	var success: bool
	if index in WeaponCatalog.MARKET_SECONDARY:
		success = Campaign.equip_secondary(index) if owned else Campaign.buy_secondary(index)
	else:
		success = Campaign.equip_primary(index) if owned else Campaign.buy_primary(index)
	if success:
		purchase_at = now
		Sound.play(&"supplies")
		_feedback("Equipada para el próximo despliegue." if owned else "Arma adquirida.", MINT)
	else:
		_feedback("No se pudo guardar la operación.", WARNING)
	_refresh()


func _owns_weapon(index: int) -> bool:
	return Campaign.owns_secondary(index) if index in WeaponCatalog.MARKET_SECONDARY else Campaign.owns_primary(index)


class DisplayPose extends ModularArt:
	var fighter := ""
	var weapon := ""
	var clip := ""
	var frame_count := 0
	var time := 0.0

	func _process(delta: float) -> void:
		time += delta
		if frame_count > 0:
			show_candidate(fighter, clip, int(time * 7.0) % frame_count, weapon)

func _add_equipped_preview(content: VBoxContainer, index: int) -> void:
	if not Kit.ICONS.has(index):
		return
	var slot := Control.new()
	slot.custom_minimum_size.y = 86
	var art := DisplayPose.new()
	slot.add_child(art)
	content.add_child(slot)
	art.position = Vector2(78, 80)
	art.scale = Vector2(0.4, 0.4)
	art.fighter = VisualBridge.NAMES.get(Campaign.last_profile, "abelardo")
	art.clip = "p_idle" if Kit.slot_for_catalog(index) == Kit.SECONDARY else "r_idle"
	art.weapon = Kit.catalog_spec(index).get("art", "pistola" if index == WeaponCatalog.PISTOL else "rifle_dorado")
	if not art.show_candidate(art.fighter, art.clip, 0, art.weapon):
		content.remove_child(slot)
		slot.queue_free()
	else:
		art.frame_count = art.catalog.characters[art.fighter].clips[art.clip].frames.size()


func _weapon_stats(index: int) -> String:
	var cooldown: float = WeaponCatalog.ENTRIES[index].cooldown
	var cadence := "%.2f s entre disparos" % cooldown if cooldown > 0.0 else "Disparo por pulsación"
	var ammunition := "Hasta 20 cartuchos" if index in WeaponCatalog.MARKET_SECONDARY else "Munición básica ilimitada"
	var slot := Kit.slot_for_catalog(index)
	if slot != Kit.HANDS:
		var data: Dictionary = Kit.catalog_spec(index, true)
		var reach := roundi(float(data.speed) * float(data.flight))
		var traits: PackedStringArray = []
		var spread: Array = data.get("spread", [0.0])
		if spread.size() > 1:
			traits.append("%d proyectiles" % spread.size())
		if data.has("explosive"):
			traits.append("Explosión de %.0f px" % data.explosive)
		if data.has("slow"):
			traits.append("Ralentiza %.0f s" % data.slow)
		if data.has("pierce"):
			traits.append("Perfora")
		if data.has("chain"):
			traits.append("Descarga en cadena")
		var lines := PackedStringArray([
			"Daño %.2f · Alcance %d px" % [data.damage, reach],
			"Cargador %d · Reserva %d" % [data.capacity, data.reserve],
			"Recarga %.2f s · Cadencia %.2f s" % [data.reload, data.cadence],
			"%d créditos" % WeaponCatalog.PRICES.get(index, 0),
		])
		if not traits.is_empty():
			lines.insert(3, " · ".join(traits))
		return "\n".join(lines)
	return "%s\n%s · %s" % [WeaponCatalog.DETAILS[index], cadence, ammunition]


func _loadout_comparison() -> void:
	var primary := Campaign.equipped_primary_index()
	if primary < 0 and Campaign.starter_armory:
		primary = WeaponCatalog.PISTOL
	_loadout_slot("Principal", primary, "Según el protagonista")
	_loadout_slot("Secundaria", Campaign.equipped_secondary_index(), "Según los cartuchos recogidos")
	for index: int in WeaponCatalog.MARKET_PRIMARY + WeaponCatalog.MARKET_SECONDARY:
		if _owns_weapon(index) and index != primary and index != Campaign.equipped_secondary_index():
			_loadout_slot("Disponible para equipar", index, "")


func _loadout_slot(title: String, index: int, empty_text: String) -> void:
	var content := _card()
	_label(content, title, 14, GOLD)
	if index < 0:
		_label(content, empty_text, 13, MUTED, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var definition := WeaponCatalog.ENTRIES[index]
	var row := HBoxContainer.new()
	content.add_child(row)
	var emblem := TextureRect.new()
	emblem.texture = preload("res://scripts/HybridLoadout.gd").ICONS.get(index, definition.texture)
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emblem.custom_minimum_size = Vector2(54, 28)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(emblem)
	var label := _label(row, definition.title, 16, CREAM)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(content, _weapon_stats(index), 13, MUTED, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _stat(title: String, value: String) -> void:
	var content := _card()
	var heading := _label(content, title, 14, GOLD)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var detail := _label(content, value, 18, CREAM, true)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _refresh() -> void:
	var credits := Campaign.credits()
	balance.text = "%d créditos" % credits
	history.text = "%d puntos históricos" % Campaign.total_points
	_refresh_weapons(credits)
	for item in cards:
		var card := cards[item]
		var count := Campaign.rank(item)
		var maximum: int = GOODS[item][2]
		var cost := Campaign.price(item)
		var capped := count >= maximum
		var available := credits >= cost
		card.rank.text = "%d / %d" % [count, maximum]
		card.price.text = "%d cr." % cost if buy_buttons.has(item) and not capped else ""
		for index in maximum:
			card.segments.get_child(index).color = MINT if index < count else Color("#48605a")
		var state: Label = card.state
		if capped:
			state.text = "Nivel máximo"
		elif not buy_buttons.has(item):
			state.text = "Adquirido" if count > 0 else "Por adquirir"
		else:
			state.text = "Disponible" if available else "Faltan %d créditos" % (cost - credits)
		state.add_theme_color_override("font_color", WARNING if buy_buttons.has(item) and not capped and not available else MUTED)
		if buy_buttons.has(item):
			var button := buy_buttons[item]
			var had_focus := button.has_focus()
			button.disabled = capped or not available
			button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
			button.text = "Máximo" if capped else "Comprar"
			button.tooltip_text = state.text
			if had_focus and button.disabled:
				tabs[page].grab_focus()


func _buy(item: String) -> void:
	if closing or page != "Mercado" or not buy_buttons.has(item):
		return
	var now := Time.get_ticks_msec()
	if now - purchase_at < 450:
		return
	var data: Array = GOODS[item]
	if Campaign.rank(item) >= int(data[2]):
		_feedback("Ya alcanzaste el nivel máximo.", WARNING)
		return
	var cost := Campaign.price(item)
	if Campaign.credits() < cost:
		_feedback("Te faltan %d créditos para comprar." % (cost - Campaign.credits()), WARNING)
		return
	purchase_at = now
	if not Campaign.purchase(item):
		_feedback("No se pudo guardar la compra.", WARNING)
		return
	_refresh()
	_feedback("%s · rango %d adquirido" % [data[0], Campaign.rank(item)], MINT)
	Sound.play(&"ui_market_coin")
	if purchase_flash and purchase_flash.is_valid():
		purchase_flash.custom_step(1.0)
	var frame: PanelContainer = cards[item].frame
	frame.self_modulate = Color("#8ce7c0")
	purchase_flash = create_tween()
	purchase_flash.tween_property(frame, "self_modulate", Color.WHITE, 0.34)


func _feedback(message: String, color: Color) -> void:
	notice.text = message
	notice.add_theme_color_override("font_color", color)


func _input(event: InputEvent) -> void:
	if closing:
		return
	var joy := event as InputEventJoypadButton
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or (joy and joy.pressed and joy.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		close()
	elif joy and joy.pressed and joy.button_index == JOY_BUTTON_A:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused and not focused.disabled and panel.is_ancestor_of(focused):
			get_viewport().set_input_as_handled()
			focused.pressed.emit()


func close() -> void:
	if closing:
		return
	closing = true
	hide()
	get_tree().paused = was_paused
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	queue_free()

