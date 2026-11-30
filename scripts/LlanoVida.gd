extends Node2D

const INK := Color("#343334")
const SHADE := Color("#56463d")
const TAN := Color("#816754")
const PALE := Color("#b3ad99")
const METAL := Color("#63635b")
var kind := 0
var phase := 0.0


func _draw() -> void:
	match kind:
		0: _grazing(false)
		1: _grazing(true)
		2: _capybara()
		3: _heron()
		4: _boat(false)
		5: _boat(true)
		6: _pump()


func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _grazing(horse: bool) -> void:
	var h := 31 if horse else 23
	var back := -54 if horse else -42
	var shift := roundf(sin(phase) * 2)
	draw_colored_polygon(PackedVector2Array([Vector2(-36, -h - 18), Vector2(-22, back),
		Vector2(28, back), Vector2(37, -h - 11), Vector2(27, -h),
		Vector2(-35, -h)]), SHADE)
	_rect(-32, back + 4, 61, 8, TAN.darkened(0.13))
	for hoof in [-29, -18, 17, 26]:
		var foot := Vector2(hoof + (shift if hoof % 2 else -shift), 0)
		draw_line(Vector2(hoof, -h - 1), foot - Vector2(0, 3), SHADE.darkened(0.19), 5)
		draw_line(foot - Vector2(2, 1), foot + Vector2(3, -1), INK, 3)
	var head := Vector2(40, -h - 6 + roundf(sin(phase * 0.67) * 6))
	draw_line(Vector2(26, -h - 9), head - Vector2(3, 3), SHADE, 12)
	_rect(head.x - 10, head.y - 8, 23, 13, TAN)
	_rect(head.x + 5, head.y - 1, 9, 6, SHADE)
	_rect(head.x + 3, head.y - 5, 2, 2, INK)
	if horse:
		draw_line(Vector2(29, back - 2), Vector2(32, -h - 3), INK, 5)
		_rect(head.x - 8, head.y - 14, 3, 9, SHADE)
	else:
		draw_line(head + Vector2(-4, -6), head + Vector2(-13, -16), PALE, 3)
		draw_line(head + Vector2(1, -5), head + Vector2(11, -12), PALE, 3)
	draw_line(Vector2(-34, -h - 11), Vector2(-43 + shift * 2, -8), INK, 3)


func _capybara() -> void:
	var bend := roundf(sin(phase) * 2)
	draw_colored_polygon(PackedVector2Array([Vector2(-25, -12), Vector2(-19, -24),
		Vector2(4, -24), Vector2(12, -20), Vector2(19, -24), Vector2(29, -15),
		Vector2(29, -7), Vector2(9, -5), Vector2(-22, -6)]), TAN)
	_rect(-21, -7, 8, 7, SHADE)
	_rect(11, -7, 7, 7, SHADE)
	_rect(17, -26 + bend, 6, 6, SHADE)
	_rect(22, -19, 3, 2, INK)
	_rect(24, -13, 6, 4, SHADE)
	_rect(-19, -21, 22, 4, TAN.lightened(0.16))


func _heron() -> void:
	var bend := 3 * sin(phase * 0.8)
	for leg in [-5, 1]:
		draw_polyline(PackedVector2Array([Vector2(leg, -25), Vector2(leg + 2, -12),
			Vector2(leg + 4, -2), Vector2(leg + 9, -1)]), TAN, 2)
	draw_colored_polygon(PackedVector2Array([Vector2(-24, -32), Vector2(-12, -41),
		Vector2(14, -40), Vector2(19, -32), Vector2(7, -25), Vector2(-13, -26)]), PALE)
	var neck := PackedVector2Array([Vector2(12, -35), Vector2(16, -50),
		Vector2(12 + bend, -64), Vector2(25 + bend, -67)])
	draw_polyline(neck, PALE, 4)
	_rect(25 + bend, -68, 12, 2, TAN)
	_rect(23 + bend, -69, 2, 2, INK)


func _boat(barge: bool) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-67, -7), Vector2(69, -7),
		Vector2(54, 24), Vector2(-46, 26)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-62, -3), Vector2(65, -3),
		Vector2(52, 17), Vector2(-44, 20)]), TAN.darkened(0.22))
	for plank in 12:
		_rect(-50 + plank * 9, 5, 8, 2, TAN.lightened(0.18))
	if barge:
		_rect(-29, -24, 16, 17, TAN.darkened(0.22))
		_rect(23, -21, 21, 14, SHADE)
	else:
		var end := Vector2(45, 19) + Vector2.from_angle(phase) * 7
		draw_line(Vector2(23, -21), end, TAN, 3)
		draw_line(end, end + Vector2(8, 7), SHADE, 5)


func _pump() -> void:
	var axle := Vector2(-4, -105)
	var angle := sin(phase * 0.61) * 0.27
	var head := axle + Vector2(89, 0).rotated(angle)
	var tail := axle + Vector2(-76, 0).rotated(angle)
	draw_line(Vector2(-75, -3), Vector2(77, -3), INK, 7)
	for footing in [-52, 44]:
		draw_line(Vector2(footing, -4), axle, INK, 11)
		draw_line(Vector2(footing + 3, -4), axle, METAL, 3)
	draw_line(head, tail, INK, 15)
	draw_line(head - Vector2(0, 2), tail - Vector2(0, 2), METAL, 6)
	draw_line(head, head + Vector2(0, 31), SHADE, 13)
	draw_line(head + Vector2(0, 25), Vector2(head.x, -1), METAL, 2)
	draw_circle(axle, 9, TAN)
