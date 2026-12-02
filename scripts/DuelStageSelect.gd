extends Control

const ARENA := preload("res://scenes/DuelArena.tscn")
const STAGES := preload("res://scripts/DuelStages.gd")

var selected := -1
var preview_street: Node2D
var preview_art: Control
var entry: Tween

@onready var stage_buttons: Array[Button] = [%Ocaso, %Faroles, %Coffee]
@onready var confirm_button: Button = %Confirm
@onready var back_button: Button = %Back


func _ready() -> void:
	Sound.play_stage(0)
	var arena := ARENA.instantiate()
	preview_street = arena.get_node("Street")
	preview_art = arena.get_node("PlazaArt")
	arena.remove_child(preview_street)
	arena.remove_child(preview_art)
	arena.free()
	%Preview.world_2d = World2D.new()
	%Image.texture = %Preview.get_texture()
	%World.add_child(preview_street)
	%World.add_child(preview_art)
	for index in stage_buttons.size():
		var button := stage_buttons[index]
		button.text = STAGES.TITLES[index]
		button.add_theme_font_size_override("font_size", 13)
		button.focus_entered.connect(_select.bind(index))
		button.pressed.connect(_select.bind(index))
	confirm_button.pressed.connect(_confirm)
	back_button.pressed.connect(_back)
	var initial := clampi(Campaign.duel_stage, 0, stage_buttons.size() - 1)
	_select(initial)
	stage_buttons[initial].grab_focus()


func _select(index: int) -> void:
	for i in stage_buttons.size():
		stage_buttons[i].set_pressed_no_signal(i == index)
	if selected == index:
		return
	selected = index
	STAGES.configure(preview_street, index)
	preview_art.stage_index = index
	preview_art.queue_redraw()
	%Region.text = STAGES.REGIONS[index]
	%Briefing.text = STAGES.BRIEFINGS[index]
	if entry and entry.is_valid():
		entry.kill()
	%Picture.modulate.a = 0.68
	entry = create_tween()
	entry.tween_property(%Picture, "modulate:a", 1.0, 0.16)


func _confirm() -> void:
	Campaign.duel_stage = selected
	_back()


func _back() -> void:
	Campaign.open_duel_menu(&"Arena")


func _input(event: InputEvent) -> void:
	var focus := get_viewport().gui_get_focus_owner() as Button
	var joy := event as InputEventJoypadButton
	if joy == null or not joy.pressed:
		return
	if joy.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		_back()
	elif joy.button_index == JOY_BUTTON_A and focus != null:
		get_viewport().set_input_as_handled()
		focus.pressed.emit()
	elif joy.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and focus in stage_buttons:
		get_viewport().set_input_as_handled()
		var step := 1 if joy.button_index == JOY_BUTTON_DPAD_RIGHT else -1
		stage_buttons[posmod(selected + step, stage_buttons.size())].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
