extends Node2D
## Visor de candidatos R8. No cambia Player ni activa arte en partidas.
const DATA_PATH := "res://assets/r8_modular/manifest.json"
const PIVOT := Vector2(128, 224)
const LONG_GUN_BODIES := "assets/r8_modular/characters/armas_largas.png"
# Fila del atlas y hombros delantero/trasero en las siluetas de suelo y aire.
const LONG_GUN_POSES := {
	"abelardo": [0, Vector2(94, 129), Vector2(147, 132), Vector2(92, 130), Vector2(146, 135), Color("#56513a"), Color("#e4a474")],
	"petro": [1, Vector2(91, 130), Vector2(145, 127), Vector2(103, 132), Vector2(151, 129), Color("#423749"), Color("#dfa178")],
	"uribe": [2, Vector2(93, 120), Vector2(141, 121), Vector2(88, 126), Vector2(138, 124), Color("#c9bb9b"), Color("#e4aa80")],
	"duque": [3, Vector2(96, 130), Vector2(145, 133), Vector2(90, 126), Vector2(151, 128), Color("#37395c"), Color("#e9ac7e")],
	"cepeda": [4, Vector2(95, 132), Vector2(145, 128), Vector2(87, 133), Vector2(150, 137), Color("#564c47"), Color("#e6ac7d")],
}
static var weapon_paths: Dictionary = {}
var catalog: Dictionary = {}

static func weapon_texture(id: String) -> Texture2D:
	if weapon_paths.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if data is Dictionary:
			weapon_paths = data.get("weapons", {})
	var file: String = weapon_paths.get(id, {}).get("texture", "")
	return load("res://" + file) as Texture2D if not file.is_empty() else null
var _textures: Dictionary
var _body: Texture2D
var _hands: Texture2D
var _weapon: Texture2D
var _region := Rect2()
var _placement := Transform2D.IDENTITY
var _grip := Vector2.ZERO
var _source_scale := 1.0
var _direction := 1.0
var _visible_pose := false
var _long_gun_arms: Array[Vector2] = []
var _sleeve := Color.WHITE
var _skin := Color.WHITE
var _body_shift := Vector2.ZERO

func _init(texture_cache: Dictionary = {}) -> void:
	_textures = texture_cache


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if FileAccess.file_exists(DATA_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			catalog = parsed

func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load("res://" + path) as Texture2D
	return _textures[path] as Texture2D

func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))

func clear_pose() -> void:
	_visible_pose = false
	_long_gun_arms.clear()
	_body_shift = Vector2.ZERO
	queue_redraw()

## Solo para revisión explícita. false significa que no debe reemplazarse el arte anterior.
func show_candidate(character: String, clip: String, index: int, weapon_id: String, facing_left: bool = false, one_hand_angle := 0.0) -> bool:
	clear_pose()
	var chars: Dictionary = catalog.get("characters", {})
	var info: Dictionary = chars.get(character, {})
	var seq: Dictionary = info.get("clips", {}).get(clip, {})
	if seq.is_empty() or seq.get("status", "") != "candidata_revision":
		return false
	var frames: Array = seq.get("frames", [])
	if index < 0 or index >= frames.size():
		return false
	var f: Dictionary = info.get("frames", {}).get(frames[index], {})
	var w: Dictionary = catalog.get("weapons", {}).get(weapon_id, {})
	if f.is_empty() or w.is_empty() or not w.has("grip"):
		return false
	var fam: String = w.get("family", "")
	if clip.begins_with("r_") and fam not in ["larga", "pesada"]:
		return false
	if (clip.begins_with("p_") or clip.begins_with("corta_")) and fam != "corta":
		return false
	if clip.begins_with("blanca_") and fam not in ["blanca_corta", "blanca_larga", "contundente"]:
		return false
	# Familias pesadas, contundentes y hojas largas son vistas de compatibilidad, no poses exclusivas.
	var p := _vec(f["primary"])
	var g := _vec(w["grip"])
	var s := float(w["preview_scale"])
	var a := one_hand_angle + float(f.get("weapon_angle", 0.0)) if w.get("support") == null else 0.0
	if w.get("support") != null:
		if f.get("secondary") == null:
			return false
		var delta := _vec(f["secondary"]) - p
		var grip_delta := _vec(w["support"]) - g
		if grip_delta.length() < 0.001:
			return false
		s = delta.length() / grip_delta.length()
		a = delta.angle() - grip_delta.angle()
		if s < 0.19 or s > 0.68:
			return false
	var r: Array = f["region"]
	_region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var body_path: String = f.get("body_atlas", info["body_atlas"])
	if character == "uribe" and f["source"] == "R7":
		body_path = "assets/r8_modular/characters/uribe/pistola_sin_trama.png" if f.has("body_atlas") else "assets/r8_modular/characters/uribe/cuerpo_sin_trama.png"
	_body = _tex(body_path)
	_hands = _tex(f.get("hands_atlas", info["hands_atlas"]))
	_weapon = _tex(w["texture"])
	if _body == null or _hands == null or _weapon == null:
		return false
	_grip = g
	_placement = Transform2D(a, Vector2(s, s), 0.0, p - PIVOT)
	_source_scale = float(info.get("source_scale", {}).get(f["source"], 1.0))
	_direction = -1.0 if facing_left else 1.0
	_visible_pose = true
	queue_redraw()
	return true

func show_long_gun_shot(character: String, frame: int, weapon_id: String, facing_left: bool, angle: float, airborne: bool) -> bool:
	clear_pose()
	var pose: Array = LONG_GUN_POSES.get(character, [])
	var weapon: Dictionary = catalog.get("weapons", {}).get(weapon_id, {})
	if pose.is_empty() or weapon.get("support") == null:
		return false
	_body = _tex(LONG_GUN_BODIES)
	_weapon = _tex(weapon["texture"])
	if _body == null or _weapon == null:
		return false

	_region = Rect2(256 if airborne else 0, pose[0] * 256, 256, 256)
	_source_scale = 1.0
	_direction = -1.0 if facing_left else 1.0
	_grip = _vec(weapon["grip"])
	var support_pixel := _vec(weapon["support"]) - _grip
	var aim := Vector2.from_angle(angle)
	var shoulder_shift := 5.0 if frame == 1 else 0.0
	_body_shift = Vector2(-shoulder_shift * 0.6, 2.0 if airborne and frame == 2 else 0.0)
	var near_shoulder: Vector2 = pose[3] if airborne else pose[1]
	var far_shoulder: Vector2 = pose[4] if airborne else pose[2]
	# Mantener la mano de apoyo en el guardamanos también durante el retroceso.
	var primary := far_shoulder + Vector2(4.0 + absf(aim.y) * 13.0, 14.0) - aim * shoulder_shift - PIVOT
	var magnification := clampf(40.0 / support_pixel.length(), 0.28, 0.56)
	_placement = Transform2D(angle, Vector2.ONE * magnification, 0.0, primary)
	_long_gun_arms.assign([
		near_shoulder + _body_shift - PIVOT, far_shoulder + _body_shift - PIVOT,
		primary, _placement * support_pixel,
	])
	_sleeve = pose[5]
	_skin = pose[6]
	_visible_pose = true
	queue_redraw()
	return true

func weapon_point(pixel: Vector2) -> Vector2:
	var point := _placement * (pixel - _grip)
	return to_global(point * Vector2(_direction, 1) * _source_scale)

func _draw() -> void:
	if not _visible_pose:
		return
	var base := Transform2D(0.0, Vector2(_direction * _source_scale, _source_scale), 0.0, Vector2.ZERO)
	var dest := Rect2(-PIVOT + _body_shift, Vector2(256, 256))
	draw_set_transform_matrix(base)
	draw_texture_rect_region(_body, dest, _region)
	if not _long_gun_arms.is_empty():
		_draw_sleeve(_long_gun_arms[1], _long_gun_arms[3], true)
		_draw_sleeve(_long_gun_arms[0], _long_gun_arms[2], false)
	draw_set_transform_matrix(base * _placement)
	draw_texture(_weapon, -_grip)
	draw_set_transform_matrix(base)
	if _long_gun_arms.is_empty():
		draw_texture_rect_region(_hands, dest, _region)
	else:
		_draw_hand(_long_gun_arms[2], base)
		_draw_hand(_long_gun_arms[3], base)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_sleeve(shoulder: Vector2, hand: Vector2, far_arm: bool) -> void:
	var wrist := hand + Vector2(-6, 5).rotated(_placement.get_rotation())
	var elbow := shoulder.lerp(wrist, 0.46) + (Vector2(0, 8) if far_arm else Vector2(-15, 22))
	var width := 19.0 if far_arm else 25.0
	var outline := _sleeve.darkened(0.70)
	var fabric := _sleeve.darkened(0.27) if far_arm else _sleeve
	var path := PackedVector2Array([shoulder, elbow, wrist])
	draw_polyline(path, outline, width)
	draw_circle(elbow, width * 0.5, outline)
	draw_polyline(path, fabric, width - 5.0)
	draw_circle(elbow, (width - 5.0) * 0.5, fabric)
	draw_polyline(PackedVector2Array([shoulder, elbow + Vector2(1, -4), wrist + Vector2(0, -3)]), fabric.lightened(0.16), 4.0)

func _draw_hand(hand: Vector2, base: Transform2D) -> void:
	draw_set_transform_matrix(base * Transform2D(_placement.get_rotation(), hand))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -4), Vector2(-4, -10), Vector2(6, -9), Vector2(10, -5),
		Vector2(9, 5), Vector2(3, 9), Vector2(-7, 8), Vector2(-10, 4),
	]), _skin.darkened(0.70))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7, -3), Vector2(-3, -7), Vector2(5, -7), Vector2(7, -4),
		Vector2(6, 4), Vector2(2, 6), Vector2(-6, 5),
	]), _skin)
	draw_polyline(PackedVector2Array([Vector2(-5, -2), Vector2(-2, -5), Vector2(4, -5)]), _skin.lightened(0.32), 3.0)
	draw_line(Vector2(1, 1), Vector2(6, 1), _skin.darkened(0.29), 2.0)
