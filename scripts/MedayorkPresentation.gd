extends "res://scripts/CampaignLevelArt.gd"

const RASTER := preload("res://scripts/UrbanRaster.gd")
const DISTRICTS := ["BarrioPaisa", "Comuna13", "Metro", "Metrocable", "MedayorkNocturno"]
const PLATES := ["barrio", "comuna", "metro", "cable", "noche"]
const BORDERS := [0, 2080, 3740, 5530, 7100, 9280]

var art: RASTER
var train_clock := 0.0
var cable: Line2D


func _ready() -> void:
	super()
	stage.get_node("Street/Curb").hide()
	stage.get_node("Street/RainStripe").hide()
	_dress_props()


func _floor_theme() -> int:
	return -1


func _add_layer(_theme: String, index: int) -> void:
	if index != 0:
		return
	art = RASTER.new()
	art.art_path = "res://assets/levels/medayork_10_2/"
	art.material_rows = [Vector2i(105, 279), Vector2i(367, 557), Vector2i(568, 723)]
	add_child(art)
	art.setup(PLATES)


func _add_props(_atlas: Texture2D) -> void:
	pass


func _add_landmarks() -> void:
	for index in DISTRICTS.size():
		var district := Node2D.new()
		district.name = DISTRICTS[index]
		district.position.x = BORDERS[index]
		district.z_index = -4
		add_child(district)
		var width: int = BORDERS[index + 1] - BORDERS[index]
		art.band(Rect2(BORDERS[index], 444, width, 120), [0, 0, 1, 1, 2][index], DISTRICTS[index] + "Paving")

	var vehicles: Texture2D = load(art.art_path + "transporte.png")
	var split := 1565
	var train := art.cut(vehicles, Rect2i(0, 0, split, vehicles.get_height()))
	var cabin := art.cut(vehicles, Rect2i(split, 109, vehicles.get_width() - split, vehicles.get_height() - 109))
	var car := art.sprite(get_node("Metro"), train, Rect2(-510, 302, 520, 139), 0)
	car.name = "PassingTrain"
	car.modulate.a = 0.0
	var cargo := stage.get_node("RooftopCargo") as AnimatableBody2D
	for part in ["Base", "Edge", "Marker", "Tread", "TreadRight"]:
		cargo.get_node(part).hide()
	art.deck(cargo, Rect2(-66, -8, 132, 16), true)
	var gondola := art.sprite(cargo, cabin, Rect2(-43, -107, 86, 99), -2)
	gondola.name = "Cabin"
	cable = Line2D.new()
	cable.name = "Hanger"
	cable.width = 2.0
	cable.default_color = Color("#37343c")
	gondola.add_child(cable)
	var route := Line2D.new()
	route.width = 2.0
	route.default_color = Color("#403c43")
	route.z_index = -3
	route.points = PackedVector2Array([Vector2(5500, 153), Vector2(6240, 166),
		Vector2(6540, 155), Vector2(7170, 132)])
	add_child(route)


func _district_at(x: float) -> int:
	for index in DISTRICTS.size():
		if x < BORDERS[index + 1]:
			return index
	return DISTRICTS.size() - 1


func _dress_street(_texture: Texture2D) -> void:
	for body in stage.get_node("Street").get_children():
		if not body is StaticBody2D or body.name == &"Ground":
			continue
		var collider := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collider == null or not collider.shape is RectangleShape2D:
			continue
		for prop in body.get_children():
			if prop is Polygon2D:
				prop.hide()
		var size := (collider.shape as RectangleShape2D).size
		var bounds := Rect2(collider.position - size * 0.5, size)
		var district := _district_at(body.position.x)
		art.deck(body, bounds, district >= 2)
		if collider.one_way_collision:
			art.trestle(body, bounds, 444.0, false)


func _process(delta: float) -> void:
	var center := camera.get_screen_center_position()
	art.update_view(center, BORDERS, _district_at(center.x))
	var rain := stage.get_node("Weather/Rain") as Node2D
	rain.modulate.a = smoothstep(6750.0, 7350.0, center.x)
	rain.visible = rain.modulate.a > 0.0
	var train := get_node("Metro/PassingTrain") as Node2D
	train_clock = fposmod(train_clock + delta, 14.0)
	train.position.x = roundf(lerpf(-510, 1640, train_clock / 7.0))
	train.modulate.a = smoothstep(0.0, 180.0, train.position.x) * (1.0 - smoothstep(1100.0, 1300.0, train.position.x))
	var cargo := stage.get_node("RooftopCargo") as AnimatableBody2D
	cable.points = PackedVector2Array([cable.to_local(Vector2(cargo.position.x, lerpf(166.0, 155.0, clampf((cargo.position.x - 6240.0) / 300.0, 0.0, 1.0)))),
		cable.to_local(Vector2(cargo.position.x, cargo.position.y - 106))])




func _dress_props() -> void:
	var lamp := preload("res://assets/levels/plaza_estacion_v1/farol.png")
	for piece in stage.get_node("Lights").get_children():
		if piece is Polygon2D and String(piece.name).begins_with("Post"):
			var x: float = (piece.polygon[0].x + piece.polygon[1].x) * 0.5
			var height := 112.0
			var width := height * lamp.get_width() / lamp.get_height()
			art.sprite(self, lamp, Rect2(x - width * 0.5, 444 - height, width, height), -3)
		piece.hide()
	var crate := preload("res://assets/levels/plaza_estacion_v1/caja.png")
	var barrel := preload("res://assets/levels/caribe/barrel.png")
	for prop in stage.get_children():
		if not prop.has_node("Case") or not prop.has_node("Trim") or not prop.has_node("Mark"):
			continue
		for name in ["Case", "Trim", "Mark"]:
			prop.get_node(name).hide()
		art.sprite(prop, barrel if String(prop.name).contains("Barrel") else crate,
			Rect2(-22, -21, 44, 42), 0)
