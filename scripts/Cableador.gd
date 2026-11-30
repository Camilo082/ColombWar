extends "res://scripts/Guardagujas.gd"


func _show_pose(clip: StringName, tint := Color.WHITE) -> void:
	if charge_state == Charge.PATROL:
		super(clip, tint)
		return
	animated.flip_h = charge_heading < 0.0
	if clip == &"hit" or clip == &"die":
		super(clip, tint)
		return
	match charge_state:
		Charge.WINDUP:
			super(&"windup", WARNING_COLOR)
		Charge.RUSH:
			super(&"strike")
		Charge.RECOVER:
			super(&"recover", RECOVERY_COLOR)


func _update_charge(delta: float) -> void:
	if charge_state == Charge.PATROL and melee_state != Melee.READY:
		return
	if charge_state == Charge.WINDUP and stagger_left > 0.0:
		_set_charge(Charge.RECOVER, 0.56)
		return
	super(delta)


func take_projectile_hit(damage: int) -> void:
	if damage > 0 and charge_state == Charge.RECOVER:
		damage += 1
	super(damage)
