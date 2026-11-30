extends Node2D

const BLACK := Color("#262827")
const OLIVE := Color("#5a6655")
const STEEL := Color("#899285")
var turns := 0.0
var mode := 0


func _draw() -> void:
	if mode == 0:
		_jeep()
	else:
		_mill()


func _jeep() -> void:
	draw_rect(Rect2(-62, 0, 131, 25), BLACK)
	draw_rect(Rect2(-58, -4, 123, 22), OLIVE)
	draw_rect(Rect2(-63, 18, 134, 5), STEEL.darkened(0.36))
	draw_rect(Rect2(25, -16, 39, 13), OLIVE)
	draw_rect(Rect2(62, -13, 5, 22), STEEL)
	draw_rect(Rect2(59, -11, 8, 5), Color("#b39766"))
	draw_rect(Rect2(15, -15, 4, 28), STEEL.darkened(0.24))
	draw_rect(Rect2(-51, -7, 63, 5), STEEL)
	for p in [-45, 42]:
		var axle := Vector2(p, 29)
		draw_circle(axle, 17, BLACK)
		draw_circle(axle, 10, STEEL.darkened(0.32))
		var radial := Vector2.from_angle(turns) * 8.0
		draw_line(axle - radial, axle + radial, OLIVE, 2)
	for sack in 4:
		draw_rect(Rect2(-54 + sack * 13, -15 - sack % 2 * 3, 12, 8), Color("#746851"))
		draw_rect(Rect2(-53 + sack * 13, -15 - sack % 2 * 3, 9, 2), Color("#a08b69"))


func _mill() -> void:
	draw_rect(Rect2(-55, -42, 110, 42), BLACK)
	draw_rect(Rect2(-49, -39, 98, 35), OLIVE)
	draw_colored_polygon(PackedVector2Array([Vector2(-44, -83), Vector2(36, -83),
		Vector2(21, -47), Vector2(-24, -47)]), STEEL.darkened(0.35))
	draw_line(Vector2(-44, -82), Vector2(36, -82), STEEL, 3)
	for motor in [-31, 29]:
		var pivot := Vector2(motor, -31)
		draw_circle(pivot, 16, BLACK)
		draw_circle(pivot, 13, STEEL)
		for rib in 5:
			draw_line(pivot, pivot + Vector2.from_angle(turns + rib * TAU / 5.0) * 12,
				BLACK, 2)
		draw_circle(pivot, 4, OLIVE)
	draw_rect(Rect2(-14, -46, 25, 45), OLIVE.darkened(0.33))
	for bean in 6:
		draw_rect(Rect2(-8 + bean % 3 * 5, -39 + fposmod(turns * 7 + bean * 8, 36), 2, 3), Color("#a5775c"))
