extends "res://scripts/SatiricalBoss.gd"

var form := 0
var smoke_delay := 0.0
var attack_cursor := 0
var last_move := -1
var reposition_left := 1.15
var destination_x := INF
var hit_cooldown := 0.0
var spotlight_core: Sprite2D
const CORE_LIGHT := preload("res://assets/ui/menu/brillo_farol.png")
const GrenadeScript := preload("res://scripts/Grenade.gd")

func _ready() -> void:
	super()
	spotlight_core = Sprite2D.new()
	spotlight_core.texture = CORE_LIGHT
	spotlight_core.scale = Vector2(0.25,0.25)
	spotlight_core.position = Vector2(0,0)
	spotlight_core.hide()
	add_child(spotlight_core)

func _pattern() -> Array[int]:
	var close := _target_distance() < 183.0
	var above := is_instance_valid(player) and player.global_position.y < global_position.y - 62.0
	var patterns: Array
	match phase:
		1:
			patterns = [[Move.HAMMER],[Move.DECREE,Move.CASE],[Move.CASE]] if close else [[Move.CASE],[Move.DECREE],[Move.DECREE,Move.CASE]]
		2:
			patterns = [[Move.DRONES,Move.PAPER],[Move.CASH,Move.DRONES],[Move.PAPER]] if above else [[Move.SPEECH,Move.DRONES],[Move.DRONES,Move.PAPER],[Move.CASH]]
		_:
			patterns = [[Move.DATA,Move.PAPER],[Move.CASH,Move.DATA],[Move.SIGNAL]] if above else [[Move.SIGNAL,Move.PAPER],[Move.DATA],[Move.CASH,Move.SIGNAL]]
	var chosen: Array[int] = []
	for attempt in patterns.size():
		chosen.assign(patterns[attack_cursor % patterns.size()])
		attack_cursor += 1
		for index in chosen.size():
			if chosen[index] == Move.DRONES and not get_parent().has_node("AltavozIzquierdo"):
				chosen[index] = Move.PAPER
			elif chosen[index] == Move.CASH and not get_parent().has_node("AltavozDerecho"):
				chosen[index] = Move.SPEECH
		if chosen[0] != last_move:
			break
	last_move = chosen[0]
	return chosen

func _patrol(delta: float) -> void:
	if is_inf(destination_x):
		var side := 1.0 if global_position.x >= player.global_position.x else -1.0
		var flank := -side if phase > 1 and attack_cursor % 3 == 2 else side
		destination_x = clampf(player.global_position.x + flank * (245.0 if phase == 1 else 200.0),origin_x-278.0,origin_x+208.0)
	reposition_left -= delta
	var distance := destination_x - global_position.x
	if reposition_left > 0 and absf(distance) > 16.0:
		var speed: float = [152.0,192.0,220.0][phase-1]
		var step := Vector2(clampf(distance,-speed*delta,speed*delta),0)
		if not test_move(global_transform,step) and _has_arena_floor(step):
			global_position += step
			attack_timer = maxf(attack_timer,delta+0.04)
		else:
			reposition_left = 0
	sprite.flip_h = player.global_position.x < global_position.x


func _follow_up_options() -> Array[int]:
	return [Move.PAPER, Move.SPEECH] if phase == 2 else [Move.PAPER, Move.DATA]


func _boss_warning_duration(seconds: float) -> float:
	return maxf(super(seconds), 0.85)

func _execute_strike() -> void:
	super()
	if attack == Attack.RECOVERY:
		reposition_left = 1.15
		destination_x = INF

func _recovery_duration(_strike: int) -> float:
	return [1.5,1.32,1.16][phase-1]

func _warn_next_strike() -> void:
	super()
	if attack != Attack.WARNING:
		return
	boss_label.text = {
		Move.CASE: "¡Tengo aquí el comunicado!",
		Move.DECREE: "Onda de discurso",
		Move.DRONES: "¡En vivo desde la plaza!",
		Move.CASH: "Barrera de exclamaciones",
		Move.SIGNAL: "¡Última palabra! · Salta",
		Move.PAPER: "Descarga de titulares",
		Move.HAMMER: "Golpe de tarima · Salta",
		Move.SPEECH: "Barrido mediático · Sal de la franja",
		Move.DATA: "Lluvia de titulares · Sal de la franja",
	}[warning_move]
	if warning_move in [Move.DECREE, Move.DRONES, Move.PAPER, Move.CASH]:
		warning.position.y = -50.0 if player.global_position.y < global_position.y-62.0 else 8.0

func _perform_strike(strike: int) -> void:
	if strike in [Move.CASE, Move.SIGNAL, Move.HAMMER, Move.SPEECH, Move.DATA]:
		super(strike)
		if strike in [Move.SIGNAL,Move.HAMMER]:
			get_viewport().get_camera_2d().shake_near(global_position)
		return
	var muzzle := global_position + Vector2(58 * aim, warning.position.y)
	var slopes: Array = {
		Move.DECREE: [0.0],
		Move.DRONES: [-0.16, 0.12],
		Move.CASH: [-0.24, 0.0, 0.18],
		Move.PAPER: [-0.34, -0.13, 0.0, 0.16, 0.31],
	}.get(strike, [])
	for slope in slopes:
		_bolt(muzzle,Vector2(aim,slope))
	Sound.play(&"launcher")

func _physics_process(delta: float) -> void:
	var plaza := get_parent().get_node_or_null("PlazaDelDiscurso")
	if plaza != null and not plaza.combat_ready:
		art.visible = plaza.entered
		$HealthBar.hide()
		return
	art.show()
	hit_cooldown = maxf(0,hit_cooldown-delta)
	super(delta)
	if dying:
		return
	if phase != form:
		form = phase
		attack_cursor = 0
		art.sprite_frames = load("res://assets/bosses/MegafonoF%d.tres" % phase)
		art.play(&"phase" if attack == Attack.TRANSITION else &"idle")
		if phase > 1 and attack == Attack.TRANSITION:
			attack_timer = 1.14
			boss_label.text = "La tarima se despliega" if phase == 2 else "El Megáfono se alza"
			get_viewport().get_camera_2d().shake_near(global_position)
			CombatEffect.burst(get_parent(), global_position + Vector2(0, -39),
				Color("#d0a57f"), 14, 45.0)
	spotlight_core.visible = attack == Attack.RECOVERY
	spotlight_core.modulate = Color("#e0b57f").lerp(Color("#9fd6cb"), (phase - 1) * 0.5)
	if attack == Attack.RECOVERY:
		boss_label.text = "Generador expuesto · %d/%d" % [hit_points,max_health]
		art.modulate = Color("#ffdfae")
	else:
		art.modulate = Color.WHITE
	if phase == 3 and $HealthBar.visible:
		smoke_delay -= delta
		if smoke_delay <= 0:
			smoke_delay = 0.25
			CombatEffect.burst(get_parent(),global_position + Vector2(-44,-62),Color(0.45,0.54,0.55,0.65),5,17.0,true)

func take_projectile_hit(damage: int) -> void:
	if damage <= 0 or attack in [Attack.TRANSITION,Attack.INTRO] or not $HealthBar.visible or hit_cooldown > 0:
		return
	hit_cooldown = 0.17
	var vulnerable := attack == Attack.RECOVERY
	var points := mini(damage,2) + 1 if vulnerable else 1
	var threshold := floori(max_health * (second_phase_health if phase == 1 else final_phase_health))
	if phase < 3:
		points = mini(points,hit_points-threshold)
	super(points)

func _play_defeat() -> void:
	dying = true
	strikes.clear()
	set_deferred("collision_layer", 0)
	$CollisionShape2D.set_deferred("disabled",true)
	$HealthBar.hide()
	spotlight_core.hide()
	_clear_warning()
	for hazard in get_parent().get_children():
		if (hazard is EnemyProjectile and hazard.shooter_rid == get_rid()) or (hazard is GrenadeScript and hazard.thrower == get_rid()):
			hazard.queue_free()
	art.play(&"death")
	_defeat_blast(Vector2.ZERO,45.0)
	var blasts := create_tween()
	for offset in [Vector2(-54,-30),Vector2(32,-72),Vector2(52,-8)]:
		blasts.tween_interval(0.20)
		blasts.tween_callback(_defeat_blast.bind(offset,42.0))
	blasts.tween_interval(0.40)
	blasts.tween_callback(_retreat)

func _retreat() -> void:
	art.sprite_frames = preload("res://assets/bosses/MegafonoF1.tres")
	art.play(&"walk")
	art.flip_h = false
	var retreat := create_tween().set_parallel(true)
	retreat.tween_property(self,"position:x",position.x + 510.0,0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	retreat.tween_property(art,"modulate:a",0.0,0.30).set_delay(0.55)
	retreat.chain().tween_callback(_finish_defeat)
