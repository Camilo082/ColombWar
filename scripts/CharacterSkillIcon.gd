extends Control

var glyph: StringName
var intensity := 1.0


func _draw() -> void:
	var ink := Color("#ffc858") if glyph == &"uribe" else Color("#ff74b1")
	ink.a = intensity
	draw_rect(Rect2(1, 1, 37, 35), Color("#2d2030"))
	draw_rect(Rect2(1,1,37,35), Color("#a98455"), false, 1.0)
	if glyph == &"petro":
		draw_rect(Rect2(8, 4, 23, 2), Color(Color("#f0c45c"), intensity))
		draw_rect(Rect2(8, 6, 23, 1), Color(Color("#639add"), intensity))
		draw_rect(Rect2(8, 7, 23, 1), Color(Color("#cf5362"), intensity))
		draw_rect(Rect2(9, 10, 9, 7), ink)
		draw_rect(Rect2(21, 10, 9, 7), ink)
		draw_rect(Rect2(11, 17, 17, 5), ink)
		draw_rect(Rect2(14, 22, 11, 4), ink)
		draw_rect(Rect2(17, 26, 5, 4), ink)
	else:
		var shield := PackedVector2Array([Vector2(10,9),Vector2(29,9),Vector2(28,21),Vector2(20,30),Vector2(11,21)])
		draw_colored_polygon(shield,ink.darkened(0.25))
		shield.append(shield[0])
		draw_polyline(shield,ink,2.0)
		draw_line(Vector2(20,11),Vector2(20,24),ink,2.0)
