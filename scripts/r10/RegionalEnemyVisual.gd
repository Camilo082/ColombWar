extends Sprite2D

const ART_ROOT := "res://assets/enemy/r10/regionales/"
const ATTACK_SECONDS := 0.16
const RECOIL_SECONDS := 0.22
const HURT_SECONDS := 0.18
const ENEMIES := {
	"Enemy.tscn": "guardia-colonial",
	"SlowEnemy.tscn": "guardia-nocturno",
	"FlyingEnemy.tscn": "dron-radicador",
	"CongressShield.tscn": "escudo-republicano",
	"FastEnemy.tscn": "soldado-rapido",
	"ArmoredEnemy.tscn": "blindado-ferroviario",
	"TacticalEnemy.tscn": "tactico-urbano",
	"NightGuard.tscn": "guardia-nocturno",
	"ShooterEnemy.tscn": "tirador-caribe",
	"CongressGuard.tscn": "guardia-colonial",
	"BogothamConductor.tscn": "conductor-bogotham",
	"BogothamAutomata.tscn": "automata-bogotham",
	"CaribeArtillero.tscn": "artillero-caribe",
	"AutómataCafe.tscn": "automata-cafe",
	"ArtilleroCafe.tscn": "artillero-cafe",
	"DronLlano.tscn": "dron-llano",
	"CortadoraLlano.tscn": "cortadora-llano",
	"ValvulaLlano.tscn": "valvula-llano",
}

var actor: Node2D
var legacy: AnimatedSprite2D
var frames: SpriteFrames
var active_clip: StringName = &"idle"
var clip_time := 0.0
var attack_left := 0.0
var recoil_left := 0.0
var hurt_left := 0.0
var previous_attack := 0.0
var previous_health: int
var previous_position: Vector2
var defeat_started := false
var current_frame := 0


static func resource_path_for(scene_path: String) -> String:
	var slug: String = ENEMIES.get(scene_path.get_file(), "")
	return ART_ROOT + slug + "/EnemyFrames.tres" if not slug.is_empty() else ""


func install(target: Node2D, art: SpriteFrames) -> void:
	actor = target
	frames = art
	texture = frames.get_frame_texture(&"idle", 0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	name = &"RegionalEnemyVisual"
	z_index = target.sprite.z_index
	flip_h = target.sprite.flip_h
	var ink := texture.get_image().get_used_rect()
	var bottom := float(ink.end.y) - texture.get_height() * 0.5
	var anchor: float = target._foot_offset()
	if "clock" in target and "firing_direction" in target:
		anchor = target.sprite.position.y + ink.size.y * 0.5
	position.y = anchor - bottom
	previous_position = target.global_position
	previous_health = target.hit_points
	target.sprite.hide()
	legacy = target.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if legacy != null:
		legacy.hide()
	target.add_child(self)


func _process(delta: float) -> void:
	if actor.hit_points <= 0:
		play_defeat()
		return
	var moved := actor.global_position.distance_to(previous_position)
	previous_position = actor.global_position
	var health: int = actor.hit_points
	if health < previous_health:
		hurt_left = HURT_SECONDS
	previous_health = health
	var attack_timer: float = actor.visual_attack_time
	if attack_timer > previous_attack + 0.002:
		attack_left = ATTACK_SECONDS
		recoil_left = ATTACK_SECONDS + RECOIL_SECONDS
	previous_attack = attack_timer
	var elapsed_attack := ATTACK_SECONDS - attack_left
	var next := _clip_for_state(moved)
	attack_left = maxf(0.0, attack_left - delta)
	recoil_left = maxf(0.0, recoil_left - delta)
	hurt_left = maxf(0.0, hurt_left - delta)

	if active_clip == next:
		clip_time += delta
	else:
		active_clip = next
		clip_time = 0.0
	var count := frames.get_frame_count(active_clip)
	var index := floori(clip_time * frames.get_animation_speed(active_clip))
	if active_clip == &"attack" and elapsed_attack < ATTACK_SECONDS:
		index = floori(elapsed_attack / ATTACK_SECONDS * count)
	elif frames.get_animation_loop(active_clip):
		index %= count
	current_frame = clampi(index, 0, count - 1)
	var pose := frames.get_frame_texture(active_clip, current_frame)
	if texture != pose:
		texture = pose
	flip_h = legacy.flip_h if legacy != null else actor.sprite.flip_h


func network_visual() -> Array:
	return [active_clip, current_frame, flip_h]


func apply_network_visual(state: Array) -> void:
	if state.size() != 3 or not frames.has_animation(state[0]):
		return
	active_clip = state[0]
	current_frame = clampi(int(state[1]), 0, frames.get_frame_count(active_clip) - 1)
	texture = frames.get_frame_texture(active_clip, current_frame)
	flip_h = bool(state[2])


func _clip_for_state(moved: float) -> StringName:
	if actor.stagger_left > 0.0 or hurt_left > 0.0:
		return &"hurt"
	if actor.charge_state == actor.Charge.RUSH or attack_left > 0.0:
		return &"attack"
	if _is_preparing():
		return &"windup"
	if (actor.melee_state == actor.Melee.RECOVER or actor.charge_state == actor.Charge.RECOVER
			or recoil_left > 0.0 or ("exposed_left" in actor and actor.exposed_left > 0.0)):
		return &"recover"
	if moved > 0.03:
		if frames.has_animation(&"chase") and (actor.brain == actor.Brain.CHASE or actor.visual_state == actor.Visual.CHASE):
			return &"chase"
		return &"move"
	return &"idle"


func _is_preparing() -> bool:
	return (actor.melee_state == actor.Melee.WINDUP or actor.charge_state == actor.Charge.WINDUP
		or ("windup_left" in actor and actor.windup_left > 0.0)
		or ("throw_warning" in actor and actor.throw_warning > 0.0)
		or ("locked_shot" in actor and actor.locked_shot != Vector2.ZERO))


func play_defeat() -> void:
	if defeat_started:
		return
	defeat_started = true
	hide()
	var remains := AnimatedSprite2D.new()
	remains.name = &"RegionalEnemyDefeat"
	remains.sprite_frames = frames
	remains.flip_h = flip_h
	remains.texture_filter = texture_filter
	remains.z_index = z_index
	actor.get_parent().add_child(remains)
	remains.global_position = global_position
	remains.animation_finished.connect(func():
		var fade := remains.create_tween()
		fade.tween_property(remains, "modulate:a", 0.0, 0.20).set_delay(0.12)
		fade.tween_callback(remains.queue_free))
	remains.play(&"defeat")
