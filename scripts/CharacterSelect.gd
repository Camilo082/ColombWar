extends Control

const PlayerControls := preload("res://scripts/PlayerControls.gd")
const DuelMasterArt := preload("res://scripts/DuelMasterArt.gd")

const Roster = preload("res://scripts/Roster.gd")
const ArcadeStyle = preload("res://scripts/ArcadeMenuStyle.gd")
const MENU_THEME := preload("res://assets/ui/arcade/ArcadeTheme.tres")
const SKILL_DESCRIPTIONS := [
	"Aumenta temporalmente el daño, la cadencia y la resistencia.",
	"Una onda de corazones empuja y ralentiza a los enemigos.",
	"Un escudo temporal reduce el daño recibido y permite contraatacar.",
	"Guardia ágil y avance corto.",
	"Onda a media distancia y salto alto.",
]


const PLAZA := preload("res://assets/levels/campaign_art/estacion_panorama.png")
const SHADOW := preload("res://assets/ui/menu/sombra_elipse.png")
const ITEMS := preload("res://assets/ui/arcade/productos.png")
const SkillIcon := preload("res://scripts/CharacterSkillIcon.gd")
const GOLD := Color("#f3c77d")
const IVORY := Color("#fff0d7")
const MUTED := Color("#bad0c9")

var menu_window: Window
var previous_aspect: Window.ContentScaleAspect
var selected := 0
var chosen: Array[int] = []
var profile_ids := Roster.PROFILES.keys()
var cards: Array[ArcadeButton] = []
var portraits: Array[TextureRect] = []
var carousel: HBoxContainer
var confirm_button: ArcadeButton
var back_button: ArcadeButton
var preview_button: ArcadeButton
var ultimate_button: ArcadeButton
var ability_demo: PanelContainer
var tournament_alias: LineEdit
var tournament_names: Array[String] = []
var tournament_stage: OptionButton
var heading: Label
var help: Label
var stick_directions: Dictionary = {}
var round_time: SpinBox
var round_config: VBoxContainer
var duel_players: SpinBox
var duel_rounds: SpinBox
var duel_mode: OptionButton
var duel_team_choice: OptionButton
var duel_device: OptionButton
var duel_cpu_level: OptionButton
var duel_kit: OptionButton
var duel_stocks: SpinBox
var duel_supplies: OptionButton
var duel_abilities: CheckButton
var duel_grenades: CheckButton
var selected_teams: Array[int] = []
var selected_devices: Array[int] = []
var campaign_devices: Array[int] = []
var confirming_campaign_pad := false
var nameplate: Label
var stats_panel: PanelContainer
var stat_values: Array[Label] = []
var stat_bars: Array[ProgressBar] = []
var skill_name: Label
var skill_desc: Label
var special_icon: Control
var ability_texture: TextureRect
var showcase: AnimatedSprite2D
var master_showcase: TextureRect
var art_caption: Label
var showcase_ground_offset := 17.0
var entry: Tween
var entry_offset := 0.0
var light: GradientTexture2D
var ambient_time := 0.0


func _ready() -> void:
	menu_window = get_window()
	previous_aspect = menu_window.content_scale_aspect
	menu_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	theme = MENU_THEME
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	light = _make_spotlight()
	heading = _label(self, "SELECCIÓN DE PERSONAJE", 14, GOLD)
	heading.theme_type_variation = &"GothicHeading"
	nameplate = _label(self, "", 43, IVORY)
	nameplate.add_theme_font_override("font", preload("res://assets/ui/r15/cinzel.ttf"))
	nameplate.add_theme_color_override("font_outline_color", Color("#161321"))
	nameplate.add_theme_constant_override("outline_size", 5)
	help = _label(self, "", 13, IVORY, true)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	showcase = AnimatedSprite2D.new()
	showcase.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(showcase)
	master_showcase = _texture(self, null)
	master_showcase.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	master_showcase.hide()
	art_caption = _label(self, "", 10, MUTED, true)
	art_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_button = _action("VER HABILIDAD", ArcadeButton.Symbol.PLAY, _preview_ability)
	preview_button.confirmation_sound = false
	preview_button.add_theme_font_size_override("font_size", 13)
	ultimate_button = _action("VER DEFINITIVA", ArcadeButton.Symbol.PLAY, _preview_ability.bind(true))
	ultimate_button.confirmation_sound = false
	ultimate_button.add_theme_font_size_override("font_size", 13)
	_build_details()
	if Campaign.duel_requested:
		round_config = VBoxContainer.new()
		round_config.add_theme_constant_override("separation", 4)
		add_child(round_config)
		var match_options := _settings_row()
		var player_options := _settings_row()
		round_time = _setting(match_options, "Segundos", 30, 300, Campaign.duel_time)
		round_time.custom_minimum_size.x = 85
		duel_players = _setting(match_options, "Jug.", 2, 4, Campaign.duel_count)
		duel_players.value_changed.connect(_duel_count_changed)
		duel_rounds = _setting(match_options, "Victorias", 1, 5, Campaign.duel_round_target)
		duel_mode = OptionButton.new()
		duel_mode.add_item("Todos contra todos")
		duel_mode.add_item("Equipos")
		duel_mode.select(int(Campaign.duel_team_mode))
		duel_mode.item_selected.connect(_duel_mode_changed)
		match_options.add_child(duel_mode)
		duel_team_choice = OptionButton.new()
		duel_team_choice.add_item("Equipo 1")
		duel_team_choice.add_item("Equipo 2")
		duel_team_choice.visible = Campaign.duel_team_mode
		player_options.add_child(duel_team_choice)
		duel_device = OptionButton.new()
		player_options.add_child(duel_device)
		if Campaign.tournament_setup:
			duel_players.max_value = 8
			duel_mode.disabled = true
			tournament_alias = LineEdit.new()
			tournament_alias.placeholder_text = "Alias"
			tournament_alias.max_length = 22
			tournament_alias.custom_minimum_size.x = 115
			player_options.add_child(tournament_alias)
			tournament_stage = OptionButton.new()
			for arena_name in preload("res://scripts/DuelStages.gd").TITLES:
				tournament_stage.add_item(arena_name)
			tournament_stage.select(Campaign.duel_stage)
			player_options.add_child(tournament_stage)
		duel_cpu_level = OptionButton.new()
		for difficulty in ["CPU suave", "CPU normal", "CPU intensa"]:
			duel_cpu_level.add_item(difficulty)
		duel_cpu_level.select(Campaign.duel_cpu_level)
		player_options.add_child(duel_cpu_level)
		var match_rules := _settings_row()
		duel_stocks = _setting(match_rules, "Vidas", 1, 4, Campaign.duel_lives)
		duel_kit = OptionButton.new()
		for title in ["Clásico", "Puños y cuchillo", "Armas mixtas", "Armas al azar"]:
			duel_kit.add_item(title)
		duel_kit.select(Campaign.duel_loadout)
		match_rules.add_child(duel_kit)
		duel_supplies = OptionButton.new()
		for interval in [0, 10, 16, 24]:
			duel_supplies.add_item("Sin cajas" if interval == 0 else "Cajas · %d s" % interval, interval)
		duel_supplies.select(maxi(0, duel_supplies.get_item_index(int(Campaign.duel_supply_interval))))
		match_rules.add_child(duel_supplies)
		duel_abilities = CheckButton.new()
		duel_abilities.text = "Habilidades"
		duel_abilities.button_pressed = Campaign.duel_abilities_enabled
		match_rules.add_child(duel_abilities)
		duel_grenades = CheckButton.new()
		duel_grenades.text = "Granadas"
		duel_grenades.button_pressed = Campaign.duel_grenades_enabled
		match_rules.add_child(duel_grenades)

	carousel = HBoxContainer.new()
	carousel.add_theme_constant_override("separation", 8)
	add_child(carousel)
	_arrow("<", -1)
	var count := profile_ids.size()
	for index in count:
		var profile = Roster.profile(profile_ids[index])
		var button := ArcadeButton.new()
		button.custom_minimum_size = Vector2(96, 66)
		button.toggle_mode = true
		button.confirmation_sound = false
		button.accessibility_name = profile.title
		button.tooltip_text = profile.title
		button.pressed.connect(_select.bind(index))
		button.focus_entered.connect(_highlight.bind(index))
		carousel.add_child(button)
		cards.append(button)
		var portrait := _texture(button, Roster.master_art(profile_ids[index]))
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.position = Vector2(3, 1)
		portrait.size = Vector2(90, 47)
		portraits.append(portrait)
		var caption := _label(button, profile.title, 11, IVORY)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = Vector2(3, 47)
		caption.size.x = 90
	_arrow(">", 1)

	back_button = _action("VOLVER", ArcadeButton.Symbol.BACK, _back)
	confirm_button = _action("CONFIRMAR", ArcadeButton.Symbol.CONFIRM, func() -> void: _choose(selected))
	for index in cards.size():
		var card := cards[index]
		card.focus_neighbor_left = card.get_path_to(cards[posmod(index - 1, cards.size())])
		card.focus_neighbor_right = card.get_path_to(cards[(index + 1) % cards.size()])
		card.focus_neighbor_bottom = card.get_path_to(confirm_button)
		if round_time:
			card.focus_neighbor_top = card.get_path_to(round_time.get_line_edit())
	confirm_button.focus_neighbor_left = confirm_button.get_path_to(back_button)
	back_button.focus_neighbor_right = back_button.get_path_to(confirm_button)
	resized.connect(_layout)
	if round_config:
		round_config.minimum_size_changed.connect(_layout_settings, CONNECT_DEFERRED)
	if not Campaign.duel_requested and Campaign.requested_crew > 1:
		_on_campaign_devices_changed(0, false)
		Input.joy_connection_changed.connect(_on_campaign_devices_changed)
	_layout()
	_refresh()
	if Campaign.viewing_roster and Campaign.roster_preview_focus:
		preview_button.grab_focus()


func _exit_tree() -> void:
	if is_instance_valid(menu_window):
		menu_window.content_scale_aspect = previous_aspect


func _label(parent: Control, caption: String, pixels: int, color: Color, prose := false) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	if not prose:
		label.theme_type_variation = &"InterfaceHeading"
	parent.add_child(label)
	return label


func _texture(parent: Control, art: Texture2D) -> TextureRect:
	var texture := TextureRect.new()
	texture.texture = art
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(texture)
	return texture


func _action(caption: String, symbol: ArcadeButton.Symbol, callback: Callable) -> ArcadeButton:
	var button := ArcadeButton.new()
	button.text = caption
	button.symbol = symbol
	button.pressed.connect(callback)
	add_child(button)
	return button


func _arrow(caption: String, direction: int) -> void:
	var button := ArcadeButton.new()
	button.text = caption
	button.accessibility_name = "Anterior" if direction < 0 else "Siguiente"
	button.add_theme_font_size_override("font_size", 22)
	button.custom_minimum_size = Vector2(58, 42)
	button.size_flags_vertical = SIZE_SHRINK_CENTER
	button.focus_mode = FOCUS_NONE
	button.confirmation_sound = false
	button.pressed.connect(_cycle.bind(direction))
	carousel.add_child(button)


func _build_details() -> void:
	stats_panel = PanelContainer.new()
	stats_panel.custom_minimum_size.x = 244.0
	var box := ArcadeStyle.window_frame(Color("#111e25ed"))
	box.content_margin_top = 13.0
	box.content_margin_bottom = 13.0
	stats_panel.add_theme_stylebox_override("panel", box)
	add_child(stats_panel)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 8)
	stats_panel.add_child(details)
	_label(details, "ESTADÍSTICAS", 16, GOLD)
	var captions := ["VIDA", "ATAQUE", "VELOCIDAD"]
	var icons := [1, 3, 2]
	for index in captions.size():
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 1)
		details.add_child(block)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		block.add_child(line)
		var atlas := AtlasTexture.new()
		atlas.atlas = ITEMS
		atlas.region = Rect2(icons[index] * 16, 0, 16, 16)
		atlas.filter_clip = true
		var icon := _texture(line, atlas)
		icon.custom_minimum_size = Vector2(18, 16)
		var label := _label(line, captions[index], 12, MUTED)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		stat_values.append(_label(line, "", 13, IVORY))
		var bar := ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.show_percentage = false
		bar.custom_minimum_size.y = 5
		bar.add_theme_stylebox_override("background", _bar_style(Color("#38494d")))
		bar.add_theme_stylebox_override("fill", _bar_style(GOLD))
		block.add_child(bar)
		stat_bars.append(bar)

	var rule := HSeparator.new()
	details.add_child(rule)
	var ability := HBoxContainer.new()
	ability.add_theme_constant_override("separation", 7)
	details.add_child(ability)
	var emblem := Control.new()
	emblem.custom_minimum_size = Vector2(39,37)
	ability.add_child(emblem)
	ability_texture = _texture(emblem, preload("res://assets/levels/congreso_art/pieces/ability.png"))
	ability_texture.size = emblem.custom_minimum_size
	special_icon = SkillIcon.new()
	special_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_child(special_icon)
	var skill_words := VBoxContainer.new()
	skill_words.size_flags_horizontal = SIZE_EXPAND_FILL
	ability.add_child(skill_words)
	_label(skill_words, "HABILIDAD ESPECIAL", 11, GOLD)
	skill_name = _label(skill_words, "", 13, IVORY)
	skill_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_desc = _label(details, "", 14, MUTED, true)
	skill_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_panel.minimum_size_changed.connect(_fit_details, CONNECT_DEFERRED)


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style


func _make_spotlight() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.44, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _layout() -> void:
	var margin := maxf(28, size.x * 0.032)
	var floor_y := size.y - 102.0
	heading.position = Vector2(margin, 37)
	nameplate.position = Vector2(margin, 148 if round_config else minf(size.y * 0.23, 160))
	nameplate.add_theme_font_size_override("font_size", clampi(int(size.x / 21), 38, 60))
	preview_button.size = Vector2(213, 39)
	preview_button.position = nameplate.position + Vector2(0, 90)
	ultimate_button.size = preview_button.size
	ultimate_button.position = preview_button.position + Vector2(0, 43)
	_layout_demo()
	_fit_details()
	carousel.size = carousel.get_combined_minimum_size()
	carousel.position = Vector2(floorf((size.x - carousel.size.x) / 2), floor_y - 14)
	back_button.size = Vector2(139, 42)
	back_button.position = Vector2(margin, floor_y + 54)
	confirm_button.size = Vector2(178, 42)
	confirm_button.position = Vector2(size.x - margin - confirm_button.size.x, floor_y + 54)
	help.position = Vector2(margin, floor_y - 39)
	help.size.x = size.x - 2 * margin
	if round_config:
		_layout_settings()
	_place_showcase()
	queue_redraw()


func _layout_settings() -> void:
	round_config.reset_size()
	round_config.position = Vector2(floorf((size.x - round_config.size.x) * 0.5), 62)
	_fit_details()


func _settings_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	round_config.add_child(row)
	return row


func _fit_details() -> void:
	var margin := maxf(28, size.x * 0.032)
	stats_panel.size = Vector2(clampf(size.x * 0.265, 244, 344), 0)
	var top := maxf(66, (size.y - 102 - stats_panel.size.y) * 0.55)
	if round_config:
		top = maxf(top, round_config.position.y + round_config.size.y + 10.0)
	stats_panel.position = Vector2(size.x - margin - stats_panel.size.x, top)


func _place_showcase() -> void:
	var frame := showcase.sprite_frames.get_frame_texture(&"idle", 0) if showcase.sprite_frames else null
	if frame == null:
		return
	var stretch := maxf(get_viewport().get_stretch_transform().get_scale().x, 0.01)
	var target_height := minf(size.y * 0.61, size.x * 0.36)
	var integer_scale := maxf(0.1, target_height * stretch / frame.get_height()) if Campaign.duel_requested else maxf(1.0, floorf(target_height * stretch / frame.get_height()))
	showcase.scale = Vector2.ONE * (integer_scale / stretch)
	var at := Vector2(size.x * 0.50 + entry_offset, size.y - 126 - frame.get_height() * showcase.scale.y * 0.5)
	showcase.position = (at * stretch).round() / stretch
	# La ilustración queda confinada entre la columna del nombre y las estadísticas.
	var left := maxf(size.x * 0.32, nameplate.position.x + nameplate.size.x + 8.0)
	var right := minf(size.x * 0.68, stats_panel.position.x - 10.0)
	var art_top := maxf(44.0, round_config.position.y + round_config.size.y + 8.0) if round_config else 38.0
	var art_bottom := size.y - 163.0
	var art_width := maxf(1.0, right - left)
	master_showcase.position = Vector2(left, art_top)
	master_showcase.size = Vector2(art_width, maxf(1.0, art_bottom - art_top))
	art_caption.position = Vector2(left, art_bottom + 3.0)
	art_caption.size = Vector2(art_width, 18.0)


func _process(delta: float) -> void:
	ambient_time += delta
	_place_showcase()
	queue_redraw()


func _draw() -> void:
	if size.x <= 0 or light == null:
		return
	var image_size := PLAZA.get_size()
	var scale_factor := maxf(size.x / image_size.x, size.y / image_size.y) * 1.045
	var cover := image_size * scale_factor
	var drift := Vector2(sin(ambient_time * 0.30) * 7.0, cos(ambient_time * 0.23) * 2.0)
	draw_texture_rect(PLAZA, Rect2((size - cover) * 0.5 + drift, cover), false, Color("#b1a6b1"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("#100e1a78"))
	var floor_y := size.y - 102.0
	var accent: Color = Roster.profile(profile_ids[selected]).accent
	var glow_size := Vector2(minf(size.x * 0.66, 720), minf(size.y * 1.04, 690))
	draw_texture_rect(light, Rect2(Vector2(size.x * 0.5, floor_y * 0.51) - glow_size * 0.5, glow_size),
		false, Color(accent, 0.28 + 0.045 * sin(ambient_time * 1.3) + absf(entry_offset) * 0.003))
	var shadow_width := minf(size.x * 0.30, 310)
	var foot := Vector2(size.x * 0.5, floor_y - 43)
	if is_instance_valid(master_showcase) and master_showcase.visible:
		foot = Vector2(master_showcase.get_rect().get_center().x, master_showcase.get_rect().end.y)
	elif is_instance_valid(showcase) and showcase.sprite_frames:
		foot.y = showcase.position.y + showcase_ground_offset * showcase.scale.y
	draw_texture_rect(light, Rect2(foot - Vector2(shadow_width / 2.0, 25), Vector2(shadow_width, 50)), false, Color(accent, 0.33))
	draw_texture_rect(SHADOW, Rect2(foot - Vector2(shadow_width / 2.0, 13), Vector2(shadow_width, 30)), false)
	draw_line(foot + Vector2(-34, 16), foot + Vector2(34, 16), Color(accent, 0.60), 1)
	for i in 24:
		var wander := float(i % 3 + 1)
		var x := fposmod(i * 83.3 + ambient_time * 7.0 * wander, size.x)
		var y := fposmod(i * 37.1 - ambient_time * 5.0 * wander, floor_y)
		var opacity := 0.11 + 0.15 * (0.5 + 0.5 * sin(ambient_time + i))
		draw_rect(Rect2(roundf(x), roundf(y), wander, wander), Color(accent.lightened(0.38), opacity))
	draw_rect(Rect2(0, floor_y, size.x, 102), Color("#0e1922f0"))
	draw_line(Vector2(0, floor_y), Vector2(size.x, floor_y), Color("#a57d51"), 1)
	if is_instance_valid(nameplate):
		var at := nameplate.position + Vector2(0, nameplate.size.y + 8)
		draw_rect(Rect2(at, Vector2(28, 3)), GOLD)
		draw_rect(Rect2(at + Vector2(28,0), Vector2(14, 3)), Color("#6489bc"))
		draw_rect(Rect2(at + Vector2(42,0), Vector2(14, 3)), Color("#c75664"))



func _select(index: int) -> void:
	if cards[index].has_focus():
		_highlight(index)
	else:
		cards[index].grab_focus()


func _cycle(direction: int) -> void:
	_select(posmod(selected + direction, cards.size()))


func _highlight(index: int) -> void:
	_close_demo()
	selected = index
	confirm_button.focus_neighbor_top = confirm_button.get_path_to(cards[index])
	back_button.focus_neighbor_top = back_button.get_path_to(cards[index])
	preview_button.focus_neighbor_bottom = preview_button.get_path_to(ultimate_button)
	ultimate_button.focus_neighbor_top = ultimate_button.get_path_to(preview_button)
	ultimate_button.focus_neighbor_bottom = ultimate_button.get_path_to(cards[index])
	if round_time:
		var time_field := round_time.get_line_edit()
		time_field.focus_neighbor_bottom = time_field.get_path_to(cards[index])
	for i in cards.size():
		cards[i].set_pressed_no_signal(i == index)
		portraits[i].modulate = Color.WHITE if i == index else Color("#b6b6bb")
	var profile_id: int = profile_ids[index]
	var profile = Roster.profile(profile_id)
	var preview_frames: SpriteFrames = DuelMasterArt.frames_for(profile_id) if Campaign.duel_requested else profile.frames
	if showcase.sprite_frames == preview_frames:
		showcase.play(&"idle")
		_show_master_art()
		return
	nameplate.text = profile.title.to_upper()
	nameplate.size.x = 0
	skill_name.text = profile.ability_name.to_upper()
	skill_desc.text = SKILL_DESCRIPTIONS[index]
	var values := [float(profile.max_health), float(profile.power), float(profile.run_speed)]
	for metric in values.size():
		var highest := 1.0
		for id in profile_ids:
			var peer = Roster.profile(id)
			var roster_value: float = [peer.max_health, peer.power, peer.run_speed][metric]
			highest = maxf(highest, roster_value)
		stat_bars[metric].max_value = highest
		stat_bars[metric].value = values[metric]
		stat_values[metric].text = "%d" % int(values[metric])
		stat_bars[metric].add_theme_stylebox_override("fill", _bar_style(profile.accent))
	special_icon.visible = profile.visual_theme in [&"petro", &"uribe"]
	special_icon.glyph = profile.visual_theme
	special_icon.queue_redraw()
	ability_texture.visible = not special_icon.visible
	showcase.sprite_frames = preview_frames
	showcase_ground_offset = 96.0 if Campaign.duel_requested else showcase.sprite_frames.get_frame_texture(&"idle", 0).get_height() * 0.425
	showcase.play(&"idle")
	_show_master_art()
	if entry and entry.is_valid():
		entry.kill()
	entry_offset = -25.0 if index % 2 == 0 else 25.0
	showcase.modulate.a = 0.35
	entry = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	entry.tween_property(self, "entry_offset", 0.0, 0.22)
	entry.tween_property(showcase, "modulate:a", 1.0, 0.19)
	_layout()



func _show_master_art() -> void:
	master_showcase.texture = Roster.master_art(profile_ids[selected])
	master_showcase.visible = master_showcase.texture != null
	showcase.visible = not master_showcase.visible
	art_caption.text = "" if master_showcase.visible else "SPRITE JUGABLE"


func _preview_ability(ultimate := false) -> void:
	_close_demo()
	master_showcase.hide()
	showcase.hide()
	var panel := PanelContainer.new()
	ability_demo = panel
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", preload("res://scripts/ArcadeMenuStyle.gd").window_frame(Color("#241c28")))
	add_child(panel)
	var contents := VBoxContainer.new()
	panel.add_child(contents)
	var title := Label.new()
	title.text = "DEFINITIVA" if ultimate else "HABILIDAD ESPECIAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contents.add_child(title)
	var display := SubViewportContainer.new()
	display.mouse_filter = MOUSE_FILTER_IGNORE
	display.texture_filter = TEXTURE_FILTER_NEAREST
	display.stretch = true
	display.stretch_shrink = 2
	display.size_flags_vertical = SIZE_EXPAND_FILL
	contents.add_child(display)
	var world := SubViewport.new()
	world.world_2d = World2D.new()
	world.transparent_bg = true
	world.gui_disable_input = true
	display.add_child(world)
	_layout_demo()
	await get_tree().process_frame
	if not is_instance_valid(panel) or ability_demo != panel:
		return
	var ground_y := world.size.y - 24.0
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.position = Vector2(world.size.x * 0.5, ground_y)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(world.size.x, 12)
	collider.shape = shape
	floor_body.add_child(collider)
	world.add_child(floor_body)
	var member := preload("res://scenes/Player.tscn").instantiate()
	member.name = "DemoFighter"
	member.position = Vector2(world.size.x * 0.38, ground_y - 30)
	world.add_child(member)
	member.set_profile(profile_ids[selected], false)
	member.controls.remote = true
	preload("res://scripts/CharacterSpecialAdapter.gd").attach(member)
	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(member) or ability_demo != panel:
		return
	if ultimate:
		member.combat_energy = 1.0
		member._activate_ultimate()
	else:
		member.activate_ability()
	await get_tree().create_timer(2.8).timeout
	if is_instance_valid(panel) and ability_demo == panel:
		_close_demo()
		_show_master_art()


func _layout_demo() -> void:
	if not is_instance_valid(ability_demo):
		return
	ability_demo.size = Vector2(clampf(size.x * 0.42, 275, 490), clampf(size.y - 300, 205, 350))
	ability_demo.position = Vector2(size.x * 0.52 - ability_demo.size.x * 0.5, size.y - 131 - ability_demo.size.y)


func _close_demo() -> void:
	if is_instance_valid(ability_demo):
		ability_demo.hide()
		ability_demo.queue_free()
		ability_demo = null


func _setting(parent: Control, caption: String, minimum: int, maximum: int, initial: int) -> SpinBox:
	var label := Label.new()
	label.text = caption
	parent.add_child(label)
	var value := SpinBox.new()
	value.min_value = minimum
	value.max_value = maximum
	value.value = initial
	parent.add_child(value)
	return value


func _duel_count_changed(value: float) -> void:
	Campaign.requested_crew = int(value)
	chosen.clear()
	selected_teams.clear()
	selected_devices.clear()
	tournament_names.clear()
	_refresh()


func _duel_mode_changed(_index: int) -> void:
	duel_team_choice.visible = duel_mode.selected == 1
	_duel_count_changed(duel_players.value)
	_layout()


func _refresh() -> void:
	if duel_device:
		duel_team_choice.select(chosen.size() % 2)
		duel_device.clear()
		duel_device.add_item("Mando auto")
		duel_device.set_item_metadata(0, -1)
		for device in Input.get_connected_joypads():
			if device not in selected_devices:
				duel_device.add_item("Mando %d" % (device + 1))
				duel_device.set_item_metadata(duel_device.item_count - 1, device)
		duel_device.add_item("CPU")
		duel_device.set_item_metadata(duel_device.item_count - 1, -2)
		duel_device.select(0)
	heading.text = "JUGADOR %d  /  %d" % [chosen.size() + 1, Campaign.requested_crew] if Campaign.requested_crew > 1 else "SELECCIÓN DE PERSONAJE"
	help.visible = Campaign.duel_requested or Campaign.requested_crew > 1
	if Campaign.duel_requested:
		help.text = "Disparo: ligero · cuerpo a cuerpo: fuerte · granada: guardia · arriba + fuerte: lanzador."
	elif help.visible:
		_update_campaign_readiness()
	_select(profile_ids.find(Roster.playable_id(Campaign.requested_profile)) if Campaign.requested_crew == 1 else 0)


func _on_campaign_devices_changed(_device: int, _connected: bool) -> void:
	campaign_devices = PlayerControls.campaign_assignments(Campaign.requested_crew, Input.get_connected_joypads(), campaign_devices)
	_update_campaign_readiness()


func _update_campaign_readiness() -> void:
	if chosen.size() >= campaign_devices.size():
		return
	var ready_names := PackedStringArray()
	for index in chosen.size():
		ready_names.append("J%d listo: %s" % [index + 1, Roster.profile(chosen[index]).title])
	var device := campaign_devices[chosen.size()]
	if device >= 0:
		var connected := Input.get_connected_joypads().has(device)
		ready_names.append("J%d: %s" % [chosen.size() + 1, "mando %d, confirma con A" % (device + 1) if connected else "reconecta tu mando"])
	else:
		ready_names.append("J%d: elige y confirma" % (chosen.size() + 1))
	help.text = " · ".join(ready_names)


func _input(event: InputEvent) -> void:
	if chosen.size() < campaign_devices.size() and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		var assigned := campaign_devices[chosen.size()]
		if assigned != event.device:
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
			get_viewport().set_input_as_handled()
			confirming_campaign_pad = true
			_choose(selected)
			confirming_campaign_pad = false
			return
	var joy := event as InputEventJoypadButton
	if event.is_action_pressed(&"ui_cancel") or (joy and joy.pressed and joy.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_back()
		return
	var owner := get_viewport().gui_get_focus_owner()
	var focused := cards.find(owner) if owner is ArcadeButton else -1
	if focused < 0 and joy and joy.pressed and joy.button_index == JOY_BUTTON_A and owner in [confirm_button, back_button, preview_button, ultimate_button]:
		get_viewport().set_input_as_handled()
		owner.pressed.emit()
		return
	if focused < 0 or chosen.size() >= Campaign.requested_crew:
		return
	var direction := 0
	var confirm := false
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code in [KEY_LEFT, KEY_A]:
			direction = -1
		elif code in [KEY_RIGHT, KEY_D]:
			direction = 1
		confirm = code in [KEY_ENTER, KEY_KP_ENTER]
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_DPAD_LEFT:
			direction = -1
		elif event.button_index == JOY_BUTTON_DPAD_RIGHT:
			direction = 1
		confirm = event.button_index == JOY_BUTTON_A
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		var new_direction := int(signf(event.axis_value)) if absf(event.axis_value) >= 0.60 else 0
		if new_direction != int(stick_directions.get(event.device, 0)):
			direction = new_direction
		stick_directions[event.device] = new_direction
	if direction != 0:
		get_viewport().set_input_as_handled()
		cards[posmod(focused + direction, cards.size())].grab_focus()
	elif confirm:
		get_viewport().set_input_as_handled()
		confirm_button.pressed.emit()


func _choose(index: int) -> void:
	if chosen.size() >= Campaign.requested_crew:
		return
	if chosen.size() < campaign_devices.size() and campaign_devices[chosen.size()] >= 0 and not confirming_campaign_pad:
		return
	if Campaign.tournament_setup:
		var alias := tournament_alias.text.strip_edges()
		if alias.is_empty() or tournament_names.any(func(name_text): return name_text.nocasecmp_to(alias) == 0):
			help.text = "Introduce un alias distinto para cada participante."
			tournament_alias.grab_focus()
			return
		tournament_names.append(alias)
		tournament_alias.clear()
	if Campaign.duel_requested:
		selected_teams.append(duel_team_choice.selected)
		selected_devices.append(int(duel_device.get_item_metadata(duel_device.selected)))
	chosen.append(profile_ids[index])
	if chosen.size() < Campaign.requested_crew:
		_refresh()
	elif Campaign.duel_requested:
		if duel_mode.selected == 1 and (0 not in selected_teams or 1 not in selected_teams):
			_duel_count_changed(duel_players.value)
			help.text = "Selecciona al menos un jugador por equipo."
			help.show()
			return
		Campaign.duel_count = int(duel_players.value)
		Campaign.duel_round_target = int(duel_rounds.value)
		Campaign.duel_team_mode = duel_mode.selected == 1
		Campaign.duel_teams = selected_teams.duplicate()
		Campaign.duel_devices = selected_devices.duplicate()
		Campaign.duel_cpu_level = duel_cpu_level.selected
		Campaign.duel_loadout = duel_kit.selected
		Campaign.duel_lives = int(duel_stocks.value)
		Campaign.duel_supply_interval = duel_supplies.get_selected_id()
		Campaign.duel_abilities_enabled = duel_abilities.button_pressed
		Campaign.duel_grenades_enabled = duel_grenades.button_pressed
		Campaign.duel_training = false
		Campaign.duel_quick_mode = false
		if Campaign.tournament_setup:
			Campaign.duel_stage = tournament_stage.selected
			Campaign.begin_tournament(chosen, int(round_time.value), tournament_names)
		else:
			Campaign.confirm_duel_roster(chosen, int(round_time.value))
	elif not Campaign.start_with_roster(Campaign.requested_level, chosen, campaign_devices):
		chosen.clear()
		_refresh()
		help.text = "No se pudo guardar. Tu partida anterior se conserva."
		help.show()


func _back() -> void:
	if Campaign.viewing_roster:
		Campaign.open_duel_menu(&"Abilities" if Campaign.roster_preview_focus else &"Profiles")
	elif Campaign.duel_requested:
		Campaign.tournament_setup = false
		Campaign.open_duel_menu(Campaign.duel_roster_return if Campaign.duel_roster_only else &"Duel")
	elif Campaign.pending_slot >= 0:
		Campaign.open_new_game_slots()
	else:
		Campaign.return_to_menu(0, {})
