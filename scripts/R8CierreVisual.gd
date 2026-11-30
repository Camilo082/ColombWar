extends RefCounted
## Selección de respaldo gráfico exclusivamente. No modifica estado, tiempo, munición ni daño.
const INDEX := "res://assets/r8_cierre/indice.json"
var _index: Dictionary = {}
var _cache: Dictionary = {}

func _init() -> void:
	if FileAccess.file_exists(INDEX):
		var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if data is Dictionary:
			_index = data

## exact_original_match: el integrador comprobó la identidad visual del arma R7,
## no basta que el arma pertenezca a la misma familia.
## safe_holster: no hay disparo, recarga ni ataque concurrentes durante toda la maniobra.
## Las dos aprobaciones son específicas de personaje/clip/arma, no globales.
func resolve(character: String, clip: String, exact_original_match: bool = false,
		approved_composite: bool = false, safe_holster: bool = false,
		approved_holster: bool = false) -> Dictionary:
	var row: Dictionary = _index.get(character, {}).get(clip, {})
	if row.is_empty():
		return {}
	var choice: Dictionary = {}
	var kind := ""
	if exact_original_match and approved_composite:
		choice = row.get("compuesto", {})
		kind = "compuesto_r7"
	elif safe_holster and approved_holster and row.get("alternativa") is Dictionary:
		choice = row["alternativa"]
		kind = "movimiento_r6_sin_arma"
	if choice.is_empty():
		return {}
	var path := "res://" + str(choice["resource"])
	if not _cache.has(path):
		if not ResourceLoader.exists(path):
			return {}
		_cache[path] = load(path) as SpriteFrames
	var frames: SpriteFrames = _cache[path]
	var animation := StringName(choice["animation"])
	if frames == null or not frames.has_animation(animation):
		return {}
	if frames.get_frame_count(animation) != int(choice["frames"]):
		return {}
	return {"frames": frames, "animation": animation, "kind": kind,
		"hide_weapon_overlay": true, "hide_hand_overlay": true,
		"pivot_reference": Vector2(128, 224)}

## La autorización se escribe individualmente en el índice después de cotejar
## el arma dibujada con el identificador real de la armería.
func resolve_equipped(character: String, clip: String, weapon: String) -> Dictionary:
	var row: Dictionary = _index.get(character, {}).get(clip, {})
	var approved_weapon: String = row.get("arma_aprobada", "")
	var exact := not approved_weapon.is_empty() and approved_weapon == weapon
	return resolve(character, clip, exact, exact)

## Índice visual por progreso de la acción lógica. No modifica la duración del juego.
func sample(selection: Dictionary, progress: float) -> Texture2D:
	if selection.is_empty():
		return null
	var frames: SpriteFrames = selection["frames"]
	var animation: StringName = selection["animation"]
	var n := frames.get_frame_count(animation)
	if n <= 0:
		return null
	return frames.get_frame_texture(animation, clampi(int(floor(clampf(progress, 0.0, 1.0) * n)), 0, n - 1))
