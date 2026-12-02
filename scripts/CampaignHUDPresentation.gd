extends Node

const SkillIcon := preload("res://scripts/CharacterSkillIcon.gd")
const Weapons := preload("res://scripts/WeaponCatalog.gd")
const Roster := preload("res://scripts/Roster.gd")
const ART := "res://assets/levels/congreso_art/pieces/"
var textures: Dictionary[String, Texture2D] = {}
var stage: Node
var portrait: TextureRect
var player_name: Label
var ability_status: Label
var ability_binding: Label
var loadout_hint: Label
var skill_hint: Control
var health_text: Label
var recharge: ProgressBar
var coin: Control
var medals: Label
var detail: Label
var objective: Label
var previous_health := -1.0
var previous_medals := -1
var previous_cooldown := 0.0
var previous_active := false
var health_motion: Tween
var portrait_flash: Tween
var skill_flash: Tween
var coin_flash: Tween
var skill_icon: Control
var firmes_icon: TextureRect
var weapon_status: Label
var weapon_icon: TextureRect
var health_fill: ProgressBar
var shown_profile := -1
var slot_label: Label
var slot_detail_label: Label
var primary_label: Label
var secondary_weapon_label: Label
var secondary_icon: TextureRect
var ammo: Label
var mission_detail: Label
var detail_text := ""
var detail_motion: Tween
var weapon_motion: Tween
var ammo_motion: Tween
var previous_ammo := -1
var weapon_key := Vector3i(-1, -1, -1)
var boss_track: ProgressBar
var boss_caption: Label
var boss_root: Control
var boss_source: CanvasItem
var boss_motion: Tween
var shown_boss_health := -1
const BRASS := Color("#e4bd7b")
const SHADOW := Color("#171721")


func _ready() -> void:
	stage = get_parent().get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_install_hud()


func _texture(key: String) -> Texture2D:
	if not textures.has(key):
		textures[key] = load(ART + key + ".png") as Texture2D
	return textures[key]


func _install_hud() -> void:
	var hud := get_parent()
	for path in ["ScoreStatus", "AmmoStatus", "MissionStatus"]:
		(hud.get_node(path) as CanvasLayer).layer = 2
	var overlay := CanvasLayer.new()
	overlay.layer = 1
	hud.add_child(overlay)
	var left := Control.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(left)
	left.position = Vector2(16, 12)
	left.draw.connect(_draw_crest.bind(left))
	portrait = _icon(left, "portrait", Rect2(4, 1, 44, 48))
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_name = _label(left, "", Rect2(58, 0, 175, 20), 16)
	health_fill = _bar(left, Rect2(58, 23, 143, 8), Color("#80d5a9"))
	health_text = _label(left, "", Rect2(58, 34, 91, 18), 12)
	hud.get_node("HealthHUD/Hearts").hide()

	firmes_icon = _icon(left, "ability", Rect2(227, 7, 24, 24))
	skill_icon = SkillIcon.new()
	skill_icon.position = firmes_icon.position
	skill_icon.scale = Vector2.ONE * 0.68
	skill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(skill_icon)
	ability_binding = _label(left, "", Rect2(258, 1, 110, 16), 10)
	ability_binding.name = "AbilityBinding"
	ability_binding.clip_text = true
	ability_status = _label(left, "", Rect2(258, 16, 114, 17), 12)
	recharge = _bar(left, Rect2(258, 38, 100, 4), BRASS)
	skill_hint = Control.new()
	skill_hint.position = Vector2(224, 0)
	skill_hint.size = Vector2(140, 45)
	skill_hint.mouse_filter = Control.MOUSE_FILTER_PASS
	left.add_child(skill_hint)

	weapon_icon = _icon(left, "weapon", Rect2(1, 61, 33, 17))
	secondary_icon = _icon(left, "weapon", Rect2(179, 61, 33, 17))
	for icon in [weapon_icon, secondary_icon]:
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slot_label = _label(left, "PRINCIPAL", Rect2(39, 55, 130, 13), 9)
	slot_detail_label = _label(left, "SECUNDARIA", Rect2(217, 55, 140, 13), 9)
	primary_label = _label(left, "", Rect2(39, 68, 140, 16), 11)
	secondary_weapon_label = _label(left, "", Rect2(217, 68, 149, 16), 11)
	primary_label.clip_text = true
	secondary_weapon_label.clip_text = true
	_place_status(hud, "ScoreStatus/Lives", Rect2(173, 46, 78, 17), 12)
	_place_status(hud, "AmmoStatus/Counter", Rect2(55, 101, 195, 17), 12)
	_place_status(hud, "AmmoStatus/Grenades", Rect2(233, 101, 145, 17), 12)
	ammo = hud.get_node("AmmoStatus/Counter")
	loadout_hint = _label(left, "", Rect2(39, 89, 168, 16), 10)
	loadout_hint.add_theme_color_override("font_color", Color("#e3cc9e"))
	var pickup := ammo.get_node("PickupMessage") as Label
	pickup.position = Vector2(0, 21)
	pickup.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	var right := Control.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(right)
	right.draw.connect(_draw_mission_rule.bind(right))
	coin = Control.new()
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.size = Vector2(13, 13)
	right.add_child(coin)
	coin.draw.connect(_draw_medal)
	medals = _label(right, "", Rect2(20, 54, 250, 18), 12)
	medals.name = "Medals"
	var pause := Button.new()
	pause.text = "Ⅱ"
	pause.position = Vector2(274, 1)
	pause.custom_minimum_size = Vector2(29, 27)
	pause.focus_mode = Control.FOCUS_NONE
	pause.disabled = LanSession.playing
	pause.tooltip_text = "Pausa"
	pause.pressed.connect(_pause_from_hud)
	pause.add_theme_stylebox_override("normal", _style(SHADOW, BRASS))
	pause.add_theme_stylebox_override("hover", _style(Color("#503c36"), BRASS.lightened(0.30)))
	pause.add_theme_stylebox_override("pressed", _style(Color("#181218"), BRASS.darkened(0.23)))
	right.add_child(pause)
	_place_status(hud, "ScoreStatus/Points", Rect2(0, 12, 259, 20), 15)
	_place_status(hud, "ScoreStatus/Combo", Rect2(0, 115, 259, 20), 12)
	_place_status(hud, "MissionStatus/Message", Rect2(0, 38, 301, 35), 12)
	objective = hud.get_node("MissionStatus/Message") as Label
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	mission_detail = hud.get_node("MissionStatus/Secondary")
	_place_status(hud, "MissionStatus/Secondary", Rect2(0, 89, 301, 34), 11)
	mission_detail.self_modulate.a = 0.0
	# The stage still writes the full mission text to its original label.
	# A short-lived copy shows only the secondary detail.
	detail = _label(right, "", Rect2(0, 73, 300, 30), 11)
	detail.name = "MissionDetail"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.modulate.a = 0.0

	boss_root = Control.new()
	boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(boss_root)
	boss_root.draw.connect(_draw_boss_trim)
	boss_caption = _label(boss_root, "", Rect2(-205, 0, 410, 23), 13)
	boss_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_track = _bar(boss_root, Rect2(-177, 24, 354, 8), Color("#a35659"))
	boss_root.hide()
	if is_instance_valid(stage.finish_enemy):
		boss_source = stage.finish_enemy.get_node_or_null("HealthBar")
		if boss_source != null:
			boss_source.modulate.a = 0.0
	var align := func() -> void:
		var view := get_viewport().get_visible_rect().size
		right.position = Vector2(view.x - 321, 12)
		hud.get_node("ScoreStatus/Points").position.x = right.position.x
		hud.get_node("ScoreStatus/Combo").position.x = right.position.x
		objective.position.x = right.position.x
		boss_root.position = Vector2(roundf(view.x / 2.0), view.y - (48.0 if stage.crew.size() == 1 else 157.0))
	get_viewport().size_changed.connect(align)
	align.call()
	if stage.crew.size() == 1:
		stage.get_node("CrewStatus").hide()
	_refresh_hud()


func _draw_crest(control: Control) -> void:
	_ribbon(control, Rect2(-6, -5, 394, 56))
	_ribbon(control, Rect2(-6, 51, 394, 56))
	var rim := PackedVector2Array([Vector2(9, 0), Vector2(43, 0), Vector2(51, 8), Vector2(51, 36),
		Vector2(42, 47), Vector2(26, 53), Vector2(9, 47), Vector2(1, 36), Vector2(1, 8)])
	control.draw_colored_polygon(rim, Color("#24191f"))
	rim.append(rim[0])
	control.draw_polyline(rim, BRASS, 1)
	control.draw_line(Vector2(58, 20), Vector2(204, 20), BRASS.darkened(0.32))
	control.draw_line(Vector2(6, 57), Vector2(357, 57), BRASS.darkened(0.41))
	_diamond(control, Vector2(207, 20), 3.0)
	_diamond(control, Vector2(358, 57), 3.0)


func _draw_mission_rule(control: Control) -> void:
	_ribbon(control, Rect2(-8, -5, 330, 111))
	control.draw_line(Vector2(0, 21), Vector2(263, 21), BRASS.darkened(0.42))
	_diamond(control, Vector2(263, 21), 3.0)


func _ribbon(control: Control, region: Rect2) -> void:
	var left := region.position
	var right := region.end
	var tail := minf(22.0, region.size.x * 0.22)
	var points := PackedVector2Array([left, Vector2(right.x - tail, left.y), Vector2(right.x, left.y + 8),
		Vector2(right.x - 3, right.y - 8), Vector2(right.x - tail, right.y), Vector2(left.x, right.y)])
	var ink := Color(SHADOW, 0.94)
	var faded := Color(SHADOW, 0.78)
	control.draw_polygon(points, PackedColorArray([ink, ink, faded, faded, ink, ink]))
	control.draw_polyline(points, Color(BRASS, 0.38), 1.0)


func _draw_medal() -> void:
	var ribbon := PackedVector2Array([Vector2(2, 0), Vector2(5, 0), Vector2(7, 4), Vector2(10, 0), Vector2(13, 0), Vector2(10, 6), Vector2(5, 6)])
	coin.draw_colored_polygon(ribbon, Color("#8b4f57"))
	coin.draw_circle(Vector2(7, 8), 5.0, SHADOW)
	coin.draw_arc(Vector2(7, 8), 4.0, 0, TAU, 8, BRASS, 1)
	_diamond(coin, Vector2(7, 8), 2.5)


func _draw_boss_trim() -> void:
	_ribbon(boss_root, Rect2(-195, -2, 397, 38))
	for sign_x in [-1.0, 1.0]:
		_diamond(boss_root, Vector2(sign_x * 188, 28), 5.0)
		boss_root.draw_line(Vector2(sign_x * 176, 28), Vector2(sign_x * 192, 28), BRASS)


func _diamond(control: Control, at: Vector2, radius: float) -> void:
	control.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0)]), BRASS)


func _pause_from_hud() -> void:
	if not stage.completed and not LanSession.playing:
		stage.get_node("StageHUD/RunMenu").toggle_pause()

func _place_status(hud: Node, path: String, region: Rect2, font_size := 14) -> void:
	var label := hud.get_node(path) as Label
	label.theme_type_variation = &"HudReadout"
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.position = region.position
	label.size = region.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", SHADOW)
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _icon(parent: Node, key: String, region: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	icon.texture = _texture(key)
	icon.position = region.position
	icon.size = region.size
	return icon


func _label(parent: Control, caption: String, region: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"HudReadout"
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", SHADOW)
	label.add_theme_constant_override("outline_size", 6)
	label.position = region.position
	label.size = region.size
	label.add_theme_color_override("font_color", Color("#fff1d8"))
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _bar(parent: Control, region: Rect2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_font_size_override("font_size", 1)
	bar.step = 0.01
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := _style(Color("#19151e"), Color("#b58e54"))
	track.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("background", track)
	var fill := _style(color, color.lightened(0.30))
	fill.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	bar.position = region.position
	bar.size = region.size
	return bar


func _refresh_hud() -> void:
	var player = stage.get_node_or_null("Player")
	if not is_instance_valid(player):
		return
	var profile = player.profile
	if shown_profile != player.profile_index:
		shown_profile = player.profile_index
		portrait.texture = Roster.portrait(shown_profile)
		player_name.text = profile.title.to_upper()
	_update_weapons(player)
	_update_objectives()
	_update_boss()
	_update_health(player)
	_update_ability(player)
	var medals: int = stage.secondary_medals
	if previous_medals >= 0 and medals > previous_medals:
		if coin_flash != null and coin_flash.is_valid():
			coin_flash.kill()
		coin.pivot_offset = coin.size / 2.0
		coin.scale = Vector2(1.4, 1.4)
		coin.modulate = Color(1.4, 1.2, 0.64)
		coin_flash = coin.create_tween().set_parallel()
		coin_flash.tween_property(coin, "scale", Vector2.ONE, 0.23)
		coin_flash.tween_property(coin, "modulate", Color.WHITE, 0.23)
	previous_medals = medals


func _update_weapons(player: Node) -> void:
	ammo.self_modulate.a = 0.0 if player.campaign_hybrid else 1.0
	loadout_hint.visible = player.campaign_hybrid
	if player.campaign_hybrid:
		weapon_key = Vector3i(-1, -1, -1)
		slot_label.text = ["DESARMADO", "PRINCIPAL", "SECUNDARIA", "ARMA BLANCA"][player.hybrid.mode]
		slot_detail_label.text = "ENERGÍA"
		primary_label.text = player.weapon_title()
		primary_label.tooltip_text = primary_label.text
		primary_label.modulate = Color.WHITE
		weapon_icon.texture = player.weapon_texture()
		secondary_icon.texture = null
		var ready: bool = player.combat_energy >= 0.95 and player.ability_left <= 0.0
		secondary_weapon_label.text = "%d%%%s" % [roundi(player.combat_energy * 100), " · TÉCNICA LISTA" if ready else ""]
		var cycle := "RB" if player.controls.using_pad else OS.get_keycode_string(Campaign.key_for(&"weapon_cycle"))
		loadout_hint.text = "%s Equipo · ↓+%s Recarga" % [cycle, cycle]
		return
	slot_label.text = "PRINCIPAL"
	slot_detail_label.text = "SECUNDARIA"
	var secondary: int = -1
	if player.special_weapon > 0:
		secondary = Weapons.MARKET_SECONDARY[player.special_weapon - 1]
	var active: int = player._weapon_art_index()
	var key := Vector3i(player.base_weapon, secondary, active)
	if weapon_key != key:
		weapon_key = key
		var primary := Weapons.ENTRIES[key.x]
		primary_label.text = primary.title
		primary_label.tooltip_text = primary.title
		weapon_icon.texture = primary.texture
		secondary_weapon_label.text = Weapons.ENTRIES[secondary].title if secondary >= 0 else "Sin equipar"
		secondary_icon.texture = Weapons.ENTRIES[secondary].texture if secondary >= 0 else null
		var muted := Color("#b9a8a0")
		primary_label.modulate = Color.WHITE if active == key.x else muted
		secondary_weapon_label.modulate = Color.WHITE if active == secondary else muted
		if weapon_motion != null and weapon_motion.is_valid():
			weapon_motion.kill()
		for icon in [weapon_icon, secondary_icon]:
			icon.scale = Vector2.ONE
			icon.modulate.a = 1.0
		var current := weapon_icon if active == key.x else secondary_icon
		current.scale = Vector2.ONE * 1.12
		current.modulate.a = 0.64
		weapon_motion = current.create_tween().set_parallel()
		weapon_motion.tween_property(current, "scale", Vector2.ONE, 0.15)
		weapon_motion.tween_property(current, "modulate:a", 1.0, 0.15)
	if player.special_ammo > previous_ammo and previous_ammo >= 0:
		if ammo_motion != null and ammo_motion.is_valid():
			ammo_motion.kill()
		ammo.modulate = Color("#f5db9e")
		ammo_motion = ammo.create_tween()
		ammo_motion.tween_property(ammo, "modulate", Color.WHITE, 0.28)
	previous_ammo = player.special_ammo


func _update_objectives() -> void:
	var lines := mission_detail.text.split("\n", false, 1)
	medals.text = lines[0] if not lines.is_empty() else ""
	var row := ceilf(objective.get_line_height() * objective.get_line_count()) + 31.0
	medals.position.y = row
	coin.position.y = row + 2.0
	detail.position.y = row + 19.0
	var next := lines[1] if lines.size() > 1 else ""
	if next == detail_text:
		return
	detail_text = next
	detail.text = next
	if detail_motion != null and detail_motion.is_valid():
		detail_motion.kill()
	detail_motion = detail.create_tween()
	detail_motion.tween_property(detail, "modulate:a", 1.0, 0.15)
	detail_motion.tween_interval(3.0)
	detail_motion.tween_property(detail, "modulate:a", 0.0, 0.30)


func _update_boss() -> void:
	if not is_instance_valid(boss_source) or not boss_source.visible:
		boss_root.hide()
		shown_boss_health = -1
		return
	var boss = stage.finish_enemy
	boss_root.show()
	boss_caption.text = boss.boss_label.text
	boss_track.max_value = maxi(1, boss.max_health)
	if boss.hit_points == shown_boss_health:
		return
	if boss_motion != null and boss_motion.is_valid():
		boss_motion.kill()
	if shown_boss_health < 0:
		boss_track.value = boss.hit_points
	else:
		boss_motion = boss_track.create_tween()
		boss_motion.tween_property(boss_track, "value", boss.hit_points, 0.19)
	shown_boss_health = boss.hit_points


func _update_health(player: Node) -> void:
	var health := maxf(0, player.health - float(player.partial_damage_fifths) / 5.0)
	var maximum: int = player.max_health
	if is_equal_approx(health, previous_health) and health_fill.max_value == maximum:
		return
	health_fill.max_value = maximum
	var amount := str(roundi(health)) if is_equal_approx(health, roundf(health)) else String.num(health, 1)
	health_text.text = "VIDA   %s / %d" % [amount, maximum]
	health_fill.add_theme_stylebox_override("fill", _style(Color("#ef756f") if health <= 1.5 else Color("#80d5a9"), Color.TRANSPARENT))
	var resting := Color.WHITE if health > 0.0 else Color("#746879")
	if previous_health < 0.0:
		health_fill.value = health
		portrait.modulate = resting
	else:
		if health_motion != null and health_motion.is_valid():
			health_motion.kill()
		health_motion = health_fill.create_tween()
		health_motion.tween_property(health_fill, "value", health, 0.16)
		_flash_portrait(Color("#ff6965") if health < previous_health else Color("#89eba3"), resting)
	previous_health = health


func _flash_portrait(color: Color, resting: Color) -> void:
	if portrait_flash != null and portrait_flash.is_valid():
		portrait_flash.kill()
	portrait.modulate = color
	portrait_flash = portrait.create_tween()
	portrait_flash.tween_property(portrait, "modulate", resting, 0.27)


func _update_ability(player: Node) -> void:
	var shortcut := "Y" if player.controls.using_pad else OS.get_keycode_string(Campaign.key_for(&"ability"))
	ability_binding.text = "HABILIDAD · %s" % shortcut
	var state: String = player.ability_status()
	var active := state.begins_with("Activo")
	var ready: bool = player.ability_left <= 0.0
	ability_status.text = state if active or ready else "Recarga %s" % state
	skill_hint.tooltip_text = player.profile.ability_name
	if player.boost_left > 0.0:
		skill_hint.tooltip_text += "\nMejora %.0f s" % ceilf(player.boost_left)
	var available: bool = (ready or active) and player.health > 0
	ability_status.modulate = Color("#ffeab2") if available else Color("#ceadb2")
	recharge.max_value = maxf(player.profile.cooldown, 1.0)
	recharge.value = recharge.max_value - player.ability_left
	skill_icon.visible = player.profile.visual_theme in [&"petro", &"uribe"]
	firmes_icon.visible = not skill_icon.visible
	firmes_icon.modulate.a = 1.0 if available else 0.48
	var intensity := 1.0 if available else 0.43
	if skill_icon.glyph != player.profile.visual_theme or skill_icon.intensity != intensity:
		skill_icon.glyph = player.profile.visual_theme
		skill_icon.intensity = intensity
		skill_icon.queue_redraw()
	if player.health > 0 and ((active and not previous_active) or (not previous_active and player.ability_left > previous_cooldown + 0.1)):
		var icon: Control = skill_icon if skill_icon.visible else firmes_icon
		if skill_flash != null and skill_flash.is_valid():
			skill_flash.kill()
		icon.self_modulate = Color(1.5, 1.12, 1.24) if player.profile.visual_theme == &"petro" else Color(1.7, 1.34, 0.65)
		skill_flash = icon.create_tween()
		skill_flash.tween_property(icon, "self_modulate", Color.WHITE, 0.32)
		_flash_portrait(Color(1.5, 1.27, 0.74), Color.WHITE)
	previous_active = active
	previous_cooldown = player.ability_left


func _process(_delta: float) -> void:
	if portrait != null:
		_refresh_hud()
