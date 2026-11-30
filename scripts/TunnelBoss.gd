extends "res://scripts/NightBoss.gd"

const BASE_HEALTH: int = 40
const RUPTURE_RADIUS: float = 68.0
@onready var rupture_mark: Polygon2D = $RuptureMark


func balance_for_party(size: int) -> void:
	max_health = BASE_HEALTH + 8 * maxi(0, size - 1)
	restore_health(max_health)


func _process(delta: float) -> void:
	super(delta)
	if rupture_mark.visible:
		rupture_mark.color.a = 0.42 + sin(attack_timer * 27.0) * 0.18


func _boss_name() -> String:
	return "Guardián del Silencio"


func _pattern() -> Array[int]:
	var near := _target_distance() <= preferred_distance
	match phase:
		1: return [Strike.BOLT] if use_burst else [Strike.RUPTURE]
		2: return [Strike.RUPTURE, Strike.BOLT] if near or use_burst else [Strike.LOB, Strike.RUPTURE]
		_: return [Strike.RUPTURE, Strike.HIGH, Strike.LOB] if near == use_burst else [Strike.BOLT, Strike.RUPTURE, Strike.BOLT]


func _on_warning(strike: int) -> void:
	if strike == Strike.RUPTURE:
		rupture_mark.global_position = Vector2(target_x, 441.0)
		rupture_mark.show()


func _clear_warning() -> void:
	super()
	rupture_mark.hide()


func _perform_strike(strike: int) -> void:
	if strike != Strike.RUPTURE:
		super(strike)
		return
	show_attack()
	var center := Vector2(target_x, 438.0)
	CombatEffect.burst(get_parent(), center, Color(1, 0.36, 0.26), 14, RUPTURE_RADIUS)
	Sound.play(&"explosion")
	for member in get_tree().get_nodes_in_group(&"crew"):
		if absf(member.global_position.x - target_x) < RUPTURE_RADIUS and member.global_position.y > 379.0:
			member.take_contact_damage(self)



func _recovery_duration(strike: int) -> float:
	return super(strike) + (0.36 if strike == Strike.RUPTURE else 0.0)
