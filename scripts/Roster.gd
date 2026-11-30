extends RefCounted

# Los IDs se guardan en partidas y se transmiten por LAN. El 3 queda reservado.
const PROFILES := {
	0: preload("res://assets/player/Centinela.tres"),
	1: preload("res://assets/player/Baluarte.tres"),
	2: preload("res://assets/player/Cometa.tres"),
	4: preload("res://assets/player/Duque.tres"),
	5: preload("res://assets/player/Cepeda.tres"),
}
const PREMIUM_FRAMES := [
	preload("res://assets/characters/abelardo/PremiumFrames.tres"),
	preload("res://assets/characters/petro/PremiumFrames.tres"),
	preload("res://assets/characters/uribe/PremiumFrames.tres"),
]
const MASTER_PORTRAITS := {
	0: preload("res://assets/ui/maestros/Abelardo.png"),
	1: preload("res://assets/ui/maestros/Petro.png"),
	2: preload("res://assets/ui/maestros/Uribe.png"),
	4: preload("res://assets/ui/maestros/Duque.png"),
	5: preload("res://assets/ui/maestros/Cepeda.png"),
}
const MASTER_ART := {
	0: preload("res://REFERENCIAS_MAESTRAS/Abelardo.png"),
	1: preload("res://REFERENCIAS_MAESTRAS/Petro.png"),
	2: preload("res://REFERENCIAS_MAESTRAS/Uribe.png"),
	4: preload("res://REFERENCIAS_MAESTRAS/Duque.png"),
	5: preload("res://REFERENCIAS_MAESTRAS/Cepeda.png"),
}
const PREMIUM_CELL := Vector2(80, 80)
const REQUIRED := {&"idle": 6, &"run": 8, &"jump": 4, &"fall": 3, &"land": 4,
	&"shoot": 5, &"run_shoot": 8, &"hurt": 4, &"death": 8, &"melee": 6, &"special": 10}
static var resolved: Dictionary = {}


static func playable_id(id: int) -> int:
	return id if PROFILES.has(id) else 0


static func profile(index: int) -> Resource:
	var slot := playable_id(index)
	if not resolved.has(slot):
		resolved[slot] = _resolve(slot)
	return resolved[slot]


static func _resolve(slot: int) -> Resource:
	var fallback = PROFILES[slot]
	if slot >= 4:
		return fallback
	if slot in [1, 2]:
		var character = fallback.duplicate()
		character.frames = PREMIUM_FRAMES[slot]
		character.title = "Petro" if slot == 1 else "Uribe"
		character.ability_name = "¡El último romántico!" if slot == 1 else "¡A Colombia la está matando la pereza!"
		character.ability = 4
		character.cooldown = 12.0 if slot == 1 else 15.0
		character.visual_theme = &"petro" if slot == 1 else &"uribe"
		return character
	var character = fallback.duplicate()
	character.frames = PREMIUM_FRAMES[0]
	character.title = "Abelardo"
	character.ability_name = "¡FIRMES POR LA PATRIA!"
	character.visual_theme = &"oil"
	return character


# El arte maestro es una ilustración de interfaz, nunca un SpriteFrames jugable.
static func master_art(slot: int) -> Texture2D:
	return MASTER_ART[playable_id(slot)]


static func portrait(slot: int) -> Texture2D:
	return MASTER_PORTRAITS[playable_id(slot)]


static func portrait_view(slot: int, extent: float) -> TextureRect:
	var view := TextureRect.new()
	view.texture = portrait(slot)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size = Vector2.ONE * extent
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


static func valid_frames(frames: SpriteFrames) -> bool:
	if frames == null:
		return false
	for animation in REQUIRED:
		if not frames.has_animation(animation) or frames.get_frame_count(animation) != REQUIRED[animation]:
			return false
	for animation in [&"throw", &"respawn", &"victory"]:
		if not frames.has_animation(animation) or frames.get_frame_count(animation) == 0:
			return false
	for animation in frames.get_animation_names():
		if animation in [&"death", &"hurt", &"special", &"melee", &"throw", &"respawn", &"victory"] and frames.get_animation_loop(animation):
			return false
		for frame in range(frames.get_frame_count(animation)):
			var texture := frames.get_frame_texture(animation, frame)
			if texture == null or texture.get_size() != Vector2(40, 40):
				return false
	return true

