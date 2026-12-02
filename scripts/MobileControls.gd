extends Control

const ZONE := 69.0
const DEAD_ZONE := 14.0
const ACTIONS := [&"shoot", &"melee", &"jump", &"ability", &"dodge", &"slide", &"grenade", &"weapon_cycle", &"pause", &"aim_down", &"ultimate_touch", &"reload_touch"]
const LABELS := ["DISPARO", "GOLPE", "SALTO", "HAB.", "ESQ.", "DESL.", "GRAN.", "ARMA", "II", "ABAJO", "ULT.", "REC."]
const OFFSETS := [Vector2(-53, -112), Vector2(-115, -77), Vector2(-49, -43),
	Vector2(-116, -196), Vector2(-49, -179), Vector2(153, -43),
	Vector2(208, -67), Vector2(-180, -77), Vector2(-40, 130),
	Vector2(204, -128), Vector2(-180, -143), Vector2(-116, -135)]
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
	var window := get_window()
	var safe := DisplayServer.get_display_safe_area()
	if not safe.has_area():
		return bounds
	var inverse := get_viewport().get_stretch_transform().affine_inverse()
	var window_area := Rect2(Vector2(safe.position - window.position), Vector2(safe.size))
	var usable := bounds.intersection(inverse * window_area)
	return usable if usable.has_area() else bounds


func _control_scale(bounds: Rect2) -> float:
	return maxf(0.25, minf(1.0, minf(bounds.size.x / 620.0, bounds.size.y / 420.0)))


func _stick_center() -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	return Vector2(bounds.position.x, bounds.end.y) + Vector2(84, -116) * factor


func _button_center(index: int) -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	var offset: Vector2 = OFFSETS[index]
	var x := bounds.position.x if offset.x > 0 else bounds.end.x
	var y := bounds.position.y if index == 8 else bounds.end.y
	return Vector2(x, y) + offset * factor


func _set_competitive_grenades(count: int) -> void:
	competitive_grenades = count
	queue_redraw()


func _caption(index: int) -> String:
	if index == 8 and LanSession.playing:
		return "SALIR"
	if competitive:
		if index == 0:
			return "ATAQUE"
		if index == 6 and competitive_grenades == 0:
			return "GUARD."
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
	var label_size := maxi(7, roundi(11.0 * factor))
	draw_circle(_stick_center(), ZONE * 0.85 * factor, Color(0.08, 0.09, 0.13, 0.53))
	draw_circle(_stick_center(), ZONE * 0.85 * factor, Color("#ad946499"), false, 1.5)
	draw_circle(_stick_center() + stick_offset.limit_length(37.0 * factor), 23 * factor, Color(0.81, 0.66, 0.44, 0.76))
	for index in ACTIONS.size():
		var point := _button_center(index)
		var tint := Color("#9d704ad9") if held.has(ACTIONS[index]) else Color(0.12, 0.10, 0.15, 0.58)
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
					break
			if event.index not in fingers and not get_tree().paused and stick_id < 0 and event.position.distance_to(_stick_center()) < ZONE * factor:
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
