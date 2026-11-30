extends VBoxContainer

signal back_requested
signal applied

const MODES := preload("res://scripts/CampaignDifficulty.gd")
const ART := [
	preload("res://assets/levels/campaign_art/estacion_panorama.png"),
	preload("res://assets/levels/campaign_art/faroles_panorama.png"),
	preload("res://assets/levels/caribe/plaza_discurso.png"),
]
const ACCENTS := [Color("#e4bd82"), Color("#8ed3d8"), Color("#ffad87")]

var selected := 0
@onready var tabs: Array[Button] = [%Normal, %Hard, %Arcade]
@onready var apply_button: Button = %Apply
@onready var back_button: Button = %Back


func _ready() -> void:
	for index in tabs.size():
		var button := tabs[index]
		button.text = MODES.TITLES[index]
		button.focus_neighbor_left = button.get_path_to(tabs[posmod(index - 1, tabs.size())])
		button.focus_neighbor_right = button.get_path_to(tabs[(index + 1) % tabs.size()])
		button.focus_entered.connect(_select.bind(index))
		button.pressed.connect(_select.bind(index))
	apply_button.pressed.connect(_apply)
	back_button.pressed.connect(back_requested.emit)


func prepare() -> Button:
	_select(Campaign.difficulty)
	return tabs[selected]


func _select(index: int) -> void:
	selected = index
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == index)
	%Preview.texture = ART[index]
	%Mode.text = MODES.TITLES[index]
	%Mode.add_theme_color_override("font_color", ACCENTS[index])
	%Summary.text = MODES.SUMMARIES[index]
	%Regions.text = "\n".join(MODES.REGIONS) if index > 0 else ""
	%Regions.visible = index > 0
	%Notice.hide()


func _apply() -> void:
	if Campaign.set_difficulty(selected):
		applied.emit()
	else:
		%Notice.text = "No se pudo guardar. Se conserva la dificultad anterior."
		%Notice.show()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_viewport().gui_get_focus_owner() not in tabs:
		return
	var joy := event as InputEventJoypadButton
	if joy and joy.pressed and joy.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		get_viewport().set_input_as_handled()
		var step := 1 if joy.button_index == JOY_BUTTON_DPAD_RIGHT else -1
		tabs[posmod(selected + step, tabs.size())].grab_focus()
