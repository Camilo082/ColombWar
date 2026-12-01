extends "res://scripts/r10/MinibossVisual.gd"

const BusArt := preload("res://scripts/BogothamBusArt.gd")
const IMPACT_RADIUS := 58.0

var body_art: BusArt
var impact := 0.0


func _ready() -> void:
	super()
	boss_label.position.x = -84
	boss_label.size.x = 260
	boss_label.show()
	if visual_frames != null:
		return
	sprite.hide()
	body_art = BusArt.new()
	body_art.name = "Carroceria"
	add_child(body_art)
	move_child(body_art, 2)


func _miniboss_slug() -> String:
	return "articulado"


func _boss_name() -> String:
	return "El Articulado"


func blocks_projectile(_from: Vector2) -> bool:
	return attack != Attack.RECOVERY and not dying


func take_projectile_hit(damage: int) -> void:
	if not blocks_projectile(global_position):
		super(damage)


func _pattern() -> Array[int]:
	return [Strike.HIGH, Strike.RUPTURE] if phase == 2 and use_burst else (
		[Strike.RUPTURE] if use_burst else [Strike.BOLT])


func _follow_up_options() -> Array[int]:
	return [Strike.BOLT, Strike.RUPTURE]


func _on_warning(strike: int) -> void:
	if strike == Strike.RUPTURE:
		shot_guide.hide()
		warning.hide()
		queue_redraw()
		boss_label.text = "Pisotón hidráulico · sal de la franja"
	else:
		boss_label.text = "Descarga delantera" if strike == Strike.BOLT else "Descarga alta"


func _clear_warning() -> void:
	super()
	queue_redraw()


func _perform_strike(strike: int) -> void:
	impact = 0.25
	if strike != Strike.RUPTURE:
		super(strike)
		if visual_attack_time > 0.0:
			_animate_strike(strike)
		return
	_animate_strike(strike)
	var floor_y := global_position.y + 44
	for member in get_tree().get_nodes_in_group(&"crew"):
		if absf(member.global_position.x - target_x) < IMPACT_RADIUS and absf(member.global_position.y + 24 - floor_y) < 24:
			member.take_contact_damage(self)
	CombatEffect.burst(get_parent(), Vector2(target_x, floor_y), Color("#e0ab74"), 14, IMPACT_RADIUS)
	Sound.play(&"explosion")


func _process(delta: float) -> void:
	super(delta)
	if dying:
		return
	impact = maxf(0, impact - delta)
	var open := attack in [Attack.WARNING, Attack.FIRING, Attack.RECOVERY, Attack.TRANSITION]
	if body_art != null:
		body_art.articulation = move_toward(body_art.articulation, float(open), delta * 4)
		body_art.open_core = attack == Attack.RECOVERY
		body_art.flash = 0.33 if visual_hit_time > 0.0 else impact
		body_art.wheel_phase = int(Time.get_ticks_msec() / 130) % 3 - 1 if attack == Attack.REST else 0
		body_art.scale.x = aim
		body_art.queue_redraw()
	if attack == Attack.RECOVERY:
		boss_label.text = "Fuelle abierto · núcleo expuesto"
	elif boss_label.text == "Fuelle abierto · núcleo expuesto":
		boss_label.text = _boss_name()
	queue_redraw()


func _draw() -> void:
	if attack == Attack.WARNING and not strikes.is_empty() and strikes[0] == Strike.RUPTURE and not dying:
		var rect := Rect2(target_x - global_position.x - IMPACT_RADIUS, 40, IMPACT_RADIUS * 2, 4)
		draw_rect(rect, Color("#e8b575"))
		for column in 9:
			draw_rect(Rect2(rect.position + Vector2(column * 13, -5), Vector2(3, 5)), Color("#b66d4c"))


func _play_defeat() -> void:
	super()
	if body_art == null:
		return
	var collapse := create_tween().set_parallel()
	collapse.tween_property(body_art, "modulate:a", 0.0, 0.50)
	collapse.tween_property(body_art, "position:y", 10.0, 0.48)
