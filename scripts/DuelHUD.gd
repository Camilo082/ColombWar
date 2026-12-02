extends CanvasLayer

const ArcadeStyle := preload("res://scripts/ArcadeMenuStyle.gd")

var players: Array[Node]
var labels: Array[Label] = []
var health_bars: Array[ProgressBar] = []
var energy_bars: Array[ProgressBar] = []
var abilities: Array[Label] = []
var refresh_left := 0.0


func configure(crew: Array[Node]) -> void:
	players = crew
	var row := HBoxContainer.new()
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 12
	row.offset_right = -12
	row.offset_top = 32
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for player in players:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", ArcadeStyle.plaque(Color("#241b2b"), Color("#c49152")))
		row.add_child(panel)
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_theme_constant_override("separation", 2)
		var strip := HBoxContainer.new()
		panel.add_child(strip)
		strip.add_child(preload("res://scripts/Roster.gd").portrait_view(player.profile_index, 44))
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(content)
		var label := Label.new()
		label.theme_type_variation = &"HudReadout"
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color("#ffdaa3"))
		content.add_child(label)
		labels.append(label)
		health_bars.append(_bar(content, Color("#cf564f"), 8))
		energy_bars.append(_bar(content, Color("#76c7c5"), 5))
		var ability := Label.new()
		ability.theme_type_variation = &"HudReadout"
		ability.add_theme_font_size_override("font_size", 11)
		content.add_child(ability)
		abilities.append(ability)
	_refresh()


func _bar(parent: Control, ink: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.001
	bar.max_value = 1.0
	bar.custom_minimum_size.y = height
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#19151e")
	background.border_color = Color("#8c6439")
	background.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ink
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func _process(delta: float) -> void:
	refresh_left -= delta
	if refresh_left <= 0.0:
		refresh_left = 0.05
		_refresh()


func _refresh() -> void:
	for slot in players.size():
		var player = players[slot]
		var side: int = player.duel_team
		var score: int = Campaign.duel_round_wins[side] if side < Campaign.duel_round_wins.size() else 0
		var team := " E%d" % (side + 1) if Campaign.duel_team_mode else ""
		labels[slot].text = "J%d%s  %s   %d/%d" % [slot + 1, team, player.profile.title, score, Campaign.duel_round_target]
		health_bars[slot].value = (player.health - player.partial_damage_fifths / 5.0) / player.max_health
		energy_bars[slot].value = player.combat_energy
		abilities[slot].text = "HABILIDAD  %ds" % ceili(player.ability_left) if player.ability_left > 0 else "HABILIDAD  LISTA"
		abilities[slot].modulate = Color("#aac1cc") if player.ability_left > 0 else Color("#91efd1")
