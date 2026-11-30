extends Node2D

const RASTER := preload("res://scripts/UrbanRaster.gd")
const CRATE := preload("res://assets/levels/caribe/crate.png")
const BARREL := preload("res://assets/levels/caribe/barrel.png")
const MEGAPHONES := preload("res://assets/bosses/megafono_f3.png")
const RAIN := preload("res://scripts/NightRain.gd")

const LIMITS := [0, 3600, 7600, 11700, 16600]
const DISTRICTS := ["CallesColoniales", "MercadoCaribe", "PuertoMaritimo", "MurallasCosteras"]
const PLATES := ["colonial", "mercado", "puerto", "murallas"]

var art: RASTER
var elapsed := 0.0
var rain: Node2D
var gantry: Texture2D
var crane_lines: Array[Line2D] = []
@onready var stage: Node2D = get_parent()
@onready var camera: Camera2D = stage.get_node("LevelCamera")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art = RASTER.new()
	art.art_path = "res://assets/levels/caribe_10_2/"
	art.material_rows = [Vector2i(0, 233), Vector2i(234, 484), Vector2i(486, 724)]
	add_child(art)
	art.setup(PLATES)
	var crane: Texture2D = load(art.art_path + "grua.png")
	gantry = art.cut(crane, Rect2i(Vector2i.ZERO, Vector2i(crane.get_size())))
	for index in DISTRICTS.size():
		var left: int = LIMITS[index]
		var span: int = LIMITS[index + 1] - left
		art.band(Rect2(left, 444, span, 120), [0, 0, 1, 2][index], DISTRICTS[index] + "Piso")
	for node in stage.get_children():
		var label := String(node.name)
		if label.begins_with("Balcon") or label.begins_with("Grúa") or label.begins_with("Murete"):
			_dress_deck(node, label)
		if label.begins_with("Puesto") or label.begins_with("Cobertura") or label.begins_with("Reserva"):
			_dress_prop(node, BARREL if label in ["Puesto1", "Puesto3"] else CRATE)
		if label.begins_with("Altavoz"):
			var horn := AtlasTexture.new()
			horn.atlas = MEGAPHONES
			horn.region = Rect2(7, 22, 54, 59)
			horn.filter_clip = true
			_dress_prop(node, horn)
	_dress_landmarks()
	rain = RAIN.new()
	rain.modulate.a = 0.20
	stage.get_node("Clima").add_child(rain)


func _dress_landmarks() -> void:
	var palm := preload("res://assets/levels/caribe/palm.png")
	for x in [590, 1710, 2790, 3450, 4400, 6460, 7150, 11800, 13150, 14460, 15670]:
		var height := 104.0 + int(x) % 48
		var size := palm.get_size() / palm.get_height() * height
		art.sprite(self, palm, Rect2(Vector2(x - size.x * 0.5, 444 - height), size), 4).modulate = Color("#a7a79a")
	var stall := preload("res://assets/levels/plaza_estacion_v1/puesto_mercado.png")
	for x in [3900, 4690, 5630, 6880, 7540]:
		var width := 145.0 + int(x) % 43
		var size := stall.get_size() / stall.get_width() * width
		art.sprite(self, stall, Rect2(Vector2(x - width * 0.5, 444 - size.y), size), 4).modulate = Color("#a9988b")

func _bounds(actor: Node2D) -> Rect2:
	var collider := actor.get_node("CollisionShape2D") as CollisionShape2D
	var extent := (collider.shape as RectangleShape2D).size
	return Rect2(collider.position - extent * 0.5, extent)


func _district_at(x: float) -> int:
	for index in DISTRICTS.size():
		if x < LIMITS[index + 1]:
			return index
	return DISTRICTS.size() - 1


func _dress_deck(actor: Node2D, label: String) -> void:
	var bounds := _bounds(actor)
	for piece in actor.get_children():
		if piece is Polygon2D:
			piece.hide()
	art.deck(actor, bounds, _district_at(actor.position.x) == 2)
	if label.begins_with("Grúa"):
		var first: float = actor.position.x + minf(actor.travel.x, 0.0) - 75.0
		var last: float = actor.position.x + maxf(actor.travel.x, 0.0) + 75.0
		art.sprite(self, gantry, Rect2(first, 176, last - first, 268), -2)
		var line := Line2D.new()
		line.width = 2
		line.z_index = -3
		line.default_color = Color("#514a43")
		actor.add_child.call_deferred(line)
		crane_lines.append(line)
	elif label.begins_with("Balcon"):
		art.trestle(actor, bounds, 444.0, false)


func _dress_prop(actor: Node2D, texture: Texture2D) -> void:
	for piece in actor.get_children():
		if piece is Polygon2D:
			piece.hide()
	var bounds := _bounds(actor)
	var size := texture.get_size()
	var scale_factor := minf(bounds.size.x / size.x, bounds.size.y / size.y)
	var fitted := size * scale_factor
	var visual := art.sprite(actor, texture,
		Rect2(bounds.get_center().x - fitted.x * 0.5, bounds.end.y - fitted.y, fitted.x, fitted.y), 0)
	visual.modulate = Color("#b4a9a4")


func _process(delta: float) -> void:
	elapsed = fposmod(elapsed + delta, 120.0)
	var view := camera.get_screen_center_position()
	art.update_view(view, LIMITS, _district_at(view.x))
	var harbor := smoothstep(7600.0, 7860.0, view.x) * (1.0 - smoothstep(11100.0, 11700.0, view.x))
	art.landscape.material.set_shader_parameter("sea_motion", harbor)
	art.landscape.material.set_shader_parameter("tide_time", elapsed)
	rain.modulate.a = lerpf(0.14, 0.68, smoothstep(5350.0, 11900.0, view.x))
	for line in crane_lines:
		var lift := line.get_parent() as Node2D
		if lift != null:
			line.points = PackedVector2Array([Vector2(-38, -8), Vector2(-15, 188 - lift.position.y),
				Vector2(15, 188 - lift.position.y), Vector2(38, -8)])
