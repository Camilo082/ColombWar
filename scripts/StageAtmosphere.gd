extends Node2D

@export var palette: int = 0
@export var level_width: int = 5120
@export var foreground: bool = false

var time: float = 0.0
var refresh: float = 0.0
var view_left: float = 0.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	view_left = camera.get_screen_center_position().x - get_viewport_rect().size.x * 0.5
	if not foreground:
		position.x = floorf(view_left * 0.73)
		return
	time = fposmod(time + delta, TAU * 4.0)
	refresh -= delta
	if refresh <= 0.0:
		refresh = 0.12
		queue_redraw()


func _draw() -> void:
	if foreground:
		_draw_near_details()
	else:
		_draw_distance()


func _draw_distance() -> void:
	for index in range(1, floori(level_width / 165.0)):
		var x := float(index * 165 + index * 27 % 80)
		var y := float(46 + index * 31 % 114)
		var ink := Color(0.37, 0.51, 0.58, 0.29)
		if palette == 2:
			ink = Color(0.55, 0.63, 0.78, 0.56)
			draw_rect(Rect2(x, y, 2, 2), ink)
			if index % 3 == 0:
				draw_rect(Rect2(x + 29, y + 31, 3, 2), ink)
		else:
			draw_rect(Rect2(x, y, 36, 3), ink)
			draw_rect(Rect2(x + 11, y - 3, 14, 3), ink)


func _draw_near_details() -> void:
	var cell := 210 if palette == 0 else 355
	var first := maxi(0, floori((view_left - 100.0) / cell))
	var last := mini(floori(level_width / float(cell)), ceili((view_left + get_viewport_rect().size.x + 100.0) / cell))
	for index in range(first, last):
		var x := float(index * cell + 58 + index * 19 % 68)
		if palette == 0:
			if x < 360 or (x >= 2060 and x <= 2270):
				continue
			var bend := roundf(sin(time * 1.8 + index) * 4.0)
			draw_rect(Rect2(x, 416, 4, 28), Color(0.41, 0.41, 0.33))
			draw_rect(Rect2(x - 12 + bend, 405, 25, 18), Color(0.26, 0.43, 0.38))
			draw_rect(Rect2(x - 7 + bend, 398, 16, 10), Color(0.34, 0.54, 0.44))
		elif palette == 1:
			draw_rect(Rect2(x, 394, 24, 50), Color(0.25, 0.31, 0.34))
			draw_rect(Rect2(x + 3, 400, 18, 13), Color(0.44, 0.51, 0.48))
			for puff in range(3):
				var rise := fposmod(time * 15.0 + puff * 14.0, 43.0)
				draw_rect(Rect2(x + rise * 0.38, 390 - rise, 8, 5), Color(0.65, 0.71, 0.70, (1.0 - rise / 43.0) * 0.31))
		else:
			draw_rect(Rect2(x, 384, 4, 60), Color(0.31, 0.39, 0.46))
			var strength := 0.74 + sin(time * 2.1 + index * 2.2) * 0.13
			draw_rect(Rect2(x - 7, 379, 18, 5), Color(1, 0.70, 0.36, strength))
			draw_rect(Rect2(x - 14, 384, 32, 3), Color(0.93, 0.64, 0.36, strength * 0.22))
