extends Control

const ZONE := 86.0
const DEAD_ZONE := 16.0
const ACTIONS := [&"shoot", &"melee", &"jump", &"ability", &"dodge", &"slide", &"grenade", &"weapon_cycle", &"pause"]
const LABELS := ["DISP", "GOLPE", "SALTO", "HAB", "ESQ", "DEF", "GRAN", "ARMA", "II"]
var competitive := false
var competitive_grenades := 0
var fingers: Dictionary = {}
var held: Dictionary = {}
var stick_id := -1
var stick_offset := Vector2.ZERO


static func attach(stage: Node) -> void:
	if not OS.has_feature("android"):
		return
	var layer := CanvasLayer.new()
	layer.layer = 9
	stage.add_child(layer)
	var mobile = load("res://scripts/MobileControls.gd").new()
	mobile.competitive = stage.has_method("cpu_input")
	layer.add_child(mobile)
	if mobile.competitive and stage.crew[0].duel_grenades_enabled:
		mobile._set_competitive_grenades(stage.crew[0].grenades)
		stage.crew[0].grenades_changed.connect(mobile._set_competitive_grenades)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _safe_rect() -> Rect2:
	var bounds := Rect2(Vector2.ZERO, size)
	if not OS.has_feature("android"):
		return bounds
	var screen := Vector2(get_window().size)
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or screen.y <= 0 or not safe.has_area():
		return bounds
	var scale_to_view := size / screen
	var usable := bounds.intersection(Rect2(Vector2(safe.position) * scale_to_view, Vector2(safe.size) * scale_to_view))
	return usable if usable.has_area() else bounds


func _control_scale(bounds: Rect2) -> float:
	return clampf(minf(bounds.size.x / 720.0, bounds.size.y / 480.0), 0.5, 1.0)


func _stick_center() -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	return Vector2(bounds.position.x, bounds.end.y) + Vector2(106, -113) * factor


func _button_center(index: int) -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	if index == 8:
		return Vector2(bounds.end.x, bounds.position.y) + Vector2(-34, 105) * factor
	# Deja margen para la zona de gestos inferior y separa las dos filas táctiles.
	return bounds.end + Vector2(-48 - (index % 4) * 59, -64 - floorf(index / 4.0) * 58) * factor


func _set_competitive_grenades(count: int) -> void:
	competitive_grenades = count
	queue_redraw()


func _caption(index: int) -> String:
	if index == 8 and LanSession.playing:
		return "SALIR"
	if competitive:
		return ["ATQ", "CER", "SALTO", "HAB", "ESQ", "DESL", "GRAN" if competitive_grenades > 0 else "DEF", "ARMA", "II"][index]
	return LABELS[index]


func _process(_delta: float) -> void:
	if get_tree().paused and (stick_id >= 0 or held.keys().any(func(action): return action != &"pause")):
		for id in fingers.keys():
			if &"pause" not in fingers[id]:
				fingers.erase(id)
		stick_id = -1
		stick_offset = Vector2.ZERO
		_sync_actions()
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var factor := _control_scale(_safe_rect())
	var label_size := maxi(8, roundi(10.0 * factor))
	draw_circle(_stick_center(), ZONE * 0.75 * factor, Color(0.12, 0.13, 0.20, 0.64))
	draw_circle(_stick_center() + stick_offset.limit_length(37.0 * factor), 23 * factor, Color(0.81, 0.66, 0.44, 0.76))
	for index in ACTIONS.size():
		var point := _button_center(index)
		var tint := Color("#9d704a") if held.has(ACTIONS[index]) else Color(0.18, 0.15, 0.23, 0.73)
		draw_circle(point, 24 * factor, tint)
		draw_circle(point, 24 * factor, Color(0.86, 0.71, 0.48, 0.8), false, 2.0)
		var caption := _caption(index)
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		draw_string(font, point + Vector2(-width * 0.5, 4), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color("#ffe2b9"))


func _input(event: InputEvent) -> void:
	var factor := _control_scale(_safe_rect())
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if event.index not in fingers:
				return
			fingers.erase(event.index)
			if stick_id == event.index:
				stick_id = -1
				stick_offset = Vector2.ZERO
		else:
			for index in ACTIONS.size():
				if event.position.distance_to(_button_center(index)) <= 25.0 * factor and (not get_tree().paused or index == 8):
					fingers[event.index] = [ACTIONS[index]]
					if index == 5 and not competitive:
						fingers[event.index].append(&"aim_down")
					break
			if not get_tree().paused and stick_id < 0 and event.position.distance_to(_stick_center()) < ZONE * factor:
				stick_id = event.index
				_move_stick(event.position)
			if event.index not in fingers:
				return
	elif event is InputEventScreenDrag and event.index == stick_id and not get_tree().paused:
		_move_stick(event.position)
	else:
		return
	_sync_actions()
	queue_redraw()
	get_viewport().set_input_as_handled()


func _move_stick(at: Vector2) -> void:
	stick_offset = at - _stick_center()
	var actions: Array[StringName] = []
	var dead_zone := DEAD_ZONE * _control_scale(_safe_rect())
	if stick_offset.length_squared() > dead_zone * dead_zone:
		var heading := Vector2.from_angle(snappedf(stick_offset.angle(), PI / 4.0))
		if absf(heading.x) > 0.5:
			actions.append(&"move_right" if heading.x > 0 else &"move_left")
		if absf(heading.y) > 0.5:
			actions.append(&"aim_down" if heading.y > 0 else &"aim_up")
	fingers[stick_id] = actions


func _sync_actions() -> void:
	var next: Dictionary = {}
	for actions in fingers.values():
		for action in actions:
			next[action] = true
	for action in held:
		if action not in next:
			_send(action, false)
	for action in next:
		if action not in held:
			_send(action, true)
	held = next


func _send(action: StringName, pressed: bool) -> void:
	if action == &"pause":
		if LanSession.playing:
			if pressed:
				LanSession.leave.call_deferred()
			return
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
	elif pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		fingers.clear()
		stick_id = -1
		stick_offset = Vector2.ZERO
		_sync_actions()
		queue_redraw()
