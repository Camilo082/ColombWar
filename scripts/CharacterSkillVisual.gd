extends Node2D

var shield := false
var slowed := false
var age := 0.0
var counter_flash := 0.0
var guard_facing := 1.0


func flash_guard(direction: float) -> void:
	counter_flash = 0.22
	guard_facing = direction


func _process(delta: float) -> void:
	age += delta
	counter_flash = maxf(0.0, counter_flash - delta)
	if slowed:
		if get_parent().call(&"skill_movement_multiplier") >= 1.0:
			queue_free()
		else:
			queue_redraw()
	elif not shield and age >= 0.65:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if slowed:
		for index in range(3):
			var at := Vector2(-9 + index * 8, -16 + roundf(sin(age * 6 + index) * 5))
			draw_rect(Rect2(at, Vector2(3, 2)), Color("#97b8ff"))
		return
	if shield:
		var pulse := counter_flash / 0.22
		var gold := Color(1.0, 0.75, 0.29, 0.58 + 0.12 * sin(age * 9.0) + 0.24 * pulse)
		var rim := PackedVector2Array([Vector2(-31,-35),Vector2(-17,-56),Vector2(17,-56),Vector2(31,-35),
			Vector2(32,7),Vector2(21,24),Vector2(0,30),Vector2(-21,24),Vector2(-32,7)])
		draw_colored_polygon(rim, Color(0.98, 0.63, 0.18, 0.06 + pulse * 0.12))
		rim.append(rim[0])
		draw_polyline(rim, Color(0.35, 0.17, 0.08, 0.75), 4.0)
		draw_polyline(rim, gold, 1.5)
		for side: float in [-1.0, 1.0]:
			var glint := Vector2(side * 25, -17 + 28.0 * sin(age * 3.7))
			draw_line(glint - Vector2(0, 9), glint + Vector2(0, 7), gold.lightened(0.35), 2.0)
		for index in 9:
			var angle := age * 2.4 + float(index) * TAU / 9.0
			var spark := (Vector2.from_angle(angle) * Vector2(32, 44)).round() + Vector2(0,-11)
			draw_line(spark, spark + Vector2(2.0 + pulse * 5.0, -1), gold.lightened(0.32), 1.0)
		if pulse > 0.0:
			var facing_angle := 0.0 if guard_facing >= 0.0 else PI
			draw_arc(Vector2(0,-11), 33.0 + (1.0-pulse) * 33.0, facing_angle - 1.13, facing_angle + 1.13, 22, Color(1,0.88,0.53,pulse * 0.72), 2.0)
		return
	var expansion := ease(clampf(age / 0.58, 0, 1), 0.7)
	var fade := 1.0 - clampf(age / 0.65, 0, 1)
	var radius := 12.0 + expansion * 168.0
	var stripes := [Color(1.0,0.82,0.26,fade), Color(0.31,0.57,1.0,fade), Color(1.0,0.31,0.36,fade)]
	for index in range(3):
		var ring: float = radius - index * 4.0
		var color: Color = stripes[index]
		for segment in range(42):
			var at := Vector2.from_angle(TAU * float(segment) / 42.0) * Vector2(ring, ring * 0.68)
			draw_rect(Rect2(at.round(), Vector2(4,3)), color)
	for index in range(9):
		var pos := (Vector2.from_angle(index * TAU / 9.0 + age) * radius * 0.72).round()
		_draw_heart(pos, fade)
		var spark := (Vector2.from_angle(index * TAU / 9.0 - age) * Vector2(radius, radius * 0.70)).round()
		draw_rect(Rect2(spark, Vector2(3, 3)), stripes[index % 3])


func _draw_heart(at: Vector2, fade: float) -> void:
	var outline := PackedVector2Array([Vector2(-7,-2),Vector2(-7,-5),Vector2(-5,-7),Vector2(-2,-7),
		Vector2(0,-5),Vector2(2,-7),Vector2(5,-7),Vector2(7,-5),Vector2(7,-2),
		Vector2(4,2),Vector2(0,6),Vector2(-4,2)])
	for i in outline.size():
		outline[i] += at
	draw_colored_polygon(outline, Color(0.96,0.25,0.48,fade))
	outline.append(outline[0])
	draw_polyline(outline, Color(0.44,0.13,0.31,fade), 1)
	draw_line(at + Vector2(-4,-4), at + Vector2(-2,-4), Color(1.0,0.82,0.79,fade), 2)
	draw_line(at + Vector2(3,1), at + Vector2(0,4), Color(0.76,0.16,0.42,fade), 1)

