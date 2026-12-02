extends Control

const ZONE := 69.0
const DEAD_ZONE := 14.0
const ACTIONS := [&"shoot", &"melee", &"jump", &"ability", &"dodge", &"slide", &"grenade", &"weapon_cycle", &"pause", &"aim_down", &"ultimate_touch", &"reload_touch"]
const LABELS := ["DISPARO", "GOLPE", "SALTO", "HAB.", "ESQ.", "DESL.", "GRAN.", "ARMA", "II", "ABAJO", "ULT.", "REC."]
# Thumb arc on the right; movement and evasive actions on the left.
const OFFSETS := [Vector2(-57, -102), Vector2(-134, -153), Vector2(-140, -61),
	Vector2(-213, -115), Vector2(202, -99), Vector2(183, -37),
	Vector2(-201, -202), Vector2(-123, -226), Vector2(-44, 42),
	Vector2(46, -39), Vector2(-272, -175), Vector2(-48, -190)]
const CONFIG_PATH := "user://touch_layout.cfg"
const HIDDEN_DEFAULT := [9]
var layout: Dictionary = {}
var use_default_positions := false
var editing := false
var selected_index := -1
var drag_id := -2
signal selected_control(index: int)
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
	if not editing:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_on_size_changed)
	layout = load_layout()
	_on_size_changed.call_deferred()


func _on_size_changed() -> void:
	# Keep controls usable if orientation or safe-area changes invalidate a saved layout.
	use_default_positions = false
	if not editing and not layout.is_empty() and size.x > 0 and size.y > 0:
		use_default_positions = not layout_valid()
	queue_redraw()


func _safe_rect() -> Rect2:
	var bounds := Rect2(Vector2.ZERO, size)
	if editing or not OS.has_feature("android"):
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
	return _position_for(-1, Vector2(bounds.position.x, bounds.end.y) + Vector2(92, -118) * factor)


func _button_center(index: int) -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	var offset: Vector2 = OFFSETS[index]
	var x := bounds.position.x if offset.x > 0 else bounds.end.x
	var y := bounds.position.y if index == 8 else bounds.end.y
	return _position_for(index, Vector2(x, y) + offset * factor)


static func load_layout() -> Dictionary:
	var file := ConfigFile.new()
	if file.load(CONFIG_PATH) != OK:
		return {}
	var value: Variant = file.get_value("touch", "layout", {})
	return value if value is Dictionary else {}


func save_layout() -> bool:
	var file := ConfigFile.new()
	file.set_value("touch", "layout", layout)
	return file.save(CONFIG_PATH) == OK


func _entry(index: int) -> Dictionary:
	var value: Variant = layout.get(str(index), {})
	return value if value is Dictionary else {}


func is_visible_control(index: int) -> bool:
	if index in [-1, 8]:
		return true
	return bool(_entry(index).get("visible", index not in HIDDEN_DEFAULT))


func _radius(index: int) -> float:
	var raw: Variant = 1.0 if use_default_positions else _entry(index).get("scale", 1.0)
	var scale_factor := clampf(float(raw), 0.75, 1.65) if raw is float or raw is int else 1.0
	return (ZONE if index == -1 else (40.0 if index in [0, 2] else 26.0)) * scale_factor * _control_scale(_safe_rect())


func _position_for(index: int, fallback: Vector2) -> Vector2:
	var bounds := _safe_rect()
	var raw: Variant = _entry(index).get("position", null)
	var center := fallback
	if not use_default_positions and raw is Vector2 and raw.is_finite():
		center = bounds.position + raw.clamp(Vector2.ZERO, Vector2.ONE) * bounds.size
	var radius := _radius(index)
	var safe := bounds.grow(-radius)
	if not safe.has_area():
		return bounds.get_center()
	return center.clamp(safe.position, safe.end)


func _opacity() -> float:
	var raw: Variant = layout.get("opacity", 0.68)
	return clampf(float(raw), 0.25, 1.0) if raw is float or raw is int else 0.68


func set_control_value(index: int, key: String, value: Variant) -> void:
	var entry := _entry(index).duplicate()
	entry[key] = value
	layout[str(index)] = entry
	queue_redraw()


func layout_valid() -> bool:
	var indices: Array[int] = [-1]
	for index in ACTIONS.size():
		if is_visible_control(index):
			indices.append(index)
	for index in indices:
		var point := _stick_center() if index == -1 else _button_center(index)
		for other in indices:
			if other >= index:
				continue
			var other_point := _stick_center() if other == -1 else _button_center(other)
			if point.distance_to(other_point) < _radius(index) + _radius(other) + 2:
				return false
	return true


func _edit_input(event: InputEvent) -> void:
	var at := Vector2.ZERO
	var id := -2
	var pressed := false
	var released := false
	if event is InputEventScreenTouch:
		at = event.position
		id = event.index
		pressed = event.pressed and not event.canceled
		released = not pressed
	elif event is InputEventScreenDrag:
		at = event.position
		id = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		at = event.position
		id = -1
		pressed = event.pressed
		released = not pressed
	elif event is InputEventMouseMotion and drag_id == -1:
		at = event.position
		id = -1
	else:
		return
	at = get_global_transform_with_canvas().affine_inverse() * at
	if pressed:
		if not Rect2(Vector2.ZERO, size).has_point(at):
			return
		var found := -2
		for index in ACTIONS.size():
			if is_visible_control(index) and at.distance_to(_button_center(index)) <= _radius(index):
				found = index
				break
		if found == -2 and at.distance_to(_stick_center()) <= _radius(-1):
			found = -1
		if found == -2:
			return
		selected_index = found
		drag_id = id
		selected_control.emit(found)
	elif drag_id != id:
		return
	elif released:
		drag_id = -2
	else:
		var bounds := _safe_rect()
		if bounds.has_area():
			set_control_value(selected_index, "position", ((at - bounds.position) / bounds.size).clamp(Vector2.ZERO, Vector2.ONE))
	queue_redraw()
	get_viewport().set_input_as_handled()


func _set_competitive_grenades(count: int) -> void:
	competitive_grenades = count
	queue_redraw()


func _caption(index: int) -> String:
	if index == 8 and LanSession.playing:
		return "II"
	if competitive:
		if index == 0:
			return "ATAQUE"
		if index == 6 and competitive_grenades == 0:
			return "GUARD."
	return LABELS[index]


func _process(_delta: float) -> void:
	if not editing and LanSession.network_menu_open and not fingers.is_empty():
		fingers.clear()
		stick_id = -1
		stick_offset = Vector2.ZERO
		_sync_actions()
		queue_redraw()
		return
	if not editing and get_tree().paused and (stick_id >= 0 or held.keys().any(func(action): return action != &"pause")):
		for id in fingers.keys():
			if &"pause" not in fingers[id]:
				fingers.erase(id)
		stick_id = -1
		stick_offset = Vector2.ZERO
		_sync_actions()
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var alpha := _opacity()
	var stick_radius := _radius(-1)
	draw_circle(_stick_center(), stick_radius, Color(0.08, 0.09, 0.13, alpha * 0.68))
	draw_circle(_stick_center(), stick_radius, Color(0.86, 0.71, 0.48, alpha), false, 3.0 if editing and selected_index == -1 else 1.5)
	draw_circle(_stick_center() + stick_offset.limit_length(stick_radius * 0.55), stick_radius * 0.36, Color(0.81, 0.66, 0.44, alpha))
	for index in ACTIONS.size():
		if not is_visible_control(index):
			continue
		var point := _button_center(index)
		var radius := _radius(index)
		var tint := Color(0.62, 0.44, 0.29, alpha) if held.has(ACTIONS[index]) else Color(0.12, 0.10, 0.15, alpha)
		draw_circle(point, radius, tint)
		draw_circle(point, radius, Color(0.86, 0.71, 0.48, alpha), false, 3.0 if editing and selected_index == index else 2.0)
		var label_size := maxi(7, roundi(radius * 0.45))
		var caption := _caption(index)
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		draw_string(font, point + Vector2(-width * 0.5, label_size * 0.32), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color(1.0, 0.89, 0.73, alpha))


func _input(event: InputEvent) -> void:
	if editing:
		_edit_input(event)
		return
	if LanSession.network_menu_open:
		return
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
				if is_visible_control(index) and event.position.distance_to(_button_center(index)) <= _radius(index) and (not get_tree().paused or index == 8):
					fingers[event.index] = [ACTIONS[index]]
					break
			if event.index not in fingers and not get_tree().paused and stick_id < 0 and event.position.distance_to(_stick_center()) < _radius(-1):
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
	var dead_zone := _radius(-1) * DEAD_ZONE / ZONE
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
				LanSession.toggle_network_menu.call_deferred()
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
