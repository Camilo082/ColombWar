extends Control

const ZONE := 69.0
const DEAD_ZONE := 14.0
const ACTIONS := [&"shoot", &"melee", &"jump", &"ability", &"dodge", &"slide", &"grenade", &"weapon_cycle", &"pause", &"aim_down", &"ultimate_touch", &"reload_touch"]
const LABELS := ["DISPARO", "GOLPE", "SALTO", "HAB.", "ESQ.", "DESL.", "GRAN.", "ARMA", "II", "ABAJO", "ULT.", "REC."]
const OFFSETS := [Vector2(-65, -134), Vector2(-159, -154), Vector2(-155, -56),
	Vector2(-237, -145), Vector2(201, -173), Vector2(208, -93),
	Vector2(-239, -66), Vector2(-232, -227), Vector2(-48, 65),
	Vector2(202, -29), Vector2(-150, -239), Vector2(-65, -233)]
const RADII := [45.0, 31.0, 43.0, 29.0, 29.0, 29.0, 29.0, 27.0, 24.0, 23.0, 29.0, 29.0]
const CONFIG_PATH := "user://touch_layout.cfg"
const NAMES := ["Joystick", "Disparo", "Golpe", "Salto", "Habilidad", "Esquivar",
	"Deslizamiento", "Granada", "Cambio de arma", "Pausa", "Abajo", "Definitiva", "Recarga"]
static var icon_cache: Dictionary = {}
var layout: Dictionary = {}
var drag_offset := Vector2.ZERO
var editing := false
var preview_reference := Vector2.ZERO
var selected_index := -1
var drag_id := -2
signal selected_control(index: int)
signal control_moved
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
	if editing and preview_reference.x > 0 and preview_reference.y > 0:
		var display_scale := minf(bounds.size.x / preview_reference.x, bounds.size.y / preview_reference.y)
		return _base_scale(preview_reference) * display_scale
	return _base_scale(bounds.size)


func _base_scale(dimensions: Vector2) -> float:
	return maxf(0.25, minf(1.0, minf(dimensions.x / 680.0, dimensions.y / 460.0)))


func _stick_center() -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	return _position_for(-1, Vector2(bounds.position.x, bounds.end.y) + Vector2(98, -123) * factor)


func _button_center(index: int) -> Vector2:
	var bounds := _safe_rect()
	var factor := _control_scale(bounds)
	var offset: Vector2 = OFFSETS[index]
	var x := bounds.position.x if offset.x > 0 else bounds.end.x
	var y := bounds.position.y if index == 8 else bounds.end.y
	return _position_for(index, Vector2(x, y) + offset * factor)


static func load_layout(path := CONFIG_PATH) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return {}
	var value: Variant = file.get_value("touch", "layout", {})
	return value if value is Dictionary else {}


func save_layout(path := CONFIG_PATH) -> bool:
	var file := ConfigFile.new()
	file.set_value("touch", "layout", layout)
	return file.save(path) == OK


func _entry(index: int) -> Dictionary:
	var value: Variant = layout.get(str(index), {})
	return value if value is Dictionary else {}


func is_visible_control(index: int) -> bool:
	return bool(_entry(index).get("visible", true))


func _radius(index: int) -> float:
	var raw: Variant = _entry(index).get("scale", 1.0)
	var scale_factor := clampf(float(raw), 0.65, 1.65) if raw is float or raw is int else 1.0
	return (ZONE if index == -1 else RADII[index]) * scale_factor * _control_scale(_safe_rect())


func _position_for(index: int, fallback: Vector2) -> Vector2:
	var bounds := _safe_rect()
	var raw: Variant = _entry(index).get("position", null)
	var center := fallback
	if raw is Vector2 and raw.is_finite():
		center = bounds.position + raw.clamp(Vector2.ZERO, Vector2.ONE) * bounds.size
	var radius := _radius(index)
	var safe := bounds.grow(-radius)
	if not safe.has_area():
		return bounds.get_center()
	return center.clamp(safe.position, safe.end)


func _opacity(index: int = -1) -> float:
	var raw: Variant = _entry(index).get("opacity", layout.get("opacity", 0.78))
	return clampf(float(raw), 0.25, 1.0) if raw is float or raw is int else 0.78


func set_control_value(index: int, key: String, value: Variant) -> void:
	var entry := _entry(index).duplicate()
	entry[key] = value
	layout[str(index)] = entry
	queue_redraw()


func layout_valid() -> bool:
	var indices: Array[int] = []
	if is_visible_control(-1):
		indices.append(-1)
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
		if drag_id != -2:
			return
		var found := _hit_control(at, true)
		if found == -2:
			return
		selected_index = found
		drag_id = id
		drag_offset = _center(found) - at
		selected_control.emit(found)
	elif drag_id != id:
		return
	elif released:
		drag_id = -2
	else:
		var bounds := _safe_rect()
		if bounds.has_area():
			set_control_value(selected_index, "position", ((at + drag_offset - bounds.position) / bounds.size).clamp(Vector2.ZERO, Vector2.ONE))
			control_moved.emit()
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


func _center(index: int) -> Vector2:
	return _stick_center() if index == -1 else _button_center(index)


func _hit_control(at: Vector2, include_hidden := false) -> int:
	var best := -2
	var distance := INF
	for index in range(-1, ACTIONS.size()):
		if not include_hidden and not is_visible_control(index):
			continue
		if not editing and (get_tree().paused and index != 8 or index == -1 and stick_id >= 0):
			continue
		var current := at.distance_to(_center(index))
		if current <= _radius(index) and current < distance:
			best = index
			distance = current
	return best


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for index in range(-1, ACTIONS.size()):
		var visible_here := is_visible_control(index)
		if not visible_here and not editing:
			continue
		var point := _center(index)
		var radius := _radius(index)
		var selected := editing and index == selected_index
		var alpha := _opacity(index) * (1.0 if visible_here else 0.42)
		var pressed := stick_id >= 0 if index == -1 else held.has(ACTIONS[index])
		var gold := Color(0.97, 0.76, 0.45, alpha)
		var fill := Color(0.36, 0.12, 0.14, alpha) if pressed or selected else Color(0.10, 0.07, 0.11, alpha)
		draw_circle(point, radius, fill)
		draw_circle(point, radius - 2, gold, false, 3.0 if selected else 1.5, true)
		var icon_at := point + Vector2(0, -radius * 0.15)
		if index == -1:
			icon_at = point + stick_offset.limit_length(radius * 0.46)
		_draw_icon(index, icon_at, radius * 0.52, Color(1, 0.93, 0.79, alpha))
		if index == -1:
			continue
		var caption := _caption(index)
		var label_size := maxi(7, roundi(radius * 0.34))
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		draw_string(font, point + Vector2(-width * 0.5, radius * 0.67), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, gold)


func _draw_icon(index: int, center: Vector2, scale: float, ink: Color) -> void:
	var key := 12 if index == 6 and competitive and competitive_grenades == 0 else index
	if not icon_cache.has(key):
		icon_cache[key] = _icon_paths(key)
	for path: PackedVector2Array in icon_cache[key]:
		var points := PackedVector2Array()
		for point in path:
			points.append(center + point * scale)
		draw_polyline(points, ink, maxf(1.4, scale * 0.14), true)


static func _icon_paths(index: int) -> Array[PackedVector2Array]:
	# Each path uses coordinates on a ten-unit grid centered on the button.
	var paths: Array[String] = []
	match index:
		-1: paths = ["-4,0 4,0", "0,-4 0,4", "-2,-2 0,-4 2,-2", "-2,2 0,4 2,2", "-2,-2 -4,0 -2,2", "2,-2 4,0 2,2"]
		0: paths = ["-4,-2 4,-2 4,0 -1,0 -2,3 -4,3 -3,0 -4,0 -4,-2"]
		1: paths = ["-3,3 -4,0 -3,-2 -2,-1 -1,-3 3,-3 4,-1 3,2 1,3 -3,3", "-1,-1 3,-1"]
		2: paths = ["0,3 0,-4", "-3,-1 0,-4 3,-1"]
		3: paths = ["0,-4 1,-1 4,0 1,1 0,4 -1,1 -4,0 -1,-1 0,-4"]
		4: paths = ["-3,-3 0,0 -3,3", "1,-3 4,0 1,3"]
		5: paths = ["-4,1 1,1 4,-1", "-3,-1 0,-1 2,-3 4,-2", "-4,3 4,3"]
		6: paths = ["-2,-2 -3,0 -2,3 2,3 3,0 2,-2 -2,-2", "-1,-2 -1,-4 2,-4 4,-2", "-3,0 3,0"]
		12: paths = ["-3,-2 0,-4 3,-2 3,1 0,4 -3,1 -3,-2"]
		7: paths = ["-4,-2 4,-2 2,-4", "4,2 -4,2 -2,4"]
		8: paths = ["-1,-3 -1,3", "1,-3 1,3"]
		9: paths = ["0,-3 0,2", "-3,0 0,2 3,0", "-3,4 3,4"]
		10: paths = ["1,-4 -3,0 0,0 -1,4 3,-1 0,-1 1,-4"]
		11: paths = ["3,0 2,-3 -1,-3 -3,-1 -3,1 -1,3 2,2", "3,-3 3,0 0,-1"]
	var result: Array[PackedVector2Array] = []
	for path in paths:
		var points := PackedVector2Array()
		for pair in path.split(" ", false):
			var xy := pair.split(",")
			points.append(Vector2(xy[0].to_float(), xy[1].to_float()) / 5.0)
		result.append(points)
	return result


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
			var index := _hit_control(event.position)
			if index == -1:
				stick_id = event.index
				_move_stick(event.position)
			elif index >= 0:
				fingers[event.index] = [ACTIONS[index]]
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
