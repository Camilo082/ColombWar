extends "res://scripts/Boss.gd"


func _ready() -> void:
	activation_range = 490.0
	patrol_radius = 155.0
	super()


func _boss_name() -> String:
	return "Guardián de los Faroles"


func _pattern() -> Array[int]:
	var distant := _target_distance() >= preferred_distance
	match phase:
		1: return [Strike.BOLT, Strike.BOLT]
		2: return [Strike.LOB, Strike.BOLT] if distant or use_burst else [Strike.BOLT, Strike.HIGH]
		_: return [Strike.HIGH, Strike.LOB, Strike.BOLT] if distant == use_burst else [Strike.LOB, Strike.BOLT, Strike.LOB]



func _recovery_duration(strike: int) -> float:
	return super(strike) + (0.23 if strike == Strike.LOB else 0.0)
