extends "res://scripts/SatiricalBoss.gd"

@onready var clockwork: Sprite2D = $Clockwork
var exhaust_left := 0.0

func _pattern() -> Array[int]:
	match phase:
		1: return [Move.DECREE]
		2: return [Move.PAPER, Move.PAPER] if use_burst else [Move.PAPER]
		_: return [Move.COUNTER]

func _perform_strike(strike: int) -> void:
	show_attack()
	var muzzle := global_position + Vector2(55 * aim, 6)
	match strike:
		Move.DECREE:
			_bolt(muzzle, Vector2(aim, 0))
		Move.PAPER:
			_bolt(muzzle, Vector2(aim, 0))
			_bolt(muzzle - Vector2(0, 28), Vector2(aim, -0.08))
		Move.COUNTER:
			for slope in [-0.24, 0.0, 0.14]:
				_bolt(muzzle, Vector2(aim, slope))
	Sound.play(&"launcher")

func _warn_next_strike() -> void:
	super()
	if attack == Attack.WARNING:
		warning.position.y = 6

func take_projectile_hit(damage: int) -> void:
	if attack == Attack.TRANSITION:
		return
	super(damage + 2 if damage > 0 and attack == Attack.RECOVERY else damage)

func _physics_process(delta: float) -> void:
	super(delta)
	if dying:
		return
	var exposed := attack == Attack.RECOVERY
	clockwork.visible = exposed or phase > 1
	clockwork.position.x = -15.0 if art.flip_h else 15.0
	clockwork.rotation += delta * (4.0 if phase == 3 else 1.3)
	clockwork.modulate = Color("#fff2b0") if exposed else Color("#ff7056") if phase == 3 else Color("#c884fa")
	if exposed:
		boss_label.text = "Reloj expuesto · %d/%d" % [hit_points, max_health]
	exhaust_left -= delta
	if phase == 3 and exhaust_left <= 0.0 and player != null and $HealthBar.visible:
		exhaust_left = 0.24
		CombatEffect.burst(get_parent(), global_position + Vector2(-45, -65), Color(0.54,0.44,0.58,0.55), 4, 16.0)

func restore_health(points: int) -> void:
	super(points)
	health_fill.color = [Color("#e9b85b"), Color("#cf8bee"), Color("#ff6852")][phase - 1]

func _play_defeat() -> void:
	super()
	clockwork.hide()
	var sequence := create_tween()
	for at in [Vector2(-46,-35), Vector2(50,-30), Vector2(0,-74), Vector2(17,-8)]:
		sequence.tween_interval(0.21)
		sequence.tween_callback(_defeat_blast.bind(at, 48.0))
