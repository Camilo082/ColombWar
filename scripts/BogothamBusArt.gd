extends Node2D

const INK := Color("#211f28")
const RED := Color("#773c42")
const TRIM := Color("#a47065")
const STEEL := Color("#505863")
const GLASS := Color("#465260")

var articulation := 0.0
var open_core := false
var flash := 0.0
var wheel_phase := 0


func _draw() -> void:
	var spread := roundf(articulation * 13.0)
	var lift := roundf(articulation * 22.0)
	draw_rect(Rect2(-42, -1 - lift, 84, 24), INK)
	for fold in 12:
		draw_rect(Rect2(-30 + fold * 5, 2 - lift, 2, 29), STEEL.darkened(0.15))
	for unit in [-1, 1]:
		var x: float = unit * (45 + spread)
		var y: float = -lift if unit > 0 else -lift * 0.7
		_section(Vector2(x, y), unit > 0)
		var axle := Vector2(x + unit * 14, 32)
		if lift > 0:
			draw_line(Vector2(x - 17, 14 + y), axle, INK, 10)
			draw_line(Vector2(x - 15, 15 + y), axle - Vector2(0, 3), STEEL, 4)
		_wheel(axle)
	if articulation > 0.16:
		draw_rect(Rect2(-24, -7 - lift, 48, 34), INK)
		draw_rect(Rect2(-18, -2 - lift, 36, 26), STEEL)
		draw_rect(Rect2(-11, 1 - lift, 22, 20),
			Color("#e9bd77") if open_core else Color("#753a43").lightened(flash))
		for column in 4:
			draw_rect(Rect2(-8 + column * 5, 3 - lift, 2, 15), INK)
		for side in [-1, 1]:
			draw_line(Vector2(side * 25, 10 - lift), Vector2(side * (27 + spread), 23.0),
				STEEL.lightened(0.32), 5)


func _section(at: Vector2, cabin: bool) -> void:
	var outline := PackedVector2Array([Vector2(-47, 26), Vector2(-47, -15),
		Vector2(-38, -24), Vector2(35, -24), Vector2(49, -13), Vector2(49, 23),
		Vector2(42, 29), Vector2(-43, 29)])
	for index in outline.size():
		outline[index] += at
	draw_colored_polygon(outline, INK)
	draw_rect(Rect2(at + Vector2(-43, -18), Vector2(87, 41)), RED.lightened(flash * 0.2))
	draw_rect(Rect2(at + Vector2(-40, -18), Vector2(79, 3)), TRIM)
	draw_rect(Rect2(at + Vector2(-41, 5), Vector2(84, 3)), TRIM.darkened(0.24))
	draw_rect(Rect2(at + Vector2(-44, 22), Vector2(91, 4)), STEEL)
	for pane in 4:
		var x := -40 + pane * 22
		draw_rect(Rect2(at + Vector2(x, -12), Vector2(19, 16)), INK)
		draw_rect(Rect2(at + Vector2(x + 2, -10), Vector2(15, 12)), GLASS)
		draw_rect(Rect2(at + Vector2(x + 3, -9), Vector2(9, 2)), GLASS.lightened(0.33))
		for rivet in 4:
			var scratch := Vector2(x + 4 + rivet * 3, 13 + posmod(pane + rivet, 5))
			draw_rect(Rect2(at + scratch, Vector2(1, 1)), TRIM.darkened(0.06))
	if cabin:
		draw_rect(Rect2(at + Vector2(27, 10), Vector2(16, 8)), INK)
		draw_rect(Rect2(at + Vector2(35, 11), Vector2(8, 5)), Color("#d5ac76"))
	else:
		draw_rect(Rect2(at + Vector2(-43, 11), Vector2(7, 5)), Color("#b76558"))


func _wheel(at: Vector2) -> void:
	draw_circle(at, 14, INK)
	draw_circle(at, 9, STEEL.darkened(0.25))
	draw_circle(at, 5, STEEL.lightened(0.15))
	draw_rect(Rect2(at + Vector2(-1 + wheel_phase, -2), Vector2(2, 4)), INK)
