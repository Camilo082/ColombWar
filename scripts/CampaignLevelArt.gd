extends Node2D
const CampaignActorBase := preload("res://scripts/CampaignActor.gd")

const STONE_RAIL := preload("res://assets/levels/congreso_art/pieces/rail.png")
const FloorArt := preload("res://scripts/StageFloorArt.gd")
const PANORAMAS := [
	preload("res://assets/levels/campaign_art/estacion_panorama.png"),
	preload("res://assets/levels/campaign_art/faroles_panorama.png"),
	preload("res://assets/levels/campaign_art/tunel_panorama.png"),
]
const PROP_LOCATIONS := {
	2: [315, 1040, 1950, 2835, 3400, 4915, 5700, 6430],
	3: [495, 1065, 1940, 2760, 3965, 5430, 6110, 7990, 8730],
	4: [365, 1020, 2240, 3690, 4180, 4925, 6230, 6920],
}
const ART := "res://assets/levels/campaign_art/"
const PROFILES := {
	2: ["centro", ["Skyline", "FarAtmosphere", "NearAtmosphere", "MissionBackdrop"]],
	3: ["faroles", ["Sky", "DistantSkyline", "NearSkyline", "FarAtmosphere", "NearAtmosphere", "MissionBackdrop"]],
	4: ["tunel", ["Sky", "FarSilhouette", "NearSilhouette", "Atmosphere"]],
}
const LAYERS := ["far", "middle", "near_0"]
const SPEEDS := [0.16, 0.36, 0.79]
const CHUNK_WIDTH := 1152
const ARCHITECTURE := ["plaza", "faroles", "tunel"]

var layers: Array[Node2D] = []
var stage: Node2D
var camera: Camera2D
var foliage: Array[Sprite2D] = []
var ambience := 0.0


func _ready() -> void:
	stage = get_parent()
	camera = stage.get_node("LevelCamera")
	var profile: Array = PROFILES[stage.level_number]
	var theme_path := ART + str(profile[0])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for node_name in profile[1]:
		var legacy := stage.get_node_or_null(node_name) as CanvasItem
		if legacy != null:
			legacy.hide()
			legacy.process_mode = Node.PROCESS_MODE_DISABLED
	var street := stage.get_node("Street")
	for old_ground in ["Asphalt", "Floor"]:
		var fill := street.get_node_or_null(old_ground) as CanvasItem
		if fill != null:
			fill.hide()
	var legacy_surfaces := stage.get_node("SurfaceArt") as CanvasItem
	legacy_surfaces.hide()
	legacy_surfaces.process_mode = Node.PROCESS_MODE_DISABLED
	if stage.level_number == 4:
		for light in stage.get_node("TunnelLights").get_children():
			if str(light.name).begins_with("Arch"):
				light.hide()
	for index in LAYERS.size():
		_add_layer(theme_path, index)
	_dress_street(load(theme_path + "_surface.png") as Texture2D)
	_add_props(load(theme_path + "_props.png") as Texture2D)
	_add_landmarks()
	if stage.level_number == 3:
		_add_lamp_details()
	var floor_theme := _floor_theme()
	if floor_theme >= 0:
		var floor_art := FloorArt.new()
		floor_art.name = "PerspectiveFloor"
		floor_art.theme = floor_theme
		floor_art.z_index = -1
		stage.call_deferred("add_child", floor_art)


func _floor_theme() -> int:
	match int(stage.level_number):
		3: return FloorArt.WET_ASPHALT
		4: return FloorArt.BALLAST
		_: return -1

func _add_layer(theme_path: String, index: int) -> void:
	if index == 1 and stage.level_number == 4:
		# La capa intermedia pixel-art se ampliaba 3× y generaba un collage borroso
		# sobre el panorama del túnel.
		return
	if index == 2 and stage.level_number in [2, 3]:
		_add_urban_facades()
		return
	if index == 2 and stage.level_number == 4:
		# El panorama ya dibuja la galería completa del túnel; superponer galerías
		# repetidas creaba un collage de arcos a dos escalas.
		return
	var primary := load(theme_path + "_" + LAYERS[index] + ".png") as Texture2D
	if index == 0:
		primary = PANORAMAS[stage.level_number - 2]
	var variant := primary
	var alternate := theme_path + "_near_1.png"
	if index == 2 and ResourceLoader.exists(alternate):
		variant = load(alternate) as Texture2D
	var holder := Node2D.new()
	holder.name = ["Far", "Middle", "Facades"][index]
	holder.z_index = -7 + index
	add_child(holder)
	layers.append(holder)
	for col in range(4):
		var piece := Sprite2D.new()
		piece.texture = primary if col % 2 == 0 else variant
		piece.centered = false
		piece.position = Vector2((col - 1) * CHUNK_WIDTH, -32)
		var ratio := CHUNK_WIDTH / piece.texture.get_size().x
		piece.scale = Vector2.ONE * ratio
		if index == 0 and col % 2 == 1:
			piece.flip_h = true
		holder.add_child(piece)


func _add_urban_facades() -> void:
	var holder := Node2D.new()
	holder.name = "UrbanFacades"
	holder.z_index = -5
	add_child(holder)
	layers.append(holder)
	var district := _architecture_theme()
	var order := [2, 0, 3, 1, 0, 2]
	var heights := [286.0, 250.0, 306.0, 240.0]
	for index in range(-3, 12):
		var art_index: int = order[posmod(index, order.size())]
		var height: float = heights[art_index]
		_landmark(holder, "%s_facade_%d" % [district, art_index],
			Rect2(index * 268.0, 444.0 - height, height * 0.948, height)).modulate = Color("#cfc6d0")


func _architecture_theme() -> String:
	return ARCHITECTURE[stage.level_number - 2]


func _add_lamp_details() -> void:
	var accents := Node2D.new()
	accents.name = "StreetLightReflections"
	accents.z_index = -1
	add_child(accents)
	var lights := stage.get_node("Lights")
	for child in lights.get_children():
		if not (child is Polygon2D) or not str(child.name).begins_with("Glow"):
			continue
		var glow := child as Polygon2D
		glow.hide()
		var center := (glow.polygon[0] + glow.polygon[1]) * 0.5
		_landmark(accents, "faroles_glow", Rect2(center.x - 82, center.y - 51, 164, 139))
		_landmark(accents, "faroles_glow", Rect2(center.x - 56, 395, 112, 49)).modulate.a = 0.76


func _dress_street(texture: Texture2D) -> void:
	var district := _architecture_theme()
	var paving := load(ART + district + "_paving.png") as Texture2D
	var fascia := load(ART + district + "_platform_edge.png") as Texture2D
	for body in stage.get_node("Street").get_children() + stage.get_children():
		if not (body is StaticBody2D or body is AnimatableBody2D) or body is CampaignActorBase or body.has_signal(&"defeated"):
			continue
		var collider := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collider == null or not (collider.shape is RectangleShape2D):
			continue
		var size := (collider.shape as RectangleShape2D).size
		var top_left := collider.position - size * 0.5
		var ground := size.x > 4000
		var platform := size.y <= 24
		if ground:
			top_left.y += 7
			size.y -= 7
		for visual in body.get_children():
			if visual is Polygon2D and visual.name in [&"Base", &"Surface", &"Edge", &"Marker", &"Trim", &"Tread", &"TreadRight", &"Floor"]:
				visual.hide()
		if ground:
			# El suelo en perspectiva lo dibuja StageFloorArt (asfalto, balasto...).
			continue
		var surface := Sprite2D.new()
		surface.name = "SurfaceTexture"
		surface.texture = paving if ground else fascia if platform else texture
		surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		surface.centered = false
		surface.region_enabled = true
		surface.region_rect = Rect2(Vector2.ZERO, Vector2(size.x * 0.5, size.y * 0.5))
		if platform:
			# Continue the trim beneath the walkable top as visible masonry or brackets.
			surface.region_rect.size.y += 8.0
		surface.position = top_left
		surface.scale = Vector2(2, 2)
		body.add_child(surface)
		if collider.one_way_collision and size.y <= 24 and stage.level_number == 2 and body.position.x < 4250:
			var rail := Sprite2D.new()
			rail.texture = STONE_RAIL
			rail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rail.centered = false
			rail.position = top_left - Vector2(0, 17)
			rail.scale = Vector2(size.x, 17) / STONE_RAIL.get_size()
			rail.modulate = Color(0.70, 0.65, 0.61)
			rail.z_index = -1
			body.add_child(rail)


func _add_props(atlas: Texture2D) -> void:
	var decor := Node2D.new()
	decor.name = "StreetFurniture"
	decor.z_index = -1
	add_child(decor)
	for x in PROP_LOCATIONS[stage.level_number]:
		var alternate := floori(x / 448.0) % 2 != 0
		var region := Rect2(48, 0, 48, 64) if alternate else Rect2(0, 0, 48, 64)
		_prop(decor, atlas, region, Vector2(x, 348))


func _prop(parent: Node, atlas: Texture2D, region: Rect2, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.position = at
	sprite.scale = Vector2(1.5, 1.5)
	parent.add_child(sprite)
	return sprite


func _add_landmarks() -> void:
	var scenery := Node2D.new()
	scenery.name = "DistrictLandmarks"
	scenery.z_index = -3
	add_child(scenery)
	match int(stage.level_number):
		2:
			_landmark(scenery, "plaza_cathedral", Rect2(297, 66, 508, 378))
			for x in [178, 1840, 2860]:
				var tree := _landmark(scenery, "faroles_vines", Rect2(x, 164, 228, 280))
				foliage.append(tree)
			for x in [88, 855, 2470, 3630]:
				_landmark(scenery, "plaza_market", Rect2(x, 306, 176, 138))
			for x in [1140, 2070, 3010, 3930]:
				_landmark(scenery, "centro_arcade", Rect2(x, 184, 352, 260))
			for x in [4250, 5540, 6310]:
				_landmark(scenery, "centro_reservoirs", Rect2(x, 187, 320, 257))
			for x in [4720, 5950, 6645]:
				_landmark(scenery, "station_pump", Rect2(x, 181, 395, 263))
		3:
			for x in [820, 1560, 2260, 4570, 5990, 8280, 8780]:
				_landmark_at(scenery, "faroles_rooftops", x, 444.0, 1.8).modulate = Color("#ab9ea1")
			for x in [2540, 4750, 6685]:
				foliage.append(_landmark_at(scenery, "faroles_vines", x, 444.0, 1.9))
			for x in [1160, 5120, 8100]:
				# Copa colgante en el borde superior, a escala nativa (antes 2.7×).
				_landmark(scenery, "faroles_canopy", Rect2(x, -24, 224, 158)).modulate = Color(0.52, 0.60, 0.52)
			for x in [3010, 7230]:
				_landmark_at(scenery, "faroles_waterfall", x, 444.0, 1.7)
			for x in [4050, 7590]:
				_landmark_at(scenery, "faroles_cabin", x, 444.0, 1.8)
		4:
			for x in [26, 421, 840, 1630, 2140, 2810, 3750, 4210, 5060, 5920, 6390]:
				_landmark_at(scenery, "mine_timbers", x, 444.0, 2.0)
			for x in [1250, 2560, 3260, 4630, 5490, 6930]:
				_landmark_at(scenery, "tunel_ribs", x, 444.0, 2.0)
			for x in [1380, 3320, 4500, 5660, 7070]:
				_landmark_at(scenery, "tunel_manifold", x, 444.0, 1.6)
			for x in [415, 2090, 3590, 5220, 6680]:
				_landmark_at(scenery, "mine_cart", x, 440.0, 2.0)


func _landmark_at(parent: Node2D, key: String, x: float, foot: float, zoom := 2.0) -> Sprite2D:
	# Ancla por pie y conserva la proporción original del sprite.
	var texture := load(ART + key + ".png") as Texture2D
	return _landmark(parent, key, Rect2(x, foot - texture.get_height() * zoom,
		texture.get_width() * zoom, texture.get_height() * zoom))


func _landmark(parent: Node2D, key: String, bounds: Rect2) -> Sprite2D:
	var image := Sprite2D.new()
	image.texture = load(ART + key + ".png") as Texture2D
	image.name = key.to_pascal_case()
	image.centered = false
	image.position = bounds.position
	image.scale = bounds.size / image.texture.get_size()
	parent.add_child(image)
	return image


func _process(delta: float) -> void:
	var center := camera.get_screen_center_position().x
	ambience = fposmod(ambience + delta * 1.25, TAU)
	for plant in foliage:
		if absf(plant.position.x - center) < 980.0:
			plant.skew = sin(ambience + plant.position.x * 0.012) * 0.015
	for index in layers.size():
		var world_phase: float = center * SPEEDS[index]
		layers[index].position.x = floorf(center - fposmod(world_phase, CHUNK_WIDTH * 2))




