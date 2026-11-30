extends Node2D

const RASTER := preload("res://scripts/UrbanRaster.gd")
const LIMITS := [0, 3350, 6850, 10350, 13850, 17600]
const DISTRICTS := ["Candelaria", "Septima", "Transporte", "Nocturno", "Cerros"]
const PLATES := ["candelaria", "septima", "transporte", "noche", "cerros"]

var art: RASTER
var traffic: Node2D
var cabin: AnimatableBody2D
var cable: Line2D
var elapsed := 0.0
@onready var stage: Node2D = get_parent()
@onready var camera: Camera2D = stage.get_node("LevelCamera")
@onready var rain: Node2D = stage.get_node("Weather/Rain")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art = RASTER.new()
	art.art_path = "res://assets/levels/bogotham_10_2/"
	art.material_rows = [Vector2i(0, 242), Vector2i(243, 480), Vector2i(482, 724)]
	add_child(art)
	art.setup(PLATES)
	for index in DISTRICTS.size():
		var district := Node2D.new()
		district.name = DISTRICTS[index]
		district.position.x = LIMITS[index]
		add_child(district)
		var width: int = LIMITS[index + 1] - LIMITS[index]
		art.band(Rect2(district.position.x, 444, width, 120), [0, 0, 1, 2, 0][index], DISTRICTS[index] + "Piso")

	for body in stage.get_node("Street").get_children():
		if body.name != &"Ground" and not str(body.name).ends_with("Boundary"):
			_dress(body)

	for key in ["AscensorPuente", "ServicioAnden", "CabinaCerros"]:
		var tram := stage.get_node(key) as AnimatableBody2D
		_dress(tram)
		for legacy in ["Base", "Edge", "Marker", "Tread", "TreadRight"]:
			tram.get_node(legacy).hide()

	var vehicles: Texture2D = load(art.art_path + "transporte-vehiculos.png")
	var half := vehicles.get_height() / 2
	var bus := art.cut(vehicles, Rect2i(0, 0, vehicles.get_width(), half))
	var tramway := art.cut(vehicles, Rect2i(568, 448, 641, 413))
	var bus_height := 462.0 * bus.get_height() / bus.get_width()
	var articulated := art.sprite(self, bus, Rect2(6920, 444 - bus_height, 462, bus_height), -3)
	articulated.flip_h = true
	traffic = articulated
	traffic.name = "ServicioTroncal"
	traffic.modulate.a = 0
	cabin = stage.get_node("CabinaCerros")
	var cabin_height := 116.0 * tramway.get_height() / tramway.get_width()
	art.sprite(cabin, tramway, Rect2(-58, -8.0 - cabin_height, 116, cabin_height), -2)
	cable = Line2D.new()
	cable.name = "Suspension"
	cable.width = 2
	cable.z_index = -3
	cable.default_color = Color("#36343c")
	cable.position.y = -8.0 - cabin_height
	cabin.add_child(cable)
	var wire := Line2D.new()
	wire.width = 2
	wire.z_index = -4
	wire.default_color = cable.default_color
	wire.points = PackedVector2Array([Vector2(13800, 244), Vector2(14630, 217),
		Vector2(15130, 184), Vector2(15730, 154), Vector2(16600, 125)])
	add_child(wire)
	_dress_crates()


func _district_at(x: float) -> int:
	for i in DISTRICTS.size():
		if x < LIMITS[i + 1]:
			return i
	return DISTRICTS.size() - 1


func _dress(body: Node2D) -> void:
	var collider := body.get_node("CollisionShape2D") as CollisionShape2D
	var extent := (collider.shape as RectangleShape2D).size
	var rim := collider.position - extent * 0.5
	var district := _district_at(body.position.x)
	var bounds := Rect2(rim, extent)
	art.deck(body, bounds, district in [2, 3])
	if collider.one_way_collision and body is StaticBody2D:
		art.trestle(body, bounds, 444.0, false)


func _dress_crates() -> void:
	var crate := preload("res://assets/levels/plaza_estacion_v1/caja.png")
	for prop in stage.get_children():
		if not prop.has_node("Case") or not prop.has_node("Trim") or not prop.has_node("Mark"):
			continue
		for name in ["Case", "Trim", "Mark"]:
			prop.get_node(name).hide()
		art.sprite(prop, crate, Rect2(-22, -21, 44, 42), 0)


func _process(delta: float) -> void:
	elapsed = fposmod(elapsed + delta, 18.0)
	var view := camera.get_screen_center_position()
	art.update_view(view, LIMITS, _district_at(view.x))
	rain.modulate.a = 0.25 + 0.75 * smoothstep(9200.0, 11350.0, view.x)
	var x := 6890.0 + elapsed * 192.0
	traffic.position.x = roundf(x)
	traffic.modulate.a = smoothstep(6940.0, 7170.0, x) * (1.0 - smoothstep(9030.0, 9240.0, x))
	var cable_x := cabin.position.x - LIMITS[4]
	var y := lerpf(217.0, 184.0, inverse_lerp(780.0, 1280.0, cable_x))
	if cable_x > 1280.0:
		y = lerpf(184.0, 154.0, inverse_lerp(1280.0, 1880.0, cable_x))
	cable.points = PackedVector2Array([Vector2(0, y - cable.global_position.y), Vector2.ZERO])



