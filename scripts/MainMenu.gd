extends Control

const DIFFICULTY := preload("res://scripts/CampaignDifficulty.gd")

@onready var new_button: Button = $Home/Panel/Buttons/New
@onready var continue_button: Button = $Center/Play/Continue
@onready var main_page: CenterContainer = $Home
@onready var main_buttons: VBoxContainer = $Home/Panel/Buttons
@onready var play_page: VBoxContainer = $Center/Play
@onready var history_page: VBoxContainer = $Center/History
@onready var difficulty_page = $Center/Difficulty
@onready var options_page: VBoxContainer = $Center/Options
@onready var level_page: Control = $Center/Levels
@onready var control_page: VBoxContainer = $Center/Controls
@onready var audio_page: VBoxContainer = $Center/Audio
@onready var local_count: OptionButton = $Center/CoopSetup/LocalPlayers
@onready var sections: Dictionary[Control, Button] = {
	play_page: new_button,
	history_page: $Center/Play/History,
	difficulty_page: $Center/History/Difficulty,
	level_page: $Center/History/Select,
	$Center/Multiplayer: $Home/Panel/Buttons/Versus,
	$Center/DuelSetup: $Center/Multiplayer/Setup,
	$Center/CoopSetup: $Center/Multiplayer/Coop,
	$Center/Roster: $Home/Panel/Buttons/Characters,
	options_page: $Home/Panel/Buttons/Options,
	control_page: $Center/Options/Controls,
	audio_page: $Center/Options/Audio,
	$Center/Credits: $Home/Panel/Buttons/Credits,
}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_competitive_home()
	for section in sections:
		var title := section.get_node_or_null("Title") as Label
		if title and title.theme_type_variation == &"":
			title.theme_type_variation = &"InterfaceHeading"
	Sound.play_stage(0)
	$Center/Audio/Music.set_value_no_signal(Sound.music_level)
	$Center/Audio/Effects.set_value_no_signal(Sound.effects_level)
	$Center/Audio/Music.value_changed.connect(Sound.set_music_level)
	$Center/Audio/Effects.value_changed.connect(Sound.set_effects_level)
	continue_button.disabled = not Campaign.can_continue()
	$Center/History/Load.disabled = not Campaign.has_slots()
	for button: Button in [continue_button, $Center/History/Load]:
		if button.disabled:
			button.focus_mode = Control.FOCUS_NONE
			button.tooltip_text = "No hay una partida guardada"
	level_page.back_requested.connect(_on_back_pressed)
	var versus: Button = $Home/Panel/Buttons/Versus
	versus.pressed.connect(func() -> void:
		sections[$Center/Multiplayer as Control] = versus
		_open_section($Center/Multiplayer, $Center/Multiplayer/Duel)
	)
	new_button.pressed.connect(_open_section.bind(play_page))
	$Center/Play/History.pressed.connect(_open_section.bind(history_page))
	$Center/Multiplayer/Coop.pressed.connect(_open_section.bind($Center/CoopSetup))
	$Center/Controls/Diagnostics.pressed.connect(_open_diagnostics)
	var touch_editor := _network_menu_button(control_page, "Personalizar controles táctiles", func(): get_tree().change_scene_to_file("res://scenes/TouchLayoutEditor.tscn"))
	control_page.move_child(touch_editor, control_page.get_node("Back").get_index())
	_build_multiplayer_pages()
	$Center/Play/Training.pressed.connect(Campaign.start_training)
	$Center/DuelSetup/Arena.pressed.connect(Campaign.open_duel_stage_select)
	$Home/Panel/Buttons/Characters.pressed.connect(_open_section.bind($Center/Roster))
	$Center/Roster/Characters.pressed.connect(Campaign.request_duel.bind(true, &"RosterSelection"))
	$Center/Roster/Abilities.pressed.connect(Campaign.open_roster_gallery.bind(true))
	$Center/Roster/Profiles.pressed.connect(Campaign.open_roster_gallery)
	$Home/Panel/Buttons/Options.pressed.connect(_open_section.bind(options_page))
	for credits: Button in [$Home/Panel/Buttons/Credits, $Center/Options/Credits]:
		credits.pressed.connect(func() -> void:
			sections[$Center/Credits as Control] = credits
			_open_section($Center/Credits)
		)
	var character_button: Button = $Home/Panel/Buttons/Characters
	character_button.reparent(play_page, false)
	play_page.move_child(character_button, play_page.get_node("Back").get_index())
	character_button.theme_type_variation = &""
	character_button.text = "Personajes"
	$Center/Options/Display.pressed.connect(func() -> void: DisplayPreferences.open_panel(self))
	$Center/History/Market.pressed.connect(func() -> void: Campaign.open_market(self, "Mercado"))
	_refresh_difficulty()
	$Center/History/Difficulty.pressed.connect(_open_difficulty)
	difficulty_page.back_requested.connect(_on_back_pressed)
	difficulty_page.applied.connect(func() -> void:
		_refresh_difficulty()
		_on_back_pressed()
	)
	$Center/Audio/Master.set_value_no_signal(Sound.master_level)
	$Center/Audio/Master.value_changed.connect(Sound.set_master_level)
	$Center/Audio/Interface.set_value_no_signal(Sound.ui_level)
	$Center/Audio/Interface.value_changed.connect(Sound.set_ui_level)
	var duel_focus := Campaign.duel_menu_focus
	Campaign.duel_menu_focus = &""
	var history_focus := Campaign.history_return
	Campaign.history_return = &""
	if history_focus == &"Select":
		_on_select_pressed()
	elif history_focus != &"":
		_open_section(history_page, history_page.get_node_or_null(NodePath(String(history_focus))))
	elif duel_focus == &"RosterSelection":
		_open_section($Center/Roster, $Center/Roster/Characters)
	elif duel_focus in [&"Abilities", &"Profiles"]:
		_open_section($Center/Roster, $Center/Roster.get_node(NodePath(String(duel_focus))))
	elif duel_focus != &"":
		var destination: VBoxContainer = $Center/DuelSetup if duel_focus in [&"Arena", &"Characters"] else $Center/Multiplayer
		_open_section(destination, destination.get_node_or_null(NodePath(String(duel_focus))))
	else:
		new_button.grab_focus()
		$Home.modulate.a = 0.0
		create_tween().tween_property($Home, "modulate:a", 1.0, 0.42)


func _build_competitive_home() -> void:
	var cover := preload("res://assets/ui/r15/paisaje.tres")
	var submenu_cover := preload("res://assets/levels/campaign_art/estacion_panorama.png")
	$Backdrop.texture = cover
	$Backdrop.modulate = Color.WHITE
	$Backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	$Backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	$Backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	var divider := 570.0 / 1670.0
	$Backdrop.set_anchor_and_offset(SIDE_LEFT, divider, 0)
	var side := TextureRect.new()
	side.name = "PanelLateral"
	side.texture = preload("res://assets/ui/r15/panel-lateral.tres")
	side.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(side)
	move_child(side, $Backdrop.get_index() + 1)
	side.set_anchor_and_offset(SIDE_RIGHT, divider, 0)
	side.set_anchor_and_offset(SIDE_BOTTOM, 1.0, 0)
	$Shade.color = Color("#130d16b8")
	main_page.set_anchor_and_offset(SIDE_LEFT, 0.053, 0)
	main_page.set_anchor_and_offset(SIDE_RIGHT, 0.315, 0)
	main_page.set_anchor_and_offset(SIDE_TOP, 0.229, 0)
	main_page.set_anchor_and_offset(SIDE_BOTTOM, 0.799, 0)
	main_buttons.custom_minimum_size.x = 229
	main_buttons.add_theme_constant_override("separation", 9)
	main_buttons.move_child(new_button, 0)
	var home_icons := {
		&"New": preload("res://assets/ui/r15/campana.png"),
		&"Versus": preload("res://assets/ui/r15/multijugador.png"),
		&"Options": preload("res://assets/ui/r15/opciones.png"),
		&"Credits": preload("res://assets/ui/r15/creditos.png"),
		&"Quit": preload("res://assets/ui/r15/salir.png"),
	}
	for button in main_buttons.get_children():
		if button is Button:
			button.custom_minimum_size = Vector2(0, 49)
			button.theme_type_variation = &"HomeArcadeButton"
			button.add_theme_font_size_override("font_size", 18)
			button.add_theme_constant_override("icon_max_width", 29)
			if home_icons.has(button.name):
				button.icon = home_icons[button.name]
				for state in [&"icon_normal_color", &"icon_focus_color", &"icon_hover_color", &"icon_pressed_color"]:
					button.add_theme_color_override(state, Color.WHITE)
	var masthead := TextureRect.new()
	masthead.name = "RetroTitle"
	masthead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masthead.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	masthead.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	masthead.texture = preload("res://assets/ui/r15/logotipo.png")
	masthead.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(masthead)
	masthead.set_anchor_and_offset(SIDE_RIGHT, 0.966, 0)
	masthead.set_anchor_and_offset(SIDE_LEFT, 0.449, 0)
	masthead.set_anchor_and_offset(SIDE_BOTTOM, 0.460, 0)
	masthead.set_anchor_and_offset(SIDE_TOP, 0.002, 0)
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var version_label := Label.new()
	version_label.text = "ColombWar " + version
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version_label.add_theme_color_override("font_color", Color("#e7cda6"))
	add_child(version_label)
	version_label.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	version_label.position -= Vector2(16, 14)
	version_label.grow_horizontal = GROW_DIRECTION_BEGIN
	version_label.grow_vertical = GROW_DIRECTION_BEGIN
	version_label.mouse_filter = MOUSE_FILTER_IGNORE
	main_page.visibility_changed.connect(func() -> void: version_label.visible = main_page.visible)
	$Center/Options/Title.text = "Opciones · " + version
	main_page.visibility_changed.connect(func() -> void:
		$Shade.visible = not main_page.visible
		masthead.visible = main_page.visible
		side.visible = main_page.visible
		$Backdrop.set_anchor_and_offset(SIDE_LEFT, divider if main_page.visible else 0, 0)
		$Backdrop.stretch_mode = TextureRect.STRETCH_SCALE if main_page.visible else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		$Backdrop.texture = cover if main_page.visible else submenu_cover
	)


func _build_multiplayer_pages() -> void:
	var menu: VBoxContainer = $Center/Multiplayer
	var local: VBoxContainer = $Center/DuelSetup
	var local_entry: Button = $Center/Multiplayer/Duel
	var quick: Button = $Center/Multiplayer/Fair
	var setup: Button = $Center/Multiplayer/Setup
	var tournament_entry: Button = $Center/Multiplayer/Tournament
	quick.reparent(local, false)
	local.move_child(quick, 2)
	quick.pressed.connect(Campaign.start_fair)
	setup.queue_free()
	sections[local] = local_entry
	$Center/DuelSetup/Title.text = "Multijugador local"
	local_entry.text = "Multijugador local"
	local_entry.pressed.connect(_open_section.bind(local))
	local.move_child(_network_menu_button(local, "Combate local", _on_duel_pressed), 1)
	$Center/Multiplayer/Coop.text = "Cooperativo"
	$Center/Multiplayer/LAN.text = "Partida LAN"
	var internet := _network_menu_button(menu, "Partida por Internet", LanSession.open_lobby.bind("internet"))
	var tournament_page := VBoxContainer.new()
	tournament_page.custom_minimum_size.x = 306
	tournament_page.add_theme_constant_override("separation", 9)
	$Center.add_child(tournament_page)
	tournament_page.hide()
	sections[tournament_page] = tournament_entry
	var title := Label.new()
	title.text = "Torneo"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = &"GothicHeading"
	tournament_page.add_child(title)
	_network_menu_button(tournament_page, "Torneo local", Campaign.request_tournament)
	_network_menu_button(tournament_page, "Torneo en red", LanSession.open_lobby.bind("tournament"))
	_network_menu_button(tournament_page, "Volver", _on_back_pressed)
	tournament_entry.text = "Torneo"
	tournament_entry.pressed.connect(_open_section.bind(tournament_page))
	menu.move_child(internet, $Center/Multiplayer/LAN.get_index() + 1)
	menu.move_child(tournament_entry, internet.get_index() + 1)


func _network_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> ArcadeButton:
	var button := ArcadeButton.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	button.symbol = ArcadeButton.Symbol.MULTIPLAYER
	parent.add_child(button)
	button.pressed.connect(action)
	return button


func _open_diagnostics() -> void:
	add_child(preload("res://scripts/ControlDiagnostics.gd").new())


func _open_section(page: VBoxContainer, focus_target: Control = null) -> void:
	_hide_sections()
	page.show()
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.16)
	var focus_button := focus_target as BaseButton
	if is_instance_valid(focus_target) and focus_target.visible and (focus_button == null or not focus_button.disabled):
		focus_target.grab_focus()
		return
	for child in page.get_children():
		if child is BaseButton and not child.disabled:
			child.grab_focus()
			break


func _hide_sections() -> void:
	main_page.hide()
	for page in sections:
		page.hide()


func _on_new_pressed() -> void:
	Campaign.open_new_game_slots()


func _refresh_difficulty() -> void:
	$Center/History/Difficulty.text = "Dificultad · %s" % DIFFICULTY.TITLES[Campaign.difficulty]


func _open_difficulty() -> void:
	var origin: Button = difficulty_page.prepare()
	_open_section(difficulty_page, origin)


func _on_coop_pressed() -> void:
	Campaign.request_selection(1, local_count.selected + 2)


func _on_lan_pressed() -> void:
	LanSession.open_lobby()


func _on_duel_pressed() -> void:
	Campaign.play_duel()


func _on_duel_characters_pressed() -> void:
	Campaign.request_duel(true)


func _on_bindings_pressed() -> void:
	if audio_page.visible:
		Campaign.save_audio(Sound.music_level, Sound.effects_level)
	get_tree().change_scene_to_file("res://scenes/InputOptions.tscn")


func _on_continue_pressed() -> void:
	Campaign.continue_campaign()


func _on_load_pressed() -> void:
	Campaign.open_load_game_slots()


func _on_select_pressed() -> void:
	_hide_sections()
	level_page.open()


func _on_controls_pressed() -> void:
	_open_section(control_page, $Center/Controls/Back)


func _on_back_pressed() -> void:
	if audio_page.visible:
		Campaign.save_audio(Sound.music_level, Sound.effects_level)
	for page: Control in sections:
		if not page.visible:
			continue
		var origin := sections[page]
		if not main_page.is_ancestor_of(origin):
			_open_section(origin.get_parent(), origin)
			return
		_hide_sections()
		main_page.show()
		main_page.modulate.a = 0.0
		main_page.create_tween().tween_property(main_page, "modulate:a", 1.0, 0.13)
		origin.grab_focus()
		return


func _on_quit_pressed() -> void:
	Sound.request_quit()


func _on_audio_pressed() -> void:
	_open_section(audio_page, $Center/Audio/Music)


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(DisplayPreferences.panel) or _has_modal():
		return
	if not main_page.visible and (event.is_action_pressed("ui_cancel")
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _input(event: InputEvent) -> void:
	if is_instance_valid(DisplayPreferences.panel) or _has_modal():
		return
	var button := event as InputEventJoypadButton
	if button != null and button.pressed and button.button_index == JOY_BUTTON_A:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and not focused.disabled:
			if focused is OptionButton:
				if not focused.get_popup().visible:
					focused.show_popup()
					get_viewport().set_input_as_handled()
			else:
				get_viewport().set_input_as_handled()
				focused.pressed.emit()

func _has_modal() -> bool:
	for child in get_children():
		if child is CanvasLayer and child.layer > 3:
			return true
	return false
