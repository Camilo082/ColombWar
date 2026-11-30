extends CanvasLayer

signal restart_requested
signal menu_requested

enum State { PLAYING, PAUSED, DEFEATED }

var state: State = State.PLAYING
var screen_fade: Tween

@onready var screen: ColorRect = $Screen
@onready var title: Label = $Screen/Panel/Content/Title
@onready var primary_button: ArcadeButton = $Screen/Panel/Content/Primary
@onready var restart_button: Button = $Screen/Panel/Content/Restart


func _input(event: InputEvent) -> void:
	if is_instance_valid(DisplayPreferences.panel):
		return
	var button := event as InputEventJoypadButton
	if screen.visible and button != null and button.pressed and button.button_index == JOY_BUTTON_A:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and screen.is_ancestor_of(focused) and not focused.disabled:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()
			return
	var start_pressed := button != null and button.button_index == JOY_BUTTON_START and button.pressed
	if (not event.is_action_pressed(&"pause") and not start_pressed) or state == State.DEFEATED:
		return

	get_viewport().set_input_as_handled()
	toggle_pause()


func toggle_pause() -> void:
	if state == State.DEFEATED:
		return
	if state == State.PLAYING:
		_open(State.PAUSED, "Marcha en pausa", "Volver al recorrido")
	else:
		_close()


func show_defeat() -> void:
	Sound.play_music(&"game_over")
	_open(State.DEFEATED, "Se agotaron las vidas", "Reintentar la ruta")


func _open(next_state: State, heading: String, primary_text: String) -> void:
	state = next_state
	title.text = heading
	primary_button.text = primary_text
	primary_button.symbol = ArcadeButton.Symbol.RETRY if next_state == State.DEFEATED else ArcadeButton.Symbol.CONTINUE
	restart_button.visible = state == State.PAUSED
	$Screen/Panel/Content/Display.visible = state == State.PAUSED
	screen.show()
	if screen_fade and screen_fade.is_valid():
		screen_fade.kill()
	screen.modulate.a = 0.63
	screen_fade = screen.create_tween()
	screen_fade.tween_property(screen, "modulate:a", 1.0, 0.16)
	primary_button.focus_mode = Control.FOCUS_ALL
	restart_button.focus_mode = Control.FOCUS_ALL
	$Screen/Panel/Content/Menu.focus_mode = Control.FOCUS_ALL
	primary_button.grab_focus()
	get_tree().paused = true


func _close() -> void:
	state = State.PLAYING
	screen.hide()
	get_tree().paused = false


func _on_primary_pressed() -> void:
	if state == State.DEFEATED:
		restart_requested.emit()
	else:
		_close()


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()

func _on_display_pressed() -> void:
	DisplayPreferences.open_panel(self)
