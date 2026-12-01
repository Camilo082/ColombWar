extends "res://scripts/r10/MinibossVisual.gd"

const MACHINE := preload("res://assets/levels/reino_cafe/correccion/trapiche.png")
const BRASS := Color("#84765c")
const CORE := Color("#e0b774")
const RANGE := 57.0

@export var summit := false
var shutters := 0.0
var spark := 0.0
var fade := 1.0


func _ready() -> void:
	super()
	sprite.visible = visual_frames != null
	boss_label.show()
	if summit:
		boss_label.hide()
	recovery_bonus = 2


func _miniboss_slug() -> String:
	return "" if summit else "despulpadora"


func _boss_name() -> String:
	return "Molino de la Cumbre" if summit else "Despulpadora de Guardia"


func _pattern() -> Array[int]:
	if summit and phase == 2:
		return [Strike.HIGH, Strike.RUPTURE] if use_burst else [Strike.LOB, Strike.BOLT]
	return [Strike.RUPTURE] if use_burst else [Strike.BOLT]


func _follow_up_options() -> Array[int]:
	return [Strike.HIGH, Strike.RUPTURE]


func blocks_projectile(_from: Vector2) -> bool:
	return attack != Attack.RECOVERY and not dying


func take_projectile_hit(damage: int) -> void:
	if not blocks_projectile(global_position):
		super(damage)


func _on_warning(strike: int) -> void:
	if strike == Strike.RUPTURE:
		warning.hide()
		boss_label.text = "Pisón · sal de la franja"
	elif strike == Strike.LOB:
		boss_label.text = "Tolva abierta · proyectil en arco"
	else:
		boss_label.text = "Rodillo alto" if strike == Strike.HIGH else "Descarga del rodillo"


func _perform_strike(strike: int) -> void:
	spark = 0.20
	if strike != Strike.RUPTURE:
		super(strike)
		if visual_attack_time > 0.0:
			_animate_strike(strike)
		return
	_animate_strike(strike)
	var floor_y := global_position.y + 46.0
	for member in get_tree().get_nodes_in_group(&"crew"):
		if absf(member.global_position.x - target_x) < RANGE and absf(member.global_position.y + 24.0 - floor_y) < 24.0:
			member.take_contact_damage(self)
	CombatEffect.burst(get_parent(), Vector2(target_x, floor_y - 3), CORE, 16, RANGE)
	Sound.play(&"explosion")


func _process(delta: float) -> void:
	super(delta)

	shutters = move_toward(shutters, float(attack == Attack.RECOVERY), delta * 5.0)
	spark = maxf(spark - delta, 0.0)
	if attack == Attack.RECOVERY:
		boss_label.text = "Transmisión expuesta"
	elif boss_label.text == "Transmisión expuesta":
		boss_label.text = _boss_name()
	queue_redraw()


func _draw() -> void:
	if attack == Attack.WARNING and not strikes.is_empty() and strikes[0] == Strike.RUPTURE:
		var strip := Rect2(target_x - global_position.x - RANGE, 40, RANGE * 2, 5)
		draw_rect(strip, Color(CORE, 0.86))
		for tooth in range(1, 9):
			draw_rect(Rect2(strip.position + Vector2(tooth * 12, -4), Vector2(3, 4)), BRASS.lightened(0.32))
	if visual_frames != null:
		return
	var size := Vector2(159, 109) if summit else Vector2(128, 90)
	var placement := Rect2(Vector2(-size.x * 0.5, 45.0 - size.y), size)
	var warning_glow := 0.08 + 0.12 * absf(sin(attack_timer * 15.0)) if attack == Attack.WARNING else 0.0
	var light := 1.0 + warning_glow + spark * 0.75
	var tint := Color(light, light, light, fade)
	var cell := Vector2(MACHINE.get_width() * 0.5, MACHINE.get_height())
	draw_texture_rect_region(MACHINE, placement, Rect2(Vector2.ZERO, cell), tint, false, true)
	if shutters > 0.0:
		tint.a *= shutters
		draw_texture_rect_region(MACHINE, placement, Rect2(Vector2(cell.x, 0), cell), tint, false, true)

func _play_defeat() -> void:
	super()
	if visual_frames == null:
		create_tween().tween_property(self, "fade", 0.0, 0.54)
