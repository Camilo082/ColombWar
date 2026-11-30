extends "res://scripts/Boss.gd"

enum Character { PROMESAS, CONTRATO, SENADOR, MANIPULADOR }
enum Move { RAIN, CASE, SPEECH, HAMMER, DRONES, CASH, DECREE, PAPER, COUNTER, SIGNAL, CLONES, DATA }

const ATTACK_NAMES := [
	"Lluvia de promesas", "Maletín sorpresa", "Discurso interminable",
	"Martillo contractual", "Drones de vigilancia", "Escudo de billetes",
	"Decreto relámpago", "Escolta de papel", "Contraataque parlamentario",
	"Interferencia digital", "Clones holográficos", "Tormenta de datos",
]
const COLORS := [Color("#ff7669"), Color("#ffc269"), Color("#d8a4ff"), Color("#61f3e5")]
const WARNING_TIMES := [0.85, 0.70, 1.05, 0.80, 0.75, 0.92, 0.60, 0.75, 0.88, 0.78, 1.00, 0.92]

@export var character: Character
@export var display_name := ""
@export var encounter_title := ""
@export var party_health_bonus := 0

var danger_columns := PackedFloat32Array()
var marker_radius := 0.0
var warning_move := -1
var counter_armed := false

@onready var art: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	super()
	sprite.hide()
	art.play(&"idle")
	boss_label.tooltip_text = encounter_title


func _boss_name() -> String:
	return display_name


func balance_for_party(size: int) -> void:
	max_health += party_health_bonus * maxi(0, size - 1)
	restore_health(max_health)


func _pattern() -> Array[int]:
	var basic := int(character) * 3
	var second := basic + 1
	var special := basic + 2
	var close := _target_distance() < preferred_distance
	match phase:
		1: return [basic] if use_burst else [second]
		2: return [second, special] if close else [basic, second]
		_: return [special, basic, second] if use_burst == close else [second, basic, special]


func _follow_up_options() -> Array[int]:
	var first := int(character) * 3
	return [first + 1, first]


func _physics_process(delta: float) -> void:
	var before := position
	var previous := attack
	super(delta)
	if dying:
		return
	art.flip_h = sprite.flip_h
	if attack == Attack.INTRO:
		boss_label.text = "%s · %s" % [display_name, encounter_title]
		_play_pose(&"intro")
	elif attack == Attack.TRANSITION:
		_play_pose(&"phase")
	elif visual_hit_time > 0.0 and attack != Attack.WARNING:
		_play_pose(&"hurt")
	elif attack == Attack.REST:
		_play_pose(&"walk" if absf(position.x - before.x) > 0.1 else &"idle")
	elif attack == Attack.RECOVERY and previous == Attack.RECOVERY and not art.is_playing():
		_play_pose(&"idle")


func _play_pose(clip: StringName) -> void:
	if art.animation != clip:
		art.play(clip)


func _warn_next_strike() -> void:
	if strikes.is_empty():
		super()
		return
	warning_move = strikes[0]
	counter_armed = false
	aim = -1.0 if player.global_position.x < global_position.x else 1.0
	target_x = player.global_position.x
	sprite.flip_h = aim < 0.0
	warning.color = COLORS[character]
	warning.position = Vector2(52 * aim, -22)
	warning.show()
	shot_guide.hide()
	attack = Attack.WARNING
	attack_timer = _boss_warning_duration(WARNING_TIMES[warning_move])
	boss_label.text = ATTACK_NAMES[warning_move] + " · F%d" % phase
	var x := global_position.x
	match warning_move:
		Move.RAIN, Move.DATA:
			danger_columns = PackedFloat32Array([target_x - 66, target_x, target_x + 66])
			marker_radius = 13.0
		Move.SPEECH:
			danger_columns = PackedFloat32Array([target_x])
			marker_radius = 63.0
		Move.HAMMER:
			danger_columns = PackedFloat32Array([x + 100 * aim])
			marker_radius = 55.0
		Move.SIGNAL:
			danger_columns = PackedFloat32Array([target_x])
			marker_radius = 43.0
		Move.CLONES:
			danger_columns = PackedFloat32Array([target_x - 70, target_x + 70])
			marker_radius = 29.0
		Move.DECREE, Move.CASH, Move.COUNTER, Move.DRONES, Move.PAPER:
			shot_guide.show()
			shot_guide.points = PackedVector2Array([Vector2.ZERO, Vector2(190 * aim, 0)])
			shot_guide.default_color = Color(warning.color, 0.65)
	var clip: StringName = [&"attack_1", &"attack_2", &"special"][warning_move % 3]
	art.stop()
	art.play(clip)
	art.speed_scale = float(art.sprite_frames.get_frame_count(clip)) / (art.sprite_frames.get_animation_speed(clip) * attack_timer)
	Sound.play(&"guard")
	queue_redraw()


func _clear_warning() -> void:
	super()
	warning_move = -1
	danger_columns.clear()
	art.speed_scale = 1.0
	queue_redraw()


func _execute_strike() -> void:
	var columns := danger_columns.duplicate()
	var radius := marker_radius
	var move := warning_move
	super()
	if move >= 0:
		match move:
			Move.RAIN, Move.DATA:
				for x in columns:
					_bolt(Vector2(x, global_position.y - 146), Vector2.DOWN)
			Move.SPEECH, Move.HAMMER, Move.SIGNAL, Move.CLONES:
				_impact_columns(columns, radius)
		boss_label.text = "%s · %d/%d · F%d" % [display_name, hit_points, max_health, phase]


func _perform_strike(strike: int) -> void:
	show_attack()
	match strike:
		Move.CASE:
			super(Strike.LOB)
		Move.DRONES:
			_bolt(global_position + Vector2(55 * aim, -42), Vector2(aim, 0.23))
			_bolt(global_position + Vector2(76 * aim, -66), Vector2(aim, 0.15))
		Move.PAPER:
			_bolt(global_position + Vector2(52 * aim, -22), Vector2(aim, 0))
			_bolt(global_position + Vector2(60 * aim, -49), Vector2(aim, 0))
		Move.DECREE:
			_bolt(global_position + Vector2(52 * aim, -22), Vector2(aim, 0))
		Move.CASH:
			_bolt(global_position + Vector2(52 * aim, -22), Vector2(aim, 0))
			_bolt(global_position + Vector2(52 * aim, -37), Vector2(aim, -0.12))
			CombatEffect.burst(get_parent(), global_position, COLORS[character], 8, 36.0)
		Move.COUNTER:
			if counter_armed:
				_bolt(global_position + Vector2(52 * aim, -22), Vector2(aim, 0))
			CombatEffect.burst(get_parent(), global_position, COLORS[character], 8, 36.0)
	Sound.play(&"launcher")


func _bolt(at: Vector2, heading: Vector2) -> void:
	if heading.x != 0.0:
		var check := PhysicsRayQueryParameters2D.create(global_position, at, WORLD_MASK, [get_rid()])
		var hit := get_world_2d().direct_space_state.intersect_ray(check)
		if not hit.is_empty():
			return
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.direction = heading.x
	projectile.slope = heading.y
	projectile.shooter_rid = get_rid()
	projectile.rotation = heading.angle()
	projectile.modulate = COLORS[character].lightened(0.5)
	get_parent().add_child(projectile)
	projectile.global_position = at


func _impact_columns(columns: PackedFloat32Array, radius: float) -> void:
	for x in columns:
		CombatEffect.burst(get_parent(), Vector2(x, global_position.y + 42), COLORS[character], 12, radius)
	for member in get_tree().get_nodes_in_group(&"crew"):
		if member.global_position.y < global_position.y - 22:
			continue
		for x in columns:
			if absf(member.global_position.x - x) < radius:
				member.take_contact_damage(self)
				break


func blocks_projectile(from: Vector2) -> bool:
	var blocked := warning_move in [Move.CASH, Move.COUNTER] and (from.x - global_position.x) * aim > 0.0
	if blocked and warning_move == Move.COUNTER:
		counter_armed = true
	return blocked


func _draw() -> void:
	var tint: Color = COLORS[character]
	for x in danger_columns:
		var box := Rect2(x - global_position.x - marker_radius, 31, marker_radius * 2.0, 13)
		draw_rect(box, Color(tint, 0.30))
		draw_rect(box, tint, false, 2.0)
		if warning_move == Move.CLONES:
			draw_set_transform(Vector2(x - global_position.x, -9.0), 0.0, Vector2(1.5, 1.5))
			draw_texture(art.sprite_frames.get_frame_texture(&"idle", 0), Vector2(-24, -24), Color(tint, 0.44))
			draw_set_transform(Vector2.ZERO)
	if warning_move in [Move.CASH, Move.COUNTER]:
		draw_rect(Rect2(Vector2(42.0 * aim - 5.0, -39), Vector2(10, 79)), Color(tint, 0.55))


func warning_snapshot() -> Array:
	return [danger_columns, marker_radius, warning_move]


func apply_warning_snapshot(state: Array) -> void:
	danger_columns = state[0]
	marker_radius = state[1]
	warning_move = state[2]
	aim = -1.0 if art.flip_h else 1.0
	queue_redraw()


func _play_defeat() -> void:
	dying = true
	strikes.clear()
	set_deferred("collision_layer", 0)
	$CollisionShape2D.set_deferred("disabled", true)
	$HealthBar.hide()
	_clear_warning()
	art.play(&"death")
	_defeat_blast(Vector2.ZERO, 45.0)
	art.animation_finished.connect(_finish_defeat, CONNECT_ONE_SHOT)
