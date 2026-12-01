extends Control

const Roster := preload("res://scripts/Roster.gd")
const GOLD := Color("#efc98d")
const PAPER := Color("#fff1d3")
const INK := Color("#152321f5")
const COLORS := [Color("#8bdbcb"), Color("#f4a068"), Color("#b9d47f"), Color("#ceafec")]

var crew: Array[Node]
var clock := ""
var round_number := 1
var portraits: Array[Texture2D] = []

func configure(players: Array[Node]) -> void:
	crew = players
	portraits.clear()
	round_number = 1 + _wins()
	mouse_filter = MOUSE_FILTER_IGNORE
	for member in crew:
		portraits.append(Roster.portrait(member.profile_index))
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if crew.is_empty():
		return
	var middle := floorf(size.x * 0.5)
	var plate := Rect2(middle - 52, 10, 104, 81)
	draw_rect(plate.grow(2), Color("#624e35"))
	draw_rect(plate, INK)
	_center("RONDA %d" % round_number, plate, 25, 11, GOLD)
	_center(clock, plate, 53, 24 if clock.length() < 7 else 11, PAPER)
	draw_rect(Rect2(middle - 15, 63, 30, 2), GOLD)
	var per_side := ceili(crew.size() * 0.5)
	var card_width := floorf((middle - 75) / per_side) - 6.0
	for slot in crew.size():
		var from_left := slot < per_side
		var column := slot if from_left else slot - per_side
		var right_count := crew.size() - per_side
		var x := 12.0 + column * (card_width + 6) if from_left else size.x - 12.0 - right_count * (card_width + 6) + 6.0 + column * (card_width + 6)
		_fighter(slot, Rect2(x, 12, card_width, 80), from_left)

func _wins() -> int:
	var total := 0
	for score in Campaign.duel_round_wins:
		total += score
	return total

func _fighter(slot: int, card: Rect2, from_left: bool) -> void:
	var member = crew[slot]
	var side: int = int(member.duel_team)
	var color: Color = COLORS[posmod(side, COLORS.size())]
	var face_x := card.position.x if from_left else card.end.x - 52
	var face := Rect2(face_x, card.position.y, 52, 60)
	var x := card.position.x + (58 if from_left else 4)
	var width := card.size.x - 62
	draw_rect(Rect2(card.position + Vector2(0, 4), card.size), Color("#081513a8"))
	draw_rect(card, INK)
	draw_rect(Rect2(card.position, Vector2(card.size.x, 2)), color)
	draw_rect(face.grow(-2), Color("#344740"))
	draw_texture_rect(portraits[slot], Rect2(face.position + Vector2(2, 6), Vector2(48, 48)), false)
	var team := " E%d" % (side + 1) if Campaign.duel_team_mode else ""
	if Campaign.duel_lives > 1 and not LanSession.versus_playing and not Campaign.duel_training:
		team += " · V%d" % member.duel_lives_left
	var identity := "J%d%s %s" % [slot + 1, team, member.profile.title.to_upper()]
	draw_string(get_theme_default_font(), Vector2(x, 29), identity, HORIZONTAL_ALIGNMENT_LEFT, width, 13, PAPER)
	var health: float = (member.health - member.partial_damage_fifths / 5.0) / member.max_health
	var track := Rect2(x, 35, width, 13)
	_meter(track, health, Color("#f27854"), from_left)
	for section in range(1, member.max_health):
		draw_rect(Rect2(track.position + Vector2(floorf(width * section / member.max_health), 0), Vector2(1, 13)), INK)
	_meter(Rect2(x, 51, width, 4), member.combat_energy, Color("#62ddd1"), from_left)
	var status := "LISTA" if member.ability_left <= 0 else "%ds" % ceili(member.ability_left)
	if member.firmes_left > 0.0:
		status = "%ds ACT." % ceili(member.firmes_left)
	for slot_marker in 4:
		var selected: bool = member.hybrid.mode == slot_marker
		draw_rect(Rect2(x + slot_marker * 7, 56, 5, 2), GOLD if selected else Color("#52635a"))
	var equipment: String = member.hybrid.status()
	var combat := "DEF. LISTA" if member.combat_energy >= 0.95 and member.ability_left <= 0.0 else "HAB. " + status
	if member.hybrid.reload_left > 0.0 and member.hybrid.armed():
		var reload_time: float = member.hybrid.spec(member.hybrid.mode).reload
		_meter(Rect2(x, 70, width, 3), 1.0 - member.hybrid.reload_left / reload_time, GOLD, from_left)
	elif member.guarding:
		combat += " · GUARDIA"
	elif member.duel_combo_display >= 2 and member.duel_combo_display_left > 0.0:
		combat += " · x%d" % member.duel_combo_display
	draw_string(get_theme_default_font(), Vector2(x, 68), equipment, HORIZONTAL_ALIGNMENT_LEFT, width, 11, PAPER)
	var status_width := maxf(10.0, width - mini(Campaign.duel_round_target, 5) * 7 - 6)
	draw_string(get_theme_default_font(), Vector2(x, 84), combat, HORIZONTAL_ALIGNMENT_LEFT, status_width, 10, color)
	var wins: int = Campaign.duel_round_wins[side] if side >= 0 and side < Campaign.duel_round_wins.size() else 0
	for pip in mini(Campaign.duel_round_target, 5):
		draw_rect(Rect2(x + width - 5 - pip * 7, 78, 5, 5), color if pip < wins else Color("#52635a"))

func _meter(rect: Rect2, fraction: float, fill: Color, from_left: bool) -> void:
	draw_rect(rect, Color("#354441"))
	var length := floorf(rect.size.x * clampf(fraction, 0, 1))
	var x := rect.position.x if from_left else rect.end.x - length
	draw_rect(Rect2(x, rect.position.y, length, rect.size.y), fill)
	draw_rect(Rect2(x, rect.position.y, length, 2), fill.lightened(0.33))

func _center(value: String, rect: Rect2, y: float, font_size: int, color: Color) -> void:
	draw_string(get_theme_default_font(), Vector2(rect.position.x, y), value, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, color)

