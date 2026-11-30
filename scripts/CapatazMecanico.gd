extends "res://scripts/Boss.gd"

const PRESS_RADIUS := 57.0
@export var armored_cycles := false
var track_clock := 0.0
var impact_time := 0.0
@onready var mark: Polygon2D = $RuptureMark

func _boss_name() -> String:
	return "El Capataz Mecánico"


func blocks_projectile(_from: Vector2) -> bool:
	return armored_cycles and attack != Attack.RECOVERY and not dying

func _pattern() -> Array[int]:
	if phase == 2 and use_burst:
		return [Strike.RUPTURE, Strike.HIGH]
	return [Strike.RUPTURE] if use_burst or phase == 2 else [Strike.BOLT]

func _on_warning(strike: int) -> void:
	if strike != Strike.RUPTURE:
		boss_label.text = "Remache alto" if strike == Strike.HIGH else "Remache bajo"
		return
	mark.position = Vector2(target_x - global_position.x, 45)
	mark.show()
	warning.hide()
	boss_label.text = "Compactación · sal de la franja"

func _clear_warning() -> void:
	super()
	mark.hide()

func _perform_strike(strike: int) -> void:
	if strike != Strike.RUPTURE:
		super(strike)
		return
	impact_time = 0.23
	var floor_y := global_position.y + 45
	for member in get_tree().get_nodes_in_group("crew"):
		if absf(member.global_position.x - target_x) <= PRESS_RADIUS and absf(member.global_position.y + 24 - floor_y) < 25:
			member.take_contact_damage(self)
	CombatEffect.burst(get_parent(),Vector2(target_x,floor_y),Color("#f7bf68"),14,PRESS_RADIUS)
	Sound.play(&"explosion")

func _process(delta: float) -> void:
	if dying:
		return
	impact_time = maxf(0,impact_time-delta)
	visual_hit_time = maxf(0,visual_hit_time-delta)
	track_clock = fmod(track_clock + delta * 6, 2.0)
	if impact_time > 0.0:
		sprite.frame = 4 if impact_time > 0.12 else 5
	elif mark.visible:
		sprite.frame = 2 if attack_timer > 0.4 else 3
	else:
		sprite.frame = int(track_clock) if attack == Attack.REST else 0
	sprite.self_modulate = Color("#ffdba3") if visual_hit_time > 0.0 else Color.WHITE
	if armored_cycles and attack == Attack.RECOVERY:
		if visual_hit_time <= 0.0:
			sprite.self_modulate = Color("#b7d1d4")
		boss_label.text = "Caldera expuesta"
	elif boss_label.text == "Caldera expuesta":
		boss_label.text = _boss_name() + " · F%d" % phase
