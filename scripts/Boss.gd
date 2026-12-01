extends "res://scripts/Enemy.gd"

const EnemyProjectile = preload("res://scripts/EnemyProjectile.gd")
const PROJECTILE_SCENE := preload("res://scenes/EnemyProjectile.tscn")
const GRENADE_SCENE := preload("res://scenes/Grenade.tscn")

enum Attack { REST, WARNING, FIRING, RECOVERY, TRANSITION, INTRO }
enum Strike { BOLT, HIGH, LOB, RUPTURE }

@export var max_health: int = 20
@export var activation_range: float = 460.0
@export var patrol_radius: float = 125.0
@export_range(1, 3) var phase_count: int = 3
@export_range(0.0, 1.0, 0.01) var second_phase_health: float = 0.70
@export_range(0.0, 1.0, 0.01) var final_phase_health: float = 0.35
@export_range(0.1, 3.0, 0.05) var intro_duration: float = 0.85
@export_range(70.0, 420.0, 5.0) var preferred_distance := 185.0
@export_range(0.65, 3.0, 0.05) var recovery_seconds := 1.38
@export_range(0, 3) var recovery_bonus := 1
@export_range(0.25, 1.0, 0.05) var skill_slow_duration_scale := 1.0

var attack: Attack = Attack.REST
var attack_timer: float = 0.8
var aim: float = -1.0
var phase: int = 1
var use_burst := false
var dying := false
var strikes: Array[int] = []
var target_x: float
var player: Player
var entry_shown := false

@onready var origin_x: float = global_position.x
@onready var health_fill: Polygon2D = $HealthBar/Fill
@onready var warning: Polygon2D = $Warning
@onready var armor_core := get_node_or_null("Sprite/Armor/Core") as Polygon2D
var boss_label: Label
var shot_guide: Line2D


func _ready() -> void:
	super()
	boss_label = Label.new()
	boss_label.position = Vector2(-72.0, -24.0)
	boss_label.size.x = 236.0
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_label.add_theme_font_size_override("font_size", 14)
	boss_label.add_theme_constant_override("outline_size", 5)
	boss_label.add_theme_color_override("font_outline_color", Color("#141420"))
	$HealthBar.add_child(boss_label)
	boss_label.hide()
	shot_guide = Line2D.new()
	shot_guide.width = 2.0
	shot_guide.z_index = 1
	warning.add_child(shot_guide)
	restore_health(hit_points)
	$HealthBar.hide()


func _boss_name() -> String:
	return "Guardián de la Estación"


func _process(delta: float) -> void:
	super(delta)
	if warning.visible:
		warning.scale = Vector2.ONE * (0.94 + 0.18 * sin(attack_timer * 20.0))
	if armor_core != null:
		armor_core.color = Color("#fff1a9") if attack == Attack.RECOVERY else Color("#fa9551")


func _physics_process(delta: float) -> void:
	if dying:
		return
	player = Player.closest_to(self) as Player
	if not is_instance_valid(player) or player.health <= 0 or absf(player.global_position.x - global_position.x) > activation_range:
		_reset_encounter()
		return

	$HealthBar.show()
	if not entry_shown:
		entry_shown = true
		attack = Attack.INTRO
		attack_timer = 0.0 if DisplayPreferences.values.skip_cinematics else intro_duration
		boss_label.text = _boss_name() + " · F1" if phase == 1 else _boss_name()
		CombatEffect.burst(get_parent(), global_position + Vector2(0, 38), Color("#d48963"), 9, 27.0)
		Sound.play(&"duel_ready")
	if attack == Attack.INTRO:
		visual_state = Visual.ALERT
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack = Attack.REST
			attack_timer = 0.30
			restore_health(hit_points)
		return
	visual_state = Visual.ALERT if attack in [Attack.WARNING, Attack.TRANSITION] else Visual.PATROL
	if attack == Attack.REST:
		_patrol(delta)
	if attack in [Attack.REST, Attack.FIRING]:
		for body in contact.get_overlapping_bodies():
			if body is Player:
				body.take_contact_damage(self)

	attack_timer -= delta
	if attack_timer > 0.0:
		return
	match attack:
		Attack.REST:
			use_burst = not use_burst
			strikes.assign(_attack_cycle())
			_warn_next_strike()
		Attack.WARNING:
			_execute_strike()
		Attack.FIRING:
			_warn_next_strike()
		Attack.RECOVERY, Attack.TRANSITION:
			attack = Attack.REST
			attack_timer = 0.30


func _reset_encounter() -> void:
	if not $HealthBar.visible:
		return
	$HealthBar.hide()
	if attack == Attack.INTRO:
		entry_shown = false
	_clear_warning()
	strikes.clear()
	attack = Attack.REST
	attack_timer = 0.80


func _patrol(delta: float) -> void:
	var gap := player.global_position.x - global_position.x
	var heading := direction
	if phase > 1:
		var spacing := preferred_distance - (30.0 if phase == 3 else 0.0)
		heading = signf(gap) * signf(absf(gap) - spacing) if absf(absf(gap) - spacing) > 24.0 else 0.0
	var step := Vector2(heading * (54.0 + phase * 9.0) * skill_movement_multiplier() * delta, 0.0)
	if not is_zero_approx(step.x):
		if absf(global_position.x + step.x - origin_x) > patrol_radius or test_move(global_transform, step):
			direction = -signf(step.x)
		elif _has_arena_floor(step):
			global_position += step
		else:
			direction = -signf(step.x)
	sprite.flip_h = gap < 0.0


func _has_arena_floor(step: Vector2) -> bool:
	var body := $CollisionShape2D as CollisionShape2D
	var half_size := (body.shape as RectangleShape2D).size * 0.5
	var probe := body.global_position + step + Vector2(signf(step.x) * half_size.x, half_size.y - 6.0)
	var ray := PhysicsRayQueryParameters2D.create(probe, probe + Vector2.DOWN * 16.0, WORLD_MASK, [get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func apply_skill_slow(seconds: float) -> void:
	super(seconds * skill_slow_duration_scale)


func _pattern() -> Array[int]:
	var near := _target_distance() < preferred_distance
	match phase:
		1: return [Strike.BOLT]
		2: return [Strike.HIGH, Strike.BOLT] if near or use_burst else [Strike.BOLT, Strike.BOLT]
		_: return [Strike.BOLT, Strike.HIGH, Strike.BOLT] if near == use_burst else [Strike.HIGH, Strike.BOLT, Strike.HIGH]


func _target_distance() -> float:
	return absf(player.global_position.x - global_position.x) if is_instance_valid(player) else preferred_distance


func _attack_cycle() -> Array[int]:
	var pattern: Array[int] = []
	pattern.assign(_pattern())
	if pattern.is_empty() or phase < 2 or difficulty_tier == 0:
		return pattern
	if difficulty_tier == 1 and phase < phase_count:
		return pattern
	for follow_up in _follow_up_options():
		if follow_up != pattern.back():
			pattern.append(follow_up)
			break
	return pattern


func _follow_up_options() -> Array[int]:
	return [Strike.HIGH, Strike.BOLT]


func _boss_warning_duration(seconds: float) -> float:
	return _warning_duration(seconds, 0.45)


func _warn_next_strike() -> void:
	if strikes.is_empty():
		attack = Attack.RECOVERY
		attack_timer = 1.10
		return
	var gap := player.global_position.x - global_position.x
	aim = -1.0 if gap < 0.0 else 1.0
	target_x = player.global_position.x
	sprite.flip_h = aim < 0.0
	var strike: int = strikes[0]
	warning.position = Vector2(51.0 * aim, _barrel_height(strike))
	warning.color = [Color("#ffdf81"), Color("#8ee6ff"), Color("#ff9a58"), Color("#ff6868")][strike]
	warning.show()
	shot_guide.visible = strike in [Strike.BOLT, Strike.HIGH]
	shot_guide.points = PackedVector2Array([Vector2(12.0 * aim, 0), Vector2(165.0 * aim, 0)])
	shot_guide.default_color = Color(warning.color, 0.34)
	_on_warning(strike)
	attack = Attack.WARNING
	var preparation := 0.80 if strike == Strike.RUPTURE else 0.68 if strike == Strike.LOB else 0.61 if phase == 1 else 0.48
	attack_timer = _boss_warning_duration(preparation)
	if strike in [Strike.RUPTURE, Strike.LOB]:
		Sound.play(&"guard")


func _barrel_height(strike: int) -> float:
	match strike:
		Strike.HIGH: return -25.0
		Strike.LOB: return -32.0
		_: return 12.0


func _on_warning(_strike: int) -> void:
	pass


func _clear_warning() -> void:
	warning.hide()


func _execute_strike() -> void:
	_clear_warning()
	if strikes.is_empty():
		attack = Attack.RECOVERY
		attack_timer = 1.10
		return
	var strike: int = strikes.pop_front()
	_perform_strike(strike)
	attack = Attack.RECOVERY if strikes.is_empty() else Attack.FIRING
	attack_timer = _attack_recovery(_recovery_duration(strike), 0.65) if strikes.is_empty() else 0.19


func _recovery_duration(_strike: int) -> float:
	return maxf(0.65, recovery_seconds - (phase - 1) * 0.10)


func _perform_strike(strike: int) -> void:
	var at := global_position + Vector2(51.0 * aim, _barrel_height(strike))
	var ray := PhysicsRayQueryParameters2D.create(global_position,
		at + Vector2(24.0 * aim, 0), WORLD_MASK, [get_rid()])
	ray.hit_from_inside = true
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return
	show_attack()
	if strike == Strike.LOB:
		var grenade = GRENADE_SCENE.instantiate()
		get_parent().add_child(grenade)
		grenade.fuse = 1.28
		grenade.blast_radius = 66.0
		grenade.launch(at, Vector2(clampf((target_x - at.x) * 1.05, -340.0, 340.0), -325.0), get_rid(), true)
	else:
		Sound.play(&"launcher")
		var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
		projectile.direction = aim
		projectile.shooter_rid = get_rid()
		projectile.launch_clearance = global_position
		get_parent().add_child(projectile)
		projectile.global_position = at


func takes_campaign_round_bonus() -> bool:
	return false


func take_projectile_hit(damage: int) -> void:
	if damage <= 0 or dying or attack == Attack.INTRO or not $HealthBar.visible:
		return
	var previous := phase
	var bonus := recovery_bonus if attack == Attack.RECOVERY and damage >= 2 else 0
	restore_health(hit_points - damage - bonus)
	visual_hit_time = 0.16
	CombatEffect.burst(get_parent(), global_position + Vector2(0, -5), Color("#ffe9a9"), 4, 17.0)
	if hit_points == 0:
		_play_defeat()
	elif previous != phase:
		_clear_warning()
		strikes.clear()
		attack = Attack.TRANSITION
		attack_timer = 0.86
		visual_hit_time = 0.33
		CombatEffect.burst(get_parent(), global_position, health_fill.color, 10, 32.0)


func restore_health(points: int) -> void:
	hit_points = clampi(points, 0, max_health)
	phase = _phase_index(hit_points)
	health_fill.scale.x = float(hit_points) / max_health
	health_fill.color = [Color("#68d4dd"), Color("#ffb85a"), Color("#ff657d")][phase - 1]
	boss_label.text = "%s · %d/%d · F%d" % [_boss_name(), hit_points, max_health, phase]


func _phase_index(points: int) -> int:
	if phase_count >= 3 and points <= floori(max_health * minf(final_phase_health, second_phase_health)):
		return 3
	if phase_count >= 2 and points <= floori(max_health * second_phase_health):
		return 2
	return 1


func _play_defeat() -> void:
	dying = true
	set_deferred("collision_layer", 0)
	$CollisionShape2D.set_deferred("disabled", true)
	$HealthBar.hide()
	_clear_warning()
	sprite.modulate = Color(1.6, 1.23, 0.90)
	_defeat_blast(Vector2(-21, 5), 49.0)
	var animation := create_tween()
	animation.tween_interval(0.14)
	animation.tween_callback(_defeat_blast.bind(Vector2(18, -18), 36.0))
	animation.tween_interval(0.14)
	animation.tween_callback(_defeat_blast.bind(Vector2(5, 11), 58.0))
	animation.tween_property(sprite, "modulate:a", 0.0, 0.28)
	animation.parallel().tween_property(sprite, "scale", sprite.scale * 0.65, 0.28)
	animation.tween_callback(_finish_defeat)


func _defeat_blast(offset: Vector2, radius: float) -> void:
	CombatEffect.explosion(get_parent(), global_position + offset, radius)


func _finish_defeat() -> void:
	queue_free()
	defeated.emit()

