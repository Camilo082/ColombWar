extends CanvasLayer

var players: Array[Node] = []
var labels: Array[Label] = []
var refresh_left: float = 0.0


func configure(crew: Array[Node]) -> void:
	players = crew
	for index in range(players.size()):
		var label := Label.new()
		var right := index % 2 == 1
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT)
		label.offset_left = -342.0 if right else 24.0
		label.offset_right = -24.0 if right else 342.0
		label.offset_top = -63.0 - 62.0 * floorf(index / 2.0)
		label.offset_bottom = label.offset_top + 49.0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color", players[index].profile.accent)
		label.add_theme_color_override("font_outline_color", Color(0.055, 0.10, 0.15))
		label.add_theme_constant_override("outline_size", 5)
		add_child(label)
		labels.append(label)
	_refresh()


func _process(delta: float) -> void:
	refresh_left -= delta
	if refresh_left <= 0.0:
		refresh_left = 0.10
		_refresh()


func _refresh() -> void:
	for index in range(players.size()):
		var player = players[index]
		var ability: String = player.ability_status()
		var weapon: String = player.weapon_title()
		var extras := ""
		if index > 0:
			extras = " · %d/%d ♥ · Mun. %d · G %d" % [player.health, player.max_health, player.special_ammo, player.grenades]
			if not LanSession.playing and player.controls.locked_slot and player.controls.assigned_joypad < 0:
				extras += " · Teclado" if index == 1 else " · Conecta mando"
		if player.boost_left > 0.0:
			extras += " · Mejora %.0f s" % ceilf(player.boost_left)
		labels[index].text = "J%d · %s%s\n%s  /  %s: %s" % [index + 1, player.profile.title, extras, weapon, player.profile.ability_name, ability]
