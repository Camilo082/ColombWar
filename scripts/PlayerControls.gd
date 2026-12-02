extends RefCounted

const ACTIONS := [&"jump", &"shoot", &"ability", &"weapon_cycle", &"melee", &"grenade", &"slide", &"dodge", &"ultimate_touch", &"reload_touch"]
const BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]
const PARTNER_KEYS := [KEY_U, KEY_I, KEY_O, KEY_Y, KEY_H, KEY_M, KEY_COMMA, KEY_PERIOD]
const ACTION_MASK := 1791
const ASSIST_FLAG := 256

var slot: int = 0
var solo: bool = true
var assigned_joypad: int = -1
var locked_slot: bool = false
var move: float = 0.0
var aim: float = 0.0
var held: Dictionary = {}
var edges: Dictionary = {}
var remote: bool = false
var remote_move: float = 0.0
var remote_aim: float = 0.0
var remote_held: int = 0
var remote_edges: int = 0
var remote_tick: int = 0
var using_pad: bool = false
var remote_assist: bool = false
# Activa el reparto competitivo de mandos sin alterar la campaña.
var competitive: bool = false
var device_only := false
var fixed_device := false


func sample() -> void:
	if remote:
		_sample_remote()
		return
	if LanSession.playing and LanSession.network_menu_open:
		move = 0.0
		aim = 0.0
		held.clear()
		edges.clear()
		return
	var devices := Input.get_connected_joypads()
	var pad_index := maxi(0, slot - 1)
	var device := devices[pad_index] if (slot > 0 or solo or competitive) and pad_index < devices.size() else -1
	if assigned_joypad >= 0 or locked_slot:
		device = assigned_joypad
	if not devices.has(device):
		device = -1
	using_pad = device >= 0 and (competitive or Input.is_joy_button_pressed(device, JOY_BUTTON_X))
	var keyboard := slot == 0 and not device_only
	var partner_keyboard := slot == 1 and device < 0 and not device_only
	move = Input.get_axis(&"move_left", &"move_right") if keyboard else 0.0
	aim = Input.get_axis(&"aim_up", &"aim_down") if keyboard else 0.0
	if partner_keyboard:
		move = float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT)))
		aim = float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	if device >= 0:
		var stick_x := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		var stick_y := Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		var pad_x := int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT))
		var pad_y := int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP))
		if move == 0.0:
			move = float(pad_x) if pad_x != 0 else stick_x if absf(stick_x) > 0.32 else 0.0
		if aim == 0.0:
			aim = float(pad_y) if pad_y != 0 else stick_y if absf(stick_y) > 0.55 else 0.0

	for index in range(ACTIONS.size()):
		var action: StringName = ACTIONS[index]
		var pad_held := index < BUTTONS.size() and device >= 0 and Input.is_joy_button_pressed(device, BUTTONS[index])
		var fallback_held := index < PARTNER_KEYS.size() and partner_keyboard and Input.is_physical_key_pressed(PARTNER_KEYS[index])
		var current := (keyboard and Input.is_action_pressed(action)) or pad_held or fallback_held
		edges[action] = (keyboard and Input.is_action_just_pressed(action)) or (current and not held.get(action, false))
		held[action] = current


func mask(states: Dictionary) -> int:
	var bits := 0
	for index in range(ACTIONS.size()):
		if states.get(ACTIONS[index], false):
			bits |= _action_bit(index)
	return bits


func receive(horizontal: float, vertical: float, buttons: int, pressed_bits: int, pad_assist: bool = false) -> void:
	remote_move = horizontal
	remote_aim = vertical
	remote_edges |= pressed_bits | (buttons & ~remote_held)
	remote_held = buttons
	remote_tick = Time.get_ticks_msec()
	remote_assist = pad_assist


func _sample_remote() -> void:
	var fresh := Time.get_ticks_msec() - remote_tick < 450
	using_pad = fresh and remote_assist
	move = remote_move if fresh else 0.0
	aim = remote_aim if fresh else 0.0
	for index in range(ACTIONS.size()):
		var bit := _action_bit(index)
		held[ACTIONS[index]] = fresh and (remote_held & bit) != 0
		edges[ACTIONS[index]] = fresh and (remote_edges & bit) != 0
	remote_edges = 0


static func _action_bit(index: int) -> int:
	# Bit 8 remains reserved for the aim assist flag on the network.
	return 1 << (index + int(index >= BUTTONS.size()))


static func campaign_assignments(count: int, connected: Array, preferred: Array) -> Array[int]:
	var result: Array[int] = []
	result.resize(count)
	result.fill(-1)
	var remaining := connected.duplicate()
	for index in mini(count, preferred.size()):
		var device: int = preferred[index]
		result[index] = device
		remaining.erase(device)
	# Con un mando, se conserva el esquema de teclado J1 y mando J2.
	var order := range(count) if connected.size() > 1 else range(1, count)
	for index in order:
		if not remaining.is_empty() and not connected.has(result[index]):
			result[index] = remaining.pop_front()
	return result


static func reconcile_devices(crew: Array[Node]) -> void:
	var remaining := Input.get_connected_joypads()
	var competitive := false
	for member in crew:
		if member.controls.competitive:
			competitive = true
			break
	for member in crew:
		if member.controls.remote or member.controls.fixed_device:
			continue
		if member.player_slot == 0 and not competitive:
			continue
		member.controls.locked_slot = true
		var index := remaining.find(member.controls.assigned_joypad)
		if index >= 0:
			remaining.remove_at(index)
		else:
			member.controls.assigned_joypad = -1
	for member in crew:
		if member.controls.remote or member.controls.fixed_device:
			continue
		if member.player_slot > 0 and member.controls.assigned_joypad < 0 and not remaining.is_empty():
			member.controls.assigned_joypad = remaining.pop_front()
	if competitive:
		# J2 conserva el primer mando; J1 usa el segundo si existe.
		for member in crew:
			if member.controls.remote or member.controls.fixed_device or member.player_slot != 0:
				continue
			if member.controls.assigned_joypad < 0 and not remaining.is_empty():
				member.controls.assigned_joypad = remaining.pop_front()


func pressed(action: StringName) -> bool:
	return held.get(action, false)


func just_pressed(action: StringName) -> bool:
	return edges.get(action, false)

