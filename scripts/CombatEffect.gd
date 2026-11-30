extends Node2D

const MAX_BURSTS := 48
static var active_bursts := 0


class Burst extends Node2D:
	var age: float = 0.0
	var spark := false
	var ink: Color
	var directions: PackedVector2Array

	func _process(delta: float) -> void:
		age += delta
		if age >= 0.22:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var progress := clampf(age / 0.22, 0.0, 1.0)
		var spread := 1.0 - pow(1.0 - progress, 2.0)
		var highlight := ink.lightened(0.38)
		if spark and age < 0.085:
			highlight.a = 1.0 - age / 0.085
			draw_rect(Rect2(-8, -1, 17, 3), highlight)
			draw_rect(Rect2(-1, -6, 3, 13), highlight)
			draw_rect(Rect2(-2, -2, 5, 5), Color(1, 0.98, 0.78, highlight.a))
			highlight.a = ink.a
		for index in range(directions.size()):
			var color := ink if index % 2 == 0 else highlight
			color.a *= 1.0 - progress
			var at := (directions[index] * spread).round()
			draw_rect(Rect2(at - Vector2.ONE, Vector2(3.0, 3.0)), color)


static func burst(parent: Node, at: Vector2, color: Color, count: int, radius: float, spark := false) -> void:
	if active_bursts >= MAX_BURSTS or not parent.is_inside_tree():
		return
	count = maxi(2, roundi(count * (0.45 + 0.25 * DisplayPreferences.detail("particles"))))
	var effect := Burst.new()
	active_bursts += 1
	effect.spark = spark and not DisplayPreferences.values.reduced_flashes
	effect.tree_exited.connect(_release_burst)
	var session := parent.get_tree().root.get_node_or_null("LanSession")
	if session != null and session.playing:
		if session.is_host():
			session.capture_effect(at, color, count, radius, spark)
		else:
			effect.process_mode = Node.PROCESS_MODE_ALWAYS
	effect.ink = color
	for index in range(count):
		var angle := TAU * float(index) / float(count)
		effect.directions.append(Vector2.from_angle(angle) * radius)
	effect.z_index = 4
	parent.add_child(effect)
	effect.global_position = at


static func _release_burst() -> void:
	active_bursts -= 1


static func falling_sprite(parent: Node, source: Sprite2D) -> void:
	var afterimage := Sprite2D.new()
	afterimage.texture = source.texture
	afterimage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	afterimage.flip_h = source.flip_h
	afterimage.scale = source.scale
	afterimage.modulate = source.modulate
	parent.add_child(afterimage)
	afterimage.global_position = source.global_position
	var direction := 1.0 if source.flip_h else -1.0
	var animation := afterimage.create_tween().set_parallel()
	animation.tween_property(afterimage, "rotation", direction * 0.55, 0.24)
	animation.tween_property(afterimage, "position", afterimage.position + Vector2(direction * 13, 4), 0.24)
	animation.tween_property(afterimage, "modulate:a", 0.0, 0.24)
	animation.chain().tween_callback(afterimage.queue_free)

class Brass extends Node2D:
	var motion: Vector2
	var life := 0.24

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		motion.y += 690.0 * delta
		position += motion * delta
		rotation += delta * 17.0

	func _draw() -> void:
		draw_rect(Rect2(-2, -1, 4, 2), Color("#edbb58"))
		draw_rect(Rect2(-2, -1, 1, 2), Color("#a76839"))


static func eject_brass(parent: Node, at: Vector2, facing: float) -> void:
	var casing := Brass.new()
	casing.motion = Vector2(-85.0 * facing, -104.0)
	casing.z_index = 1
	parent.add_child(casing)
	casing.global_position = at


static func explosion(parent: Node, at: Vector2, radius: float) -> void:
	burst(parent, at, Color("#ffa74a"), 12, radius * 0.66)
	burst(parent, at, Color("#fff1b4"), 5, radius * 0.27)
	Sound.play(&"explosion")
	var camera := parent.get_viewport().get_camera_2d()
	if camera != null and camera.has_method(&"shake_near"):
		camera.shake_near(at)


static func hit(parent: Node, at: Vector2, heavy := false) -> void:
	burst(parent, at, Color("#ffad52"), 8 if heavy else 5, 20.0 if heavy else 13.0, true)
	Sound.play(&"impact")
	if heavy:
		var camera := parent.get_viewport().get_camera_2d()
		if camera != null and camera.has_method(&"shake_near"):
			camera.shake_near(at)


static func enemy_hit(target: Node2D, points: int, at: Vector2) -> void:
	var previous: Variant = target.get("hit_points")
	target.call(&"take_projectile_hit", points)
	if previous == null or target.get("hit_points") >= previous:
		return
	hit(target.get_parent(), at, points >= 2)
	if target.has_signal(&"defeated") and target.get("hit_points") <= 0:
		defeat(target.get_parent(), target.global_position)


static func defeat(parent: Node, at: Vector2) -> void:
	burst(parent, at, Color("#ffb372"), 8, 24.0, true)
	Sound.play(&"defeat")
