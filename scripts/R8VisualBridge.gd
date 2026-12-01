extends Node
## Adaptador opt-in para R7. Nunca habilita un arma nueva por sí solo.
## Colocar como hijo de Player y llamar configure() después de inicializar R7.
const CierreVisual := preload("res://scripts/R8CierreVisual.gd")
const Renderer := preload("res://scripts/R8ModularArt.gd")
const NAMES := {0: "abelardo", 1: "petro", 2: "uribe", 4: "duque", 5: "cepeda"}
const AIMED_POSES := {
	"duque": {"p_air_rise": "corta_apunta_arriba", "p_shoot": "corta_apunta_diagonal_suelo"},
	"petro": {"p_air_rise": "corta_apunta_diagonal_ascenso"},
	"cepeda": {"p_air_fall": "corta_apunta_diagonal_baja"},
	"uribe": {"p_air_fall": "corta_apunta_abajo"},
}
const R7_FOOT := Vector2(0, 96)
var actor: Node
var sprite: AnimatedSprite2D
var art
var approved: Dictionary = {} # claves: personaje/arma/clip -> true, tras revisión real
var _was_active := false
var _previous_alpha := 1.0
var _last_pose: Array = []
var _base_scale := Vector2.ONE
var _base_offset := Vector2.ZERO
var _cierre := CierreVisual.new()
var _composite: Sprite2D

func configure(member: Node, approved_clips: Dictionary, texture_cache: Dictionary = {}) -> void:
	if is_instance_valid(art):
		return
	actor = member
	sprite = member.sprite
	_base_scale = sprite.scale
	_base_offset = sprite.offset
	approved = approved_clips.duplicate()
	art = Renderer.new(texture_cache)
	sprite.add_child(art)
	art.z_index = 1
	art.hide()
	_composite = Sprite2D.new()
	_composite.name = "RespaldoCompuestoR7"
	_composite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_composite.hide()
	sprite.add_child(_composite)

func _restore(use_r7_scale := true) -> void:
	_last_pose.clear()
	if is_instance_valid(_composite):
		_composite.hide()
	if is_instance_valid(art):
		art.hide()
	if _was_active and is_instance_valid(sprite):
		sprite.self_modulate.a = _previous_alpha
	_was_active = false
	if not is_instance_valid(sprite) or not is_instance_valid(actor) or not actor.hybrid_combat():
		return
	sprite.scale = _base_scale
	sprite.offset = _base_offset
	if not use_r7_scale or not is_instance_valid(art):
		return
	var clip := String(sprite.animation)
	if clip in ["p_air_rise", "p_air_fall", "knife_air"] or not clip.begins_with("r_") and not clip.begins_with("p_") and not clip.begins_with("knife_"):
		return
	var fighter: String = NAMES.get(actor.profile_index, "")
	var info: Dictionary = art.catalog.get("characters", {}).get(fighter, {})
	var factor := float(info.get("source_scale", {}).get("R7", 1.0))
	if factor > 0.0:
		sprite.scale *= factor
		sprite.offset = (_base_offset + R7_FOOT) / factor - R7_FOOT

func _exit_tree() -> void:
	_restore(false)
	if is_instance_valid(art) and not art.is_queued_for_deletion():
		art.queue_free()
	if is_instance_valid(_composite) and not _composite.is_queued_for_deletion():
		_composite.queue_free()

func _process(_delta: float) -> void:
	sync_pose()

func sync_pose() -> void:
	if not is_instance_valid(actor) or not is_instance_valid(sprite) or not is_instance_valid(art):
		return
	if not actor.hybrid_combat() or actor.hybrid.mode == 0 or not NAMES.has(actor.profile_index):
		_restore()
		return
	var fighter_name: String = NAMES[actor.profile_index]
	var clip := String(sprite.animation)
	var source_clip := clip
	var weapon := "rifle_dorado" if actor.hybrid.mode == 1 else "pistola"
	# Solo clips con correspondencia directa a R7, sin alias ni rellenos.
	if actor.hybrid.mode != 0 and actor.hybrid.blade != "cuchillo" and clip in ["light_1", "light_2", "light_3", "heavy", "air_attack"]:
		weapon = "cuchillo"
		clip = "blanca_" + clip
	elif clip == "knife_air" and actor.hybrid.mode != 0:
		weapon = "cuchillo"
		clip = "blanca_air_attack"
	elif actor.hybrid.mode == 2 and clip in ["p_air_rise", "p_air_fall"]:
		clip = "corta_porte_jump" if clip == "p_air_rise" else "corta_porte_fall"
	elif actor.hybrid.mode == 3 and clip in ["idle", "walk", "run", "jump", "fall", "land", "dodge", "slide"]:
		weapon = "cuchillo"
		clip = "blanca_" + clip
	elif actor.hybrid.mode == 2 and clip in ["walk", "run", "jump", "fall", "land", "dodge", "slide"]:
		clip = "corta_porte_" + clip
	elif not ((actor.hybrid.mode == 1 and clip.begins_with("r_")) or (actor.hybrid.mode == 2 and clip.begins_with("p_"))):
		_restore()
		return
	var approved_weapon := weapon
	if approved_weapon == "cuchillo":
		weapon = actor.hybrid.blade
	if approved_weapon == "rifle_dorado" or approved_weapon == "pistola":
		weapon = actor.hybrid.spec(actor.hybrid.mode).get("art", weapon)
	if not approved.get("%s/%s/%s" % [fighter_name, approved_weapon, clip], false):
		_restore()
		return
	var heading: Vector2 = actor.shot_direction
	var airborne_shot := source_clip == "r_air_shoot"
	var aimed_long_gun := airborne_shot or (source_clip == "r_shoot" and not is_zero_approx(heading.y))
	var seq: Dictionary = art.catalog.get("characters", {}).get(fighter_name, {}).get("clips", {}).get(clip, {})
	if not aimed_long_gun and seq.get("frames", []).size() != sprite.sprite_frames.get_frame_count(source_clip):
		_show_composite_or_restore(fighter_name, clip, source_clip, weapon)
		return
	var angle := 0.0
	var frame := sprite.frame
	if source_clip in ["p_shoot", "p_air_rise", "p_air_fall"]:
		if heading.y != 0.0:
			var pose_override: String = AIMED_POSES.get(fighter_name, {}).get(source_clip, "")
			if not pose_override.is_empty() and _uses_authored_aim(pose_override, heading):
				clip = pose_override
				frame = 0
			elif source_clip == "p_shoot":
				clip = "p_idle"
				frame %= 2
			angle = Vector2(absf(heading.x), heading.y).angle()
	var facing_left := sprite.flip_h
	if aimed_long_gun:
		if not is_zero_approx(heading.x):
			facing_left = heading.x < 0.0
		angle = Vector2(absf(heading.x), heading.y).angle()
	var pose := [fighter_name, clip, frame, weapon, facing_left, angle]
	var ready := pose == _last_pose
	if not ready:
		if aimed_long_gun:
			ready = art.show_long_gun_shot(fighter_name, frame, weapon, facing_left, angle, airborne_shot)
		else:
			ready = art.show_candidate(fighter_name, clip, frame, weapon, facing_left, angle)
	if not ready:
		# El atlas compuesto R7 lleva el rifle. Para otra arma conserva su silueta
		# en la postura de porte cuando falta una celda modular compatible.
		if _show_composite(fighter_name, clip, source_clip, weapon):
			return
		if weapon == approved_weapon or not _show_supported_idle(fighter_name, weapon):
			_restore()
			return
	# El hijo hereda la escala del sprite R6/R7, no su flip_h ni self_modulate.
	_composite.hide()
	sprite.scale = _base_scale
	sprite.offset = _base_offset
	art.position = sprite.offset + (R7_FOOT if sprite.centered else Vector2(128, 224))
	if not _was_active:
		_previous_alpha = sprite.self_modulate.a
		_was_active = true
	sprite.self_modulate.a = 0.0
	art.self_modulate = Color(sprite.self_modulate.r, sprite.self_modulate.g, sprite.self_modulate.b)
	_last_pose = pose
	art.show()

func using_modular_pose() -> bool:
	return is_instance_valid(art) and art.visible

func using_composite_pose() -> bool:
	return is_instance_valid(_composite) and _composite.visible

func _show_composite_or_restore(fighter: String, clip: String, source_clip: String, weapon: String) -> void:
	if not _show_composite(fighter, clip, source_clip, weapon):
		_restore()

func _show_composite(fighter: String, clip: String, source_clip: String, weapon: String) -> bool:
	# Los cuadros con disparo incluyen destello. El comportamiento del disparo
	# actual se conserva si la dirección no es la que dibuja el respaldo.
	if clip.ends_with("shoot") and not is_zero_approx(actor.shot_direction.y):
		return false
	var fallback := _cierre.resolve_equipped(fighter, clip, weapon)
	if fallback.is_empty():
		return false
	var frame_count := sprite.sprite_frames.get_frame_count(source_clip)
	if frame_count == 0:
		return false
	var progress := (sprite.frame + sprite.frame_progress) / float(frame_count)
	var texture := _cierre.sample(fallback, progress)
	if not texture:
		return false
	_restore()
	_composite.texture = texture
	_composite.centered = sprite.centered
	_composite.offset = sprite.offset
	_composite.flip_h = sprite.flip_h
	_composite.self_modulate = sprite.self_modulate
	_previous_alpha = sprite.self_modulate.a
	_was_active = true
	sprite.self_modulate.a = 0.0
	_composite.show()
	return true

func _show_supported_idle(fighter: String, weapon: String) -> bool:
	var idle := "r_idle" if actor.hybrid.mode == 1 else "p_idle"
	var sequence: Dictionary = art.catalog.get("characters", {}).get(fighter, {}).get("clips", {}).get(idle, {})
	for frame in sequence.get("frames", []).size():
		if art.show_candidate(fighter, idle, frame, weapon, sprite.flip_h):
			return true
	return false

func _uses_authored_aim(clip: String, heading: Vector2) -> bool:
	match clip:
		"corta_apunta_arriba": return heading.is_equal_approx(Vector2.UP)
		"corta_apunta_abajo": return heading.is_equal_approx(Vector2.DOWN)
		"corta_apunta_diagonal_baja": return heading.y > 0.0 and not is_zero_approx(heading.x)
		"corta_apunta_diagonal_suelo", "corta_apunta_diagonal_ascenso":
			return heading.y < 0.0 and not is_zero_approx(heading.x)
	return false
