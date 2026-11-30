extends Node
## Adaptador opt-in para R7. Nunca habilita un arma nueva por sí solo.
## Colocar como hijo de Player y llamar configure() después de inicializar R7.
const Renderer := preload("res://scripts/R8ModularArt.gd")
const NAMES := {0: "abelardo", 1: "petro", 2: "uribe", 4: "duque", 5: "cepeda"}
var actor: Node
var sprite: AnimatedSprite2D
var art
var approved: Dictionary = {} # claves: personaje/arma/clip -> true, tras revisión real
var _was_active := false
var _previous_alpha := 1.0
var _last_pose: Array = []

func configure(member: Node, approved_clips: Dictionary) -> void:
	if is_instance_valid(art):
		return
	actor = member
	sprite = member.sprite
	approved = approved_clips.duplicate()
	art = Renderer.new()
	sprite.add_child(art)
	art.z_index = 1
	art.hide()

func _restore() -> void:
	_last_pose.clear()
	if is_instance_valid(art):
		art.hide()
	if _was_active and is_instance_valid(sprite):
		sprite.self_modulate.a = _previous_alpha
	_was_active = false

func _exit_tree() -> void:
	_restore()
	if is_instance_valid(art) and not art.is_queued_for_deletion():
		art.queue_free()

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
	if clip == "knife_air" and actor.hybrid.mode != 0:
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
	if approved_weapon == "rifle_dorado" or approved_weapon == "pistola":
		weapon = actor.hybrid.spec(actor.hybrid.mode).get("art", weapon)
	if not approved.get("%s/%s/%s" % [fighter_name, approved_weapon, clip], false):
		_restore()
		return
	var seq: Dictionary = art.catalog.get("characters", {}).get(fighter_name, {}).get("clips", {}).get(clip, {})
	if seq.get("frames", []).size() != sprite.sprite_frames.get_frame_count(source_clip):
		_restore()
		return
	var angle := 0.0
	var frame := sprite.frame
	if source_clip in ["p_shoot", "p_air_rise", "p_air_fall"]:
		var heading: Vector2 = actor.shot_direction
		if heading.y != 0.0:
			if fighter_name == "duque" and source_clip == "p_air_rise" and heading.is_equal_approx(Vector2.UP):
				# Ascenso original con el brazo por encima de la cabeza.
				clip = "corta_apunta_arriba"
				frame = 0
			elif source_clip == "p_shoot":
				clip = "p_idle"
				frame %= 2
			angle = Vector2(absf(heading.x), heading.y).angle()
	var pose := [fighter_name, clip, frame, weapon, sprite.flip_h, angle]
	if pose != _last_pose and not art.show_candidate(fighter_name, clip, frame, weapon, sprite.flip_h, angle):
		# El atlas compuesto R7 lleva el rifle. Para otra arma conserva su silueta
		# en la postura de porte cuando falta una celda modular compatible.
		if weapon == approved_weapon or not art.show_candidate(fighter_name, "r_idle" if actor.hybrid.mode == 1 else "p_idle", 0, weapon, sprite.flip_h):
			_restore()
			return
	# El hijo hereda la escala del sprite R6/R7, no su flip_h ni self_modulate.
	art.position = sprite.offset + (Vector2(0, 96) if sprite.centered else Vector2(128, 224))
	if not _was_active:
		_previous_alpha = sprite.self_modulate.a
		_was_active = true
	sprite.self_modulate.a = 0.0
	art.self_modulate = Color(sprite.self_modulate.r, sprite.self_modulate.g, sprite.self_modulate.b)
	_last_pose = pose
	art.show()
