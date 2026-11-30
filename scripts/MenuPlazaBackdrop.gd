extends Control

## Fondo cinematográfico del menú: plaza colonial colombiana al atardecer.
## Compone piezas PNG de alta definición con parallax, luz y ambiente animado.

const DISENO := Vector2(960.0, 540.0)
const UI := "res://assets/ui/menu/"
const PLAZA := "res://assets/levels/plaza_estacion_v1/"
const CONGRESO := "res://assets/levels/congreso_art/pieces/"

const MEDIO := [
	{"n": "casa_colonial", "pie": Vector2(918.0, 408.0), "zoom": 0.34, "f": 0.30, "tinte": Color("#efd3c6")},
	{"n": "iglesia", "pie": Vector2(34.0, 428.0), "zoom": 0.53, "f": 0.42, "tinte": Color("#fff2de")},
	{"n": "casa_colonial", "pie": Vector2(762.0, 426.0), "zoom": 0.50, "f": 0.42, "tinte": Color("#ffe8d4")},
	{"n": "puesto_mercado", "pie": Vector2(-34.0, 545.0), "zoom": 0.62, "f": 0.62, "tinte": Color("#ffe5cc")},
	{"n": "fuente", "pie": Vector2(486.0, 546.0), "zoom": 0.38, "f": 0.55, "tinte": Color("#f7e9df")},
]
const CERCA := [
	{"n": "arbol", "pie": Vector2(186.0, 550.0), "zoom": 0.62, "f": 0.90, "tinte": Color("#f4e6d2")},
	{"n": "arbol", "pie": Vector2(890.0, 552.0), "zoom": 0.66, "f": 1.05, "tinte": Color("#ead9c8")},
	{"n": "puesto_mercado", "pie": Vector2(668.0, 548.0), "zoom": 0.52, "f": 0.86, "tinte": Color("#ffe2c8")},
	{"n": "farol", "pie": Vector2(-12.0, 486.0), "zoom": 0.55, "f": 0.72, "tinte": Color("#e9d8cf")},
	{"n": "farol", "pie": Vector2(858.0, 492.0), "zoom": 0.55, "f": 0.78, "tinte": Color("#e9d8cf")},
]

var fondo: Texture2D
var vineta: Texture2D
var brillo: Texture2D
var brillo_farol: Texture2D
var sombra: Texture2D
var piezas: Dictionary[String, Texture2D] = {}
var nubes: Array[Texture2D] = []
var aves: Array[Texture2D] = []
var hoja: Texture2D
var polvo: Texture2D
var bandera: Texture2D
var banderines: Texture2D

var tiempo := 0.0
var mirada := Vector2.ZERO
var hojas: Array[Dictionary] = []
var motas: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo = load(UI + "fondo_plaza.png")
	vineta = load(UI + "vineta_menu.png")
	brillo = load(UI + "brillo_sol.png")
	brillo_farol = load(UI + "brillo_farol.png")
	sombra = load(UI + "sombra_elipse.png")
	hoja = load(UI + "hoja.png")
	polvo = load(UI + "polvo.png")
	for n in ["iglesia", "casa_colonial", "arbol", "fuente", "farol", "puesto_mercado"]:
		piezas[n] = load(PLAZA + n + ".png")
	bandera = load(CONGRESO + "flag.png")
	banderines = load(CONGRESO + "bunting.png")
	for i in range(1, 4):
		nubes.append(load(UI + "nube_%d.png" % i))
	aves.append(load(UI + "ave_arriba.png"))
	aves.append(load(UI + "ave_abajo.png"))
	rng.seed = 7411
	_preparar_particulas()
	resized.connect(queue_redraw)
	queue_redraw()


func _preparar_particulas() -> void:
	for i in 26:
		hojas.append({
			"x": rng.randf_range(-80.0, 1040.0),
			"y": rng.randf_range(330.0, 540.0),
			"vel": rng.randf_range(9.0, 26.0),
			"fase": rng.randf_range(0.0, TAU),
			"amplitud": rng.randf_range(8.0, 26.0),
			"tinte": [Color("#e8c26a"), Color("#b9784a"), Color("#d98a8e"), Color("#8f9a5a")][i % 4],
			"escala": rng.randf_range(0.8, 1.5),
		})
	for i in 30:
		motas.append({
			"x": rng.randf_range(240.0, 900.0),
			"y": rng.randf_range(330.0, 540.0),
			"vel": rng.randf_range(3.0, 9.0),
			"fase": rng.randf_range(0.0, TAU),
			"alfa": rng.randf_range(0.18, 0.55),
		})


func _process(delta: float) -> void:
	tiempo += delta
	var vista := get_viewport_rect().size
	var raton := get_viewport().get_mouse_position() / vista - Vector2(0.5, 0.5)
	var destino := Vector2(
		clampf(raton.x * 2.2, -1.0, 1.0) + sin(tiempo * 0.23) * 0.18,
		clampf(raton.y * 2.0, -1.0, 1.0))
	mirada = mirada.lerp(destino, minf(1.0, delta * 3.2))
	queue_redraw()


func _draw() -> void:
	if fondo == null:
		return
	var cubrir := maxf(size.x / DISENO.x, size.y / DISENO.y)
	var origen := (size - DISENO * cubrir) * 0.5
	draw_set_transform(origen, 0.0, Vector2(cubrir, cubrir))
	draw_texture_rect(fondo, Rect2(Vector2.ZERO, DISENO), false)
	_dibujar_cielo()
	_dibujar_suelo()
	_dibujar_arquitectura()
	_dibujar_ambiente()
	draw_texture_rect(vineta, Rect2(Vector2.ZERO, DISENO), false)
	# grado de color: frío arriba, cálido abajo
	draw_rect(Rect2(0, 0, 960, 240), Color(0.20, 0.12, 0.42, 0.05))
	draw_rect(Rect2(0, 300, 960, 240), Color(1.0, 0.52, 0.22, 0.045))


func _dibujar_cielo() -> void:
	if brillo != null:
		var pulso := 0.16 + 0.025 * sin(tiempo * 0.9)
		draw_texture_rect(brillo, Rect2(700 - 190, 288 - 190, 380, 380), false,
			Color(1.0, 0.78, 0.5, pulso))
	# nubes cálidas a distintas profundidades
	for i in nubes.size():
		var ancho := 210.0 + i * 55.0
		var alto := ancho * 0.367
		var x := fposmod(tiempo * (5.0 + i * 2.6) + [90.0, 520.0, 760.0][i], 1380.0) - 220.0
		var y: float = [64.0, 132.0, 38.0][i]
		var vaiven := sin(tiempo * 0.14 + i) * 4.0
		draw_texture_rect(nubes[i], Rect2(x - mirada.x * 5.0, y + vaiven - mirada.y * 2.0, ancho, alto),
			false, Color(1.0, 0.86, 0.84, 0.62 + i * 0.05))
	# banderines de fiesta
	var ancho_b := 109.0 * 0.55
	for i in 9:
		var bx := 228.0 + i * (ancho_b - 2.0)
		var by := -9.0 + sin(tiempo * 0.7 + i * 0.8) * 1.8 - mirada.y * 1.5
		draw_texture_rect(banderines, Rect2(bx - mirada.x * 6.0, by, ancho_b, 74.0 * 0.55),
			false, Color(1.0, 0.97, 0.9, 0.94))
	# banderas colombianas suspendidas
	_bandera_en(Vector2(24.0, 4.0), 0.45, 0.0)
	_bandera_en(Vector2(876.0, 4.0), 0.45, 1.7)
	# aves
	for i in 4:
		var ax := fposmod(tiempo * (15.0 + i * 3.0) + i * 310.0, 1180.0) - 90.0
		var ay: float = [118.0, 92.0, 164.0, 140.0][i] + sin(tiempo * 1.1 + i * 1.4) * 8.0
		var frame := aves[int(tiempo * 7.0 + i) % 2]
		draw_texture_rect(frame, Rect2(ax - mirada.x * 9.0, ay - mirada.y * 4.0, 22, 15), false,
			Color(0.24, 0.16, 0.20, 0.86))


func _bandera_en(pos: Vector2, escala: float, fase: float) -> void:
	if bandera == null:
		return
	var alto := 116.0 * escala
	var ancho := 80.0 * escala
	draw_rect(Rect2(pos.x - 2, pos.y - 6, 3, alto + 16), Color("#2a1c1a"))
	draw_rect(Rect2(pos.x - 3, pos.y - 10, 5, 4), Color("#d9a94e"))
	var filas := 14
	var franja := 116.0 / filas
	for fila in range(filas):
		var onda := sin(tiempo * 1.6 + fase + fila * 0.38) * fila * 0.11 * escala
		draw_texture_rect_region(bandera,
			Rect2(pos.x + onda - mirada.x * 6.0, pos.y + fila * franja * escala, ancho, franja * escala + 0.6),
			Rect2(0, fila * franja, 80, franja), Color(1.0, 0.95, 0.92, 0.96))


func _dibujar_suelo() -> void:
	# neblina cálida sobre el empedrado lejano y sombra al pie
	for i in 7:
		var alfa := 0.085 * (1.0 - i / 7.0)
		draw_rect(Rect2(0, 340 + i * 7, 960, 8), Color(1.0, 0.72, 0.48, alfa))
	draw_rect(Rect2(0, 500, 960, 40), Color(0.10, 0.05, 0.09, 0.16))


func _dibujar_arquitectura() -> void:
	for dato in MEDIO:
		_pieza(dato, true)
	for dato in CERCA:
		_pieza(dato, true)


func _pieza(dato: Dictionary, con_sombra: bool) -> void:
	var tex := piezas.get(dato["n"]) as Texture2D
	if tex == null:
		return
	var zoom: float = dato["zoom"]
	var factor: float = dato["f"]
	var pie: Vector2 = dato["pie"] + Vector2(-mirada.x, -mirada.y * 0.55) * 11.0 * factor
	var medida := tex.get_size() * zoom
	if con_sombra and dato["n"] != "farol":
		var ancho_sombra := medida.x * 0.72
		draw_texture_rect(sombra,
			Rect2(pie.x + medida.x * 0.5 - ancho_sombra * 0.5, pie.y - 10, ancho_sombra, ancho_sombra * 0.24),
			false, Color(1, 1, 1, 0.7))
	draw_texture_rect(tex, Rect2(pie.x, pie.y - medida.y, medida.x, medida.y), false, dato["tinte"])


func _dibujar_ambiente() -> void:
	# agua de la fuente
	var base := Vector2(486, 546)
	var tinte := Color(0.72, 0.90, 1.0, 0.75)
	for i in 9:
		var caida := fposmod(tiempo * 26.0 + i * 5.4, 62.0)
		var x := base.x + 54.0 + sin(tiempo * 2.0 + i) * 9.0 + (i % 3 - 1) * 5.0
		var y := base.y - 104.0 + caida
		draw_rect(Rect2(x, y, 2, 4), tinte)
	for i in 3:
		var brillo_x := base.x + 42.0 + i * 16.0 + sin(tiempo * 1.4 + i) * 3.0
		draw_rect(Rect2(brillo_x, base.y - 26.0, 11, 2), Color(0.78, 0.94, 1.0, 0.36))
	# faroles: halo y charco de luz
	for pos in [Vector2(42.0, 312.0), Vector2(936.0, 320.0)]:
		var pulso := 0.72 + sin(tiempo * 2.7 + pos.x) * 0.10
		draw_texture_rect(brillo_farol,
			Rect2(pos.x - 70.0 - mirada.x * 8.0, pos.y - 70.0 - mirada.y * 5.0, 140, 140), false,
			Color(1.0, 0.72, 0.34, 0.30 * pulso))
		draw_texture_rect(brillo_farol,
			Rect2(pos.x - 120.0, pos.y + 175.0, 240, 72), false,
			Color(1.0, 0.66, 0.30, 0.16 * pulso))
	# hojas al viento
	for p in hojas:
		p["x"] -= p["vel"] * get_process_delta_time()
		if p["x"] < -40.0:
			p["x"] = 1020.0
			p["y"] = rng.randf_range(330.0, 540.0)
		var y: float = p["y"] + sin(tiempo * 1.4 + p["fase"]) * p["amplitud"]
		var esc: float = p["escala"]
		draw_texture_rect(hoja, Rect2(p["x"] - mirada.x * 16.0, y - mirada.y * 10.0, 7 * esc, 5 * esc),
			false, p["tinte"])
	# polvo dorado suspendido
	for p in motas:
		p["y"] -= p["vel"] * get_process_delta_time()
		if p["y"] < 310.0:
			p["y"] = 545.0
			p["x"] = rng.randf_range(180.0, 900.0)
		var y: float = p["y"] + sin(tiempo * 0.8 + p["fase"]) * 4.0
		draw_texture_rect(polvo, Rect2(p["x"], y, 3, 3), false, Color(1.0, 0.86, 0.60, p["alfa"]))
