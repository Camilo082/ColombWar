extends RefCounted
# R6 — recursos exclusivos de versus. No altera perfiles históricos de campaña.
const CELL := Vector2(256, 256)
const FLOOR_PIXEL := 224.0
const CLIPS := {
	0: preload("res://assets/characters/abelardo/versus_maestro/VersusFrames.tres"),
	1: preload("res://assets/characters/petro/versus_maestro/VersusFrames.tres"),
	2: preload("res://assets/characters/uribe/versus_maestro/VersusFrames.tres"),
	4: preload("res://assets/characters/duque/versus_maestro/VersusFrames.tres"),
	5: preload("res://assets/characters/cepeda/versus_maestro/VersusFrames.tres"),
}
const ARMED := {
	0: preload("res://assets/characters/abelardo/hibrido_r7/ArmedFrames.tres"),
	1: preload("res://assets/characters/petro/hibrido_r7/ArmedFrames.tres"),
	2: preload("res://assets/characters/uribe/hibrido_r7/ArmedFrames.tres"),
	4: preload("res://assets/characters/duque/hibrido_r7/ArmedFrames.tres"),
	5: preload("res://assets/characters/cepeda/hibrido_r7/ArmedFrames.tres"),
}
static var merged: Dictionary = {}
const URIBE_CLEAN := "res://assets/r8_modular/characters/uribe/r7_sin_trama.png"
const ATTACKS := [&"light_1", &"light_2", &"light_3", &"heavy", &"air_attack", &"launcher"]

static func frames_for(id: int) -> SpriteFrames:
	var slot := id if CLIPS.has(id) else 0
	if not merged.has(slot):
		var result := (CLIPS[slot] as SpriteFrames).duplicate() as SpriteFrames
		var arms := ARMED[slot] as SpriteFrames
		for clip in arms.get_animation_names():
			result.add_animation(clip)
			result.set_animation_speed(clip, arms.get_animation_speed(clip))
			result.set_animation_loop(clip, arms.get_animation_loop(clip))
			for frame in range(arms.get_frame_count(clip)):
				var texture: Texture2D = arms.get_frame_texture(clip, frame)
				if slot == 2 and texture is AtlasTexture:
					texture = texture.duplicate() as AtlasTexture
					texture.atlas = load(URIBE_CLEAN)
				result.add_frame(clip, texture, arms.get_frame_duration(clip, frame))
		for pair: Array in [[&"p_air_rise", &"jump"], [&"p_air_fall", &"fall"], [&"knife_air", &"air_attack"]]:
			var source: StringName = pair[1]
			if not result.has_animation(source):
				continue
			result.add_animation(pair[0])
			result.set_animation_speed(pair[0], result.get_animation_speed(source))
			for index in result.get_frame_count(source):
				result.add_frame(pair[0], result.get_frame_texture(source, index), result.get_frame_duration(source, index))
		merged[slot] = result
	return merged[slot] as SpriteFrames

static func enable(member: Node, texture_cache: Dictionary = {}) -> void:
	var actor_sprite: AnimatedSprite2D = member.sprite
	actor_sprite.stop()
	actor_sprite.material = null
	actor_sprite.sprite_frames = frames_for(member.profile_index)
	# 0.34 unidades de mundo por pixel de arte: ~62 px de altura visible.
	# Mantener las colisiones y la planta de los pies en y=24 del CharacterBody2D.
	actor_sprite.scale = member.sprite_authored_scale * 0.17
	actor_sprite.offset = Vector2(0.0, (24.0 - actor_sprite.position.y) / actor_sprite.scale.y - (FLOOR_PIXEL - CELL.y * 0.5))
	actor_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor_sprite.speed_scale = 1.0
	actor_sprite.play(&"idle")
	var bridge = member.get_node_or_null("R8VisualBridge")
	if bridge == null:
		bridge = preload("res://scripts/R8VisualBridge.gd").new()
		bridge.name = "R8VisualBridge"
		member.add_child(bridge)
		var fighter_name: String = bridge.NAMES[member.profile_index]
		var clips := {}
		for clip: String in ["r_idle", "r_walk", "r_run", "r_jump", "r_fall", "r_land", "r_dodge", "r_slide", "r_shoot", "r_air_shoot", "r_reload"]:
			clips["%s/rifle_dorado/%s" % [fighter_name, clip]] = true
		for clip: String in ["p_idle", "p_shoot", "p_reload"]:
			clips["%s/pistola/%s" % [fighter_name, clip]] = true
		for motion: String in ["idle", "walk", "run", "jump", "fall", "land", "dodge", "slide", "air_attack", "light_1", "light_2", "light_3", "heavy"]:
			clips["%s/cuchillo/blanca_%s" % [fighter_name, motion]] = true
			if motion != "idle":
				clips["%s/pistola/corta_porte_%s" % [fighter_name, motion]] = true
		bridge.configure(member, clips, texture_cache)
	member.get_node("Shadow").show()
	member.get_node("Muzzle").hide()
	member._sync_weapon(member._weapon_art_index(), Vector2(member.facing, 0))

static func strike_clip(kind: int, step: int) -> StringName:
	match kind:
		1: return &"light_2" if step == 2 else &"light_1"
		2: return &"heavy"
		3: return &"air_attack"
		4: return &"launcher"
		5: return &"light_3"
	return &"light_1"

# Estimaciones por silueta de la boca del arma, revisar a escala de juego.
const MUZZLES := {
	4: {&"r_shoot": Vector2(219, 138), &"r_air_shoot": Vector2(210, 126), &"p_shoot": Vector2(218, 129)},
	5: {&"r_shoot": Vector2(220, 131), &"r_air_shoot": Vector2(208, 150), &"p_shoot": Vector2(215, 115)},
	1: {&"r_shoot": Vector2(215, 137), &"r_air_shoot": Vector2(230, 135), &"p_shoot": Vector2(213, 118)},
	2: {&"r_shoot": Vector2(228, 107), &"r_air_shoot": Vector2(219, 134), &"p_shoot": Vector2(195, 112)},
	0: {&"r_shoot": Vector2(241, 126), &"r_air_shoot": Vector2(241, 136), &"p_shoot": Vector2(197, 114)},
}

static func muzzle_global(member: Node, clip: StringName) -> Vector2:
	var socket: Vector2 = MUZZLES.get(member.profile_index, MUZZLES[0]).get(clip, Vector2(205, 130))
	var point := socket - CELL * 0.5
	if member.sprite.flip_h:
		point.x = -point.x
	return member.sprite.to_global(point + member.sprite.offset)
