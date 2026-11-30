extends "res://scripts/Boss.gd"

const Regions = preload("res://scripts/r9_extensos/Regions.gd")
const OPENING := [Strike.BOLT, Strike.LOB, Strike.HIGH, Strike.HIGH, Strike.BOLT, Strike.LOB, Strike.BOLT]
const FOLLOW_UP := [Strike.HIGH, Strike.BOLT, Strike.LOB, Strike.BOLT, Strike.LOB, Strike.HIGH, Strike.BOLT]

@export_range(0, 6) var region := 0


func _ready() -> void:
	visual_sheet = load("res://assets/enemy/r9_originales/jefe_%d.png" % region) as Texture2D
	max_health = [18, 20, 23, 25, 27, 24, 28][region]
	hit_points = max_health
	preferred_distance = [160.0, 135.0, 210.0, 190.0, 225.0, 155.0, 170.0][region]
	recovery_seconds = [1.60, 1.44, 1.58, 1.36, 1.46, 1.52, 1.42][region]
	phase_count = 2 if region < 2 else 3
	second_phase_health = 0.63
	final_phase_health = 0.30
	patrol_radius = 176.0
	activation_range = 405.0
	$Sprite/Armor.hide()
	super()


func balance_for_party(size: int) -> void:
	max_health += (size - 1) * 3
	restore_health(max_health)


func _boss_name() -> String:
	return Regions.BOSSES[region]


func _pattern() -> Array[int]:
	var opener: int = OPENING[region]
	var follow: int = FOLLOW_UP[region]
	if phase == 1:
		return [opener] if use_burst else [Strike.BOLT]
	if phase == 2:
		return [opener, follow] if use_burst else [follow]
	return [follow, opener, Strike.BOLT] if use_burst else [opener, follow]


func _boss_warning_duration(seconds: float) -> float:
	return maxf(0.49, super(seconds))


func _barrel_height(strike: int) -> float:
	# The playable floor is 24 px below the boss origin in Arte Cierre.
	match strike:
		Strike.HIGH: return -36.0
		Strike.LOB: return -20.0
		_: return -6.0
