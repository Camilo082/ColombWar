extends CanvasLayer

const Style := preload("res://scripts/ArcadeMenuStyle.gd")

var players: Array[Node] = []
var titles: Array[Label] = []
var labels: Array[Label] = []
var refresh_left: float = 0.0


func configure(crew: Array[Node]) -> void:
	if crew.size() < 2:
		set_process(false)
		return
	players = crew
	var row: HBoxContainer
	if players.size() > 2:
		row = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.offset_left = 14.0
		row.offset_right = -14.0
		row.offset_top = -76.0
		row.offset_bottom = -10.0
	for index in range(players.size()):
		var card := PanelContainer.new()
		if row != null:
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(card)
		else:
			var right := index == 1
			var anchor := Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT
			add_child(card)
			card.set_anchors_and_offsets_preset(anchor)
			card.offset_left = -318.0 if right else 14.0
			card.offset_right = -14.0 if right else 318.0
			card.offset_top = -76.0
			card.offset_bottom = -10.0
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var accent: Color = players[index].profile.accent
		card.add_theme_stylebox_override("panel", Style.plaque(Color("#161520eb"), accent.darkened(0.3)))
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_theme_constant_override("separation", 1)
		card.add_child(stack)
		var title := Label.new()
		title.theme_type_variation = &"HudReadout"
		var label := Label.new()
		for line in [title, label]:
			line.add_theme_font_size_override("font_size", 12 if row != null else 13)
			line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stack.add_child(line)
		title.add_theme_color_override("font_color", accent.lightened(0.28))
		label.add_theme_color_override("font_color", Color("#f4e6d5"))
		titles.append(title)
		labels.append(label)
	_refresh()


func _process(delta: float) -> void:
	refresh_left -= delta
	if refresh_left <= 0.0:
		refresh_left = 0.10
		_refresh()


func _refresh() -> void:
	var connected := Input.get_connected_joypads()
	for index in range(players.size()):
		var player = players[index]
		var ability: String = player.ability_status()
		var weapon: String = player.weapon_title()
		var extras := ""
		if not LanSession.playing and player.controls.locked_slot:
			var device: int = player.controls.assigned_joypad
			if device >= 0:
				extras = " · Mando %d" % (device + 1) if connected.has(device) else " · Mando desconectado"
			elif index < 2:
				extras = " · Teclado"
			else:
				extras = " · Conecta mando"
		if player.boost_left > 0.0:
			extras += " · Mejora %.0f s" % ceilf(player.boost_left)
		titles[index].text = "J%d  %s%s" % [index + 1, player.profile.title, extras]
		var supplies := "Vida %d/%d · Energía %d%% · G %d" % [
			player.health, player.max_health, roundi(player.combat_energy * 100.0), player.grenades
		]
		if not player.campaign_hybrid:
			supplies += " · Mun. %d" % player.special_ammo
		var detail := "%s: %s" % [player.profile.ability_name, ability] if players.size() == 2 else "Hab. %s" % ability
		labels[index].text = "%s\n%s · %s" % [supplies, weapon, detail]
