extends Node2D

const DERRICK := preload("res://assets/characters/abelardo/fracking_premium.png")
var age := 0.0


func _process(delta: float) -> void:
	age += delta
	if age > 0.74:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var alpha := 1.0 - smoothstep(0.34, 0.74, age)
	var y := roundf(19.0 * (1.0 - smoothstep(0.0, 0.14, age)))
	var rig_size := DERRICK.get_size()
	var vibration := roundf(sin(age * 109.0) * (1.0 - smoothstep(0.22, 0.36, age)))
	draw_texture(DERRICK, Vector2(roundf(-rig_size.x * 0.5) + vibration, -rig_size.y + y),
		Color(1.0, 0.97, 0.90, alpha))
	var gold := Color(0.99, 0.67, 0.31, alpha)
	var wave := maxf(0.0, age - 0.10) * 215.0
	for side in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([Vector2.ZERO, Vector2(side * wave * 0.35, 4), Vector2(side * wave * 0.65, -2), Vector2(side * wave, 3)]), gold, 2)
	for i in 18:
		var progress := clampf((age - i % 4 * 0.022) / 0.62, 0.0, 1.0)
		var distance := (i - 8.5) * (2.6 + progress * 12.0)
		var point := Vector2(distance, -3 - sin(progress * PI * 0.76) * (10 + i % 5 * 9)).round()
		var dust := Color(0.63, 0.49, 0.35, alpha * (1.0 - progress) * 0.56)
		var size_px := 2.0 + floorf(progress * 9.0)
		draw_circle(point, size_px, dust)
		if i % 3 == 0 and age > 0.08:
			var ember := Color(1.0, 0.89, 0.51, alpha * (1.0 - progress))
			draw_line(point - Vector2(signf(distance) * 5, -2), point, ember, 1)
