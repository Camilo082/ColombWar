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
	$Center/Credits: $Center/Options/Credits,
}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_competitive_home()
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
	$Center/Multiplayer/Setup.pressed.connect(_open_section.bind($Center/DuelSetup))
	$Center/Multiplayer/Coop.pressed.connect(_open_section.bind($Center/CoopSetup))
	$Center/Controls/Diagnostics.pressed.connect(_open_diagnostics)
	$Center/Multiplayer/Fair.pressed.connect(Campaign.start_fair)
	$Center/Multiplayer/Tournament.pressed.connect(Campaign.request_tournament)
	$Center/Play/Training.pressed.connect(Campaign.start_training)
	$Center/DuelSetup/Arena.pressed.connect(Campaign.open_duel_stage_select)
	$Home/Panel/Buttons/Characters.pressed.connect(_open_section.bind($Center/Roster))
	$Center/Roster/Characters.pressed.connect(Campaign.request_duel.bind(true, &"RosterSelection"))
	$Center/Roster/Abilities.pressed.connect(Campaign.open_roster_gallery.bind(true))
	$Center/Roster/Profiles.pressed.connect(Campaign.open_roster_gallery)
	$Home/Panel/Buttons/Options.pressed.connect(_open_section.bind(options_page))
	$Center/Options/Credits.pressed.connect(_open_section.bind($Center/Credits))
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


# Recupera el fondo cinematográfico original y su tema arcade. Sin retratos jugables.
func _build_competitive_home() -> void:
	$Backdrop.texture = preload("res://assets/ui/menu/plaza_cine_colombiano.png")
	$Backdrop.modulate = Color.WHITE
	$Backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	$Backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	$Backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	$Shade.color = Color(0.055, 0.035, 0.025, 0.60)
	main_buttons.custom_minimum_size.x = 310
	main_buttons.add_theme_constant_override("separation", 7)
	for button in main_buttons.get_children():
		if button is Button:
			button.custom_minimum_size.y = 48
			button.theme_type_variation = &"HomeArcadeButton"
	# El título ocupa el espacio libre sobre la botonera, no sustituye el fondo.
	var masthead := Label.new()
	masthead.name = "RetroTitle"
	masthead.text = "ColombWar"
	masthead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masthead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	masthead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	masthead.add_theme_font_size_override("font_size", 44)
	masthead.add_theme_color_override("font_color", Color("#ffe1a2"))
	masthead.add_theme_color_override("font_outline_color", Color("#38212a"))
	masthead.add_theme_constant_override("outline_size", 9)
	masthead.add_theme_color_override("font_shadow_color", Color("#221725"))
	masthead.add_theme_constant_override("shadow_offset_y", 4)
	add_child(masthead)
	masthead.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	masthead.offset_top = 28
	masthead.offset_bottom = 99
	main_page.visibility_changed.connect(func() -> void:
		$Shade.visible = not main_page.visible
		masthead.visible = main_page.visible
	)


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
