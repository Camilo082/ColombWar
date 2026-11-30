extends Node2D

## Suelo procedural en perspectiva para los escenarios.
## Sustituye la franja plana tipo "muro" bajo la línea de piso por adoquín, mármol,
## asfalto mojado, balasto o losas de muelle, con labio, oclusión y reflejos.
## La geometría es estática: se calcula una vez y Godot la cachea.

const MARBLE := 0
const COBBLE := 1
const WET_ASPHALT := 2
const BALLAST := 3
const DOCK := 4

const DEPTH := 112.0
const ROWS := 7
const SURFACE := 74.0

var theme := MARBLE
var bands: Array[Rect2] = []


func _ready() -> void:
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if bands.is_empty():
		_scan(get_parent())
	queue_redraw()


func add_band(world_rect: Rect2) -> void:
	bands.append(world_rect)
	queue_redraw()


func _scan(node: Node) -> void:
	if node == self:
		return
	if node is StaticBody2D:
		var collider := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collider != null and collider.shape is RectangleShape2D:
			var extent := (collider.shape as RectangleShape2D).size
			if extent.y >= 60.0 and extent.x >= 240.0:
				var center: Vector2 = node.to_global(collider.position)
				bands.append(Rect2(center - extent * 0.5, extent))
				return
	for child in node.get_children():
		_scan(child)


func _draw() -> void:
	for band in bands:
		_floor(band.position.x, band.end.x, roundf(band.position.y))


func _floor(left: float, right: float, top: float) -> void:
	var width := right - left
	var bottom := top + DEPTH
	draw_rect(Rect2(left, top, width, DEPTH), _base())
	# Oclusión bajo el labio: da profundidad y separa el piso de la pared.
	draw_rect(Rect2(left, top + 2.0, width, 8.0), Color(0.0, 0.0, 0.0, 0.30))
	var inner_top := top + 4.0
	var span := SURFACE - 4.0
	for row in range(ROWS):
		var t0 := float(row) / float(ROWS)
		var t1 := float(row + 1) / float(ROWS)
		var ya := inner_top + span * pow(t0, 1.45)
		var yb := inner_top + span * pow(t1, 1.45)
		_row(left, right, ya, yb, t1, row)
	_theme_details(left, right, top, bottom)
	# Canto frontal del piso (grosor visto de lado), más oscuro que la superficie.
	var face := top + SURFACE
	draw_rect(Rect2(left, face, width, bottom - face), _face())
	draw_rect(Rect2(left, face, width, 2.0), _face_top())
	for step in range(5):
		draw_rect(Rect2(left, bottom - 30.0 + step * 6.0, width, 6.0),
			Color(0.0, 0.0, 0.0, 0.05 + step * 0.04))
	# Labio caminable + sombra de contacto.
	draw_rect(Rect2(left, top, width, 3.0), _lip())
	draw_rect(Rect2(left, top + 3.0, width, 2.0), Color(0.0, 0.0, 0.0, 0.30))


func _row(left: float, right: float, ya: float, yb: float, progress: float, row: int) -> void:
	var cell := minf(lerpf(24.0, 104.0, pow(progress, 0.82)) * _cell_factor(), 132.0)
	var phase := fposmod(float(row) * 0.55 + progress * 1.9, 1.0)
	var x := left - cell + phase * cell
	var column := 0
	while x < right:
		var start := maxf(x, left)
		var stop := minf(x + cell, right)
		if stop - start > 0.5:
			var tone := _tone(row, column)
			draw_rect(Rect2(start, ya, stop - start, yb - ya - 1.0), tone)
			draw_rect(Rect2(start, ya, stop - start, 1.0), tone.lightened(0.08))
			draw_rect(Rect2(maxf(stop - 1.0, start), ya, minf(stop - start, 1.0), yb - ya - 1.0), _grout())
		x += cell
		column += 1
	draw_rect(Rect2(left, yb - 1.0, right - left, 1.0), _grout())


func _theme_details(left: float, right: float, top: float, _bottom: float) -> void:
	match theme:
		MARBLE:
			# Junta dorada bajo el labio y velo especular del lustre.
			draw_rect(Rect2(left, top + 6.0, right - left, 1.0), Color(0.72, 0.58, 0.36, 0.55))
			var glare := Color(1.0, 0.93, 0.88, 0.10)
			var x := left
			while x < right:
				draw_rect(Rect2(x, top + 10.0, 46.0, 16.0), glare)
				x += 128.0
		COBBLE:
			var index := 0
			var x := left
			while x < right:
				var jitter := _hash(index, 7) * 18.0
				var y := top + 12.0 + _hash(index, 11) * 42.0
				var size := 3.0 + _hash(index, 13) * 4.0
				draw_rect(Rect2(x + jitter, y, size, size * 0.7), Color(0.44, 0.45, 0.40, 0.55))
				if index % 9 == 0:
					draw_rect(Rect2(x + jitter * 0.4, minf(y + 14.0, top + 54.0), size * 1.6, size),
						Color(0.32, 0.40, 0.27, 0.42))
				x += 37.0
				index += 1
		WET_ASPHALT:
			# Reflejos verticales de los faroles sobre el asfalto húmedo.
			var lamp_x := left + 120.0
			while lamp_x < right:
				var flicker := 0.05 + _hash(int(lamp_x), 3) * 0.05
				for step in range(4):
					var wide := 22.0 + step * 7.0
					draw_rect(Rect2(lamp_x - wide * 0.5, top + 7.0 + step * 12.0, wide, 12.0),
						Color(1.0, 0.72, 0.38, flicker * (1.0 - step * 0.16)))
				lamp_x += 312.0
			var puddle := left + 60.0
			while puddle < right:
				var pan := 34.0 + _hash(int(puddle), 5) * 48.0
				draw_rect(Rect2(puddle, top + 36.0, pan, 15.0), Color(0.36, 0.47, 0.55, 0.22))
				draw_rect(Rect2(puddle + 4.0, top + 38.0, pan - 8.0, 4.0), Color(0.68, 0.82, 0.90, 0.12))
				puddle += 214.0
		BALLAST:
			# Durmientes y rieles del túnel, con balasto suelto alrededor.
			var sleeper := left
			var step := 34.0
			while sleeper < right:
				draw_rect(Rect2(sleeper, top + 14.0, step * 0.34, 44.0), Color(0.20, 0.15, 0.11, 0.85))
				draw_rect(Rect2(sleeper, top + 14.0, step * 0.34, 3.0), Color(0.42, 0.31, 0.23, 0.9))
				sleeper += step
				step = minf(step + 2.0, 58.0)
			_rail(left, right, top + 19.0)
			_rail(left, right, top + 45.0)
		DOCK:
			draw_rect(Rect2(left, top + 5.0, right - left, 3.0), Color(0.20, 0.36, 0.38, 0.55))
			draw_rect(Rect2(left, top + 8.0, right - left, 2.0), Color(0.62, 0.80, 0.78, 0.25))
			var sun := Color(1.0, 0.88, 0.62, 0.07)
			var x := left
			while x < right:
				draw_rect(Rect2(x, top + 10.0, 74.0, 26.0), sun)
				x += 190.0


func _rail(left: float, right: float, y: float) -> void:
	draw_rect(Rect2(left, y, right - left, 6.0), Color(0.16, 0.13, 0.11, 0.92))
	draw_rect(Rect2(left, y + 1.0, right - left, 3.0), Color(0.66, 0.62, 0.56, 0.95))
	draw_rect(Rect2(left, y + 1.0, right - left, 1.0), Color(0.88, 0.85, 0.78, 0.9))


func _hash(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0)


func _cell_factor() -> float:
	match theme:
		DOCK:
			return 1.9
		BALLAST:
			return 0.55
		COBBLE:
			return 0.72
		WET_ASPHALT:
			return 1.15
	return 1.0


func _face() -> Color:
	match theme:
		MARBLE:
			return Color("#4a3a3e")
		COBBLE:
			return Color("#3a352f")
		WET_ASPHALT:
			return Color("#1b1e22")
		BALLAST:
			return Color("#241d18")
		DOCK:
			return Color("#4b3c2c")
	return Color("#222222")


func _face_top() -> Color:
	match theme:
		MARBLE:
			return Color("#7a6266")
		COBBLE:
			return Color("#544c43")
		WET_ASPHALT:
			return Color("#2f333a")
		BALLAST:
			return Color("#3a2e24")
		DOCK:
			return Color("#6a5238")
	return Color("#333333")


func _base() -> Color:
	match theme:
		MARBLE:
			return Color("#6b565b")
		COBBLE:
			return Color("#4d463f")
		WET_ASPHALT:
			return Color("#24272c")
		BALLAST:
			return Color("#31271f")
		DOCK:
			return Color("#6f5941")
	return Color("#404040")


func _lip() -> Color:
	match theme:
		MARBLE:
			return Color("#dccacc")
		COBBLE:
			return Color("#a89e8f")
		WET_ASPHALT:
			return Color("#6b7079")
		BALLAST:
			return Color("#7c6a58")
		DOCK:
			return Color("#d7bd96")
	return Color.WHITE


func _grout() -> Color:
	match theme:
		MARBLE:
			return Color(0.36, 0.29, 0.32, 0.75)
		COBBLE:
			return Color(0.25, 0.23, 0.20, 0.85)
		WET_ASPHALT:
			return Color(0.10, 0.11, 0.13, 0.65)
		BALLAST:
			return Color(0.14, 0.11, 0.09, 0.6)
		DOCK:
			return Color(0.29, 0.23, 0.17, 0.8)
	return Color(0, 0, 0, 0.5)


func _tone(row: int, column: int) -> Color:
	var step := (row + column) % 2
	match theme:
		MARBLE:
			return Color("#a58d90") if step == 0 else Color("#8a7377")
		COBBLE:
			return Color("#7d7364") if step == 0 else Color("#5b544a")
		WET_ASPHALT:
			return Color("#31353b") if step == 0 else Color("#2c3036")
		BALLAST:
			return Color("#4a3d31") if step == 0 else Color("#40352b")
		DOCK:
			return Color("#a98a63") if step == 0 else Color("#9a7c58")
	return Color("#555555")
