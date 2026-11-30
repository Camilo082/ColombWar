extends Control

const ROSTER := preload("res://scripts/Roster.gd")
const DIFFICULTIES := ["Normal", "Difícil", "Arcade extremo"]
const EMPTY_ART := preload("res://assets/ui/menu/plaza_del_ocaso.png")

var selected := 0
var overwrite_index := -1
var loading_mode := false

@onready var slots: Array[Button] = [%Slot1, %Slot2, %Slot3]
@onready var confirm_button: Button = %Confirm
@onready var back_button: Button = %Back
@onready var overwrite_dialog: Control = %Overwrite
@onready var replace_button: Button = %Replace
@onready var cancel_replace: Button = %CancelReplace


func _ready() -> void:
	Sound.play_stage(0)
	loading_mode = Campaign.picking_slot_to_load
	if loading_mode:
		%Title.text = "CARGAR PARTIDA"
	for index in slots.size():
		var button := slots[index]
		var slot := Campaign.slot_summary(index)
		var status := "VACÍO"
		if slot.occupied:
			status = "ACTIVO" if index == Campaign.active_slot else "GUARDADO"
		button.text = "ESPACIO %d · %s" % [index + 1, status]
		button.focus_neighbor_left = button.get_path_to(slots[posmod(index - 1, slots.size())])
		button.focus_neighbor_right = button.get_path_to(slots[(index + 1) % slots.size()])
		button.focus_entered.connect(_select.bind(index))
		button.pressed.connect(_select.bind(index))
	confirm_button.pressed.connect(_choose)
	back_button.pressed.connect(Campaign.close_slot_picker)
	replace_button.pressed.connect(_replace)
	cancel_replace.pressed.connect(_restore_actions)
	_select(Campaign.active_slot)
	slots[selected].grab_focus()


func _select(index: int) -> void:
	selected = index
	for slot in slots.size():
		slots[slot].set_pressed_no_signal(slot == selected)
	var record := Campaign.slot_summary(index)
	var portrait: TextureRect = %Portrait
	portrait.texture = ROSTER.portrait(record.profile) if record.profile >= 0 else EMPTY_ART
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if record.profile >= 0 else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.modulate = Color.WHITE if record.profile >= 0 else Color("#b6a5a5")
	%Name.text = ROSTER.profile(record.profile).title if record.profile >= 0 else ("Partida guardada" if record.occupied else "Espacio vacío")
	%Progress.text = "Nivel alcanzado    %02d / %02d" % [record.unlocked, Campaign.LEVELS.size()] if record.occupied else "La campaña comienza en El Congreso."
	%Details.text = "Dificultad    %s\nCréditos      %d\nTiempo        %s\nProgreso      %s" % [
		DIFFICULTIES[clampi(record.difficulty, 0, 2)], record.credits, _duration(record.seconds),
		"Campaña completada" if record.cleared else "%d / %d completados" % [record.levels_completed, Campaign.LEVELS.size()]
	] if record.occupied else "Cada espacio tiene su propio avance y saldo."
	confirm_button.text = "REEMPLAZAR" if record.occupied else "CREAR PARTIDA"
	confirm_button.disabled = Campaign.slot_read_error
	%LoadStatus.hide()
	if loading_mode and not Campaign.slot_read_error:
		_show_load_status(record)
	if Campaign.slot_read_error:
		%Name.text = "Guardados no disponibles"
		%Progress.text = "El archivo de campaña no se pudo abrir."
		%Details.text = "Los datos originales se conservan."


func _show_load_status(record: Dictionary) -> void:
	confirm_button.text = "CARGAR PARTIDA"
	confirm_button.disabled = not record.occupied
	var status: Label = %LoadStatus
	status.show()
	status.add_theme_color_override("font_color", Color("#d5ac7c"))
	if not record.occupied:
		%Progress.text = "Este espacio está vacío."
		%Details.text = ""
		status.text = "Elige un espacio con una partida guardada."
	elif record.checkpoint:
		status.text = "Punto de control · Nivel %02d" % record.resume_level
	elif record.resume_level > 0:
		status.text = "Inicio del nivel %02d" % record.resume_level
	elif record.cleared:
		confirm_button.text = "ABRIR MAPA"
		status.text = "Campaña completada · Mapa de campaña"
	else:
		status.text = "Inicio del nivel %02d" % record.unlocked


func _duration(seconds: float) -> String:
	if seconds < 0.0:
		return "Sin registro"
	var time := floori(seconds)
	return "%02d:%02d:%02d" % [floori(time / 3600.0), floori(time / 60.0) % 60, time % 60]


func _choose() -> void:
	if confirm_button.disabled:
		return
	if loading_mode:
		if not Campaign.load_slot(selected):
			%LoadStatus.add_theme_color_override("font_color", Color("#ff9c87"))
			%LoadStatus.text = "No se pudo cargar este espacio. La partida activa se conserva."
		return
	if not Campaign.slot_summary(selected).occupied:
		Campaign.request_new_slot(selected, false)
		return
	overwrite_index = selected
	%ReplaceTitle.text = "¿REEMPLAZAR EL ESPACIO %d?" % [selected + 1]
	_set_picker_focus(Control.FOCUS_NONE)
	overwrite_dialog.show()
	cancel_replace.grab_focus()


func _replace() -> void:
	var index := overwrite_index
	overwrite_index = -1
	Campaign.request_new_slot(index, true)


func _restore_actions() -> void:
	overwrite_index = -1
	overwrite_dialog.hide()
	_set_picker_focus(Control.FOCUS_ALL)
	confirm_button.grab_focus()


func _set_picker_focus(mode: Control.FocusMode) -> void:
	for button in slots:
		button.focus_mode = mode
	confirm_button.focus_mode = mode
	back_button.focus_mode = mode


func _input(event: InputEvent) -> void:
	var focus := get_viewport().gui_get_focus_owner() as Button
	var joy := event as InputEventJoypadButton
	if not joy or not joy.pressed:
		return
	if joy.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		_back()
	elif joy.button_index == JOY_BUTTON_A and focus != null and not focus.disabled:
		get_viewport().set_input_as_handled()
		focus.pressed.emit()
	elif joy.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and focus in slots:
		get_viewport().set_input_as_handled()
		var step := 1 if joy.button_index == JOY_BUTTON_DPAD_RIGHT else -1
		slots[posmod(selected + step, slots.size())].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	if overwrite_dialog.visible:
		_restore_actions()
	else:
		Campaign.close_slot_picker()
