extends Camera2D
## One room at a time. A room change never pans through the empty space between paintings.
@export var target: Node2D
@export var room_stride: float = 5000.0
@export var room_widths: PackedFloat32Array
@export var room_tops: PackedFloat32Array
@export var room_bottoms: PackedFloat32Array
var crew: Array[Node2D] = []
var follow: Vector2
var active_room: int = -1
var look: float = 0.0
var remote_fade: ColorRect
var shake_left := 0.0
func _ready() -> void:
	position_smoothing_enabled = false
	track(target)
	var canvas := CanvasLayer.new()
	canvas.layer = 99
	add_child(canvas)
	remote_fade = ColorRect.new()
	canvas.add_child(remote_fade)
	remote_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	remote_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remote_fade.color = Color(0.04, 0.04, 0.06, 0.0)
	snap_to_target()
func track(member: Node2D) -> void:
	if is_instance_valid(member) and not crew.has(member):
		crew.append(member)
		if member.has_signal(&"repositioned"):
			member.connect(&"repositioned", snap_to_target)
		if member.has_signal(&"damaged"):
			member.connect(&"damaged", _on_damage)
func room_at(x: float) -> int:
	return clampi(floori(x / room_stride), 0, room_tops.size() - 1)
func _set_room(index: int) -> void:
	active_room = index
	limit_left = roundi(index * room_stride)
	limit_right = roundi(index * room_stride + room_widths[index])
	limit_top = ceili(room_tops[index])
	limit_bottom = floori(room_bottoms[index])
func _bounded(v: Vector2) -> Vector2:
	var half := get_viewport_rect().size / (zoom * 2.0)
	var mid := Vector2(limit_left + limit_right, limit_top + limit_bottom) * 0.5
	return v.clamp((Vector2(limit_left, limit_top) + half).min(mid), (Vector2(limit_right, limit_bottom) - half).max(mid))
func snap_to_target() -> void:
	if not is_instance_valid(target) or room_tops.is_empty():
		return
	_set_room(room_at(target.global_position.x))
	var extent := get_viewport_rect().size
	zoom = Vector2.ONE * maxf(extent.x / 960.0, extent.y / 540.0)
	look = 0.0
	shake_left = 0.0
	follow = _bounded(target.global_position - Vector2(0, 100))
	global_position = follow
	force_update_scroll()
func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or room_tops.is_empty():
		return
	var next_room := room_at(target.global_position.x)
	if next_room != active_room:
		snap_to_target()
		if LanSession.playing and not LanSession.is_host():
			remote_fade.color.a = 1.0
			create_tween().tween_property(remote_fade, "color:a", 0.0, 0.24)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var speed: float = 0.0
	var count: int = 0
	for member in crew:
		if not is_instance_valid(member) or float(member.get("health")) <= 0.0 or room_at(member.global_position.x) != active_room:
			continue
		low = low.min(member.global_position)
		high = high.max(member.global_position)
		if member is CharacterBody2D:
			speed += (member as CharacterBody2D).velocity.x
		count += 1
	if count == 0:
		return
	var extent := get_viewport_rect().size
	var base := maxf(extent.x / 960.0, extent.y / 540.0)
	var wanted_zoom := base
	if count > 1:
		wanted_zoom = clampf(minf(extent.x / maxf(960.0, high.x - low.x + 220.0), extent.y / maxf(540.0, high.y - low.y + 220.0)), base * 0.83, base)
	zoom = zoom.lerp(Vector2.ONE * wanted_zoom, 1.0 - exp(-3.0 * delta))
	look = lerpf(look, clampf(speed / (260.0 * count), -1.0, 1.0) * 55.0, 1.0 - exp(-4.0 * delta))
	var desired := (low + high) * 0.5 + Vector2(look, -100.0)
	var diff := desired - follow
	if absf(diff.x) > 25.0:
		follow.x += (diff.x - signf(diff.x) * 25.0) * (1.0 - exp(-12.0 * delta))
	if absf(diff.y) > 75.0:
		follow.y += (diff.y - signf(diff.y) * 75.0) * (1.0 - exp(-6.0 * delta))
	follow = _bounded(follow)
	shake_left = maxf(0.0, shake_left - delta)
	var shake := Vector2.ZERO
	if Campaign.camera_shake and shake_left > 0.0:
		var phase := (0.14 - shake_left) * 92.0
		shake = Vector2(sin(phase), 0.5 * cos(phase)) * shake_left * 16.0
	global_position = _bounded(follow + shake)

func shake_near(at: Vector2) -> void:
	if Campaign.camera_shake and get_screen_center_position().distance_to(at) < 370.0:
		shake_left = 0.14

func _on_damage() -> void:
	if Campaign.camera_shake:
		shake_left = maxf(shake_left, 0.09)
