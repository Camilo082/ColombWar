extends Label

const Player = preload("res://scripts/Player.gd")

var pickup_tween: Tween

@onready var pickup_message: Label = $PickupMessage


func set_rounds(rounds: int, weapon: int) -> void:
	var heading := "Munición especial"
	if weapon == Player.Weapon.TRIPLE:
		heading = "Disparo triple"
	elif weapon == Player.Weapon.RAPID:
		heading = "Disparo rápido"
	text = "%s: %d" % [heading, rounds]


func show_pickup(rounds: int) -> void:
	if pickup_tween != null and pickup_tween.is_valid():
		pickup_tween.kill()

	pickup_message.text = "Munición +%d" % rounds
	pickup_message.modulate.a = 1.0
	pickup_message.show()

	pickup_tween = create_tween()
	pickup_tween.tween_interval(0.75)
	pickup_tween.tween_property(pickup_message, "modulate:a", 0.0, 0.25)
	pickup_tween.tween_callback(pickup_message.hide)
