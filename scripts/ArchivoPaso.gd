extends Area2D
const PlayerType := preload("res://scripts/Player.gd")

# Las tapas pertenecen al primer plano. El dintel y su colisión quedan fijos.
@onready var front: Node2D = $Frente
var movement: Tween

func _ready() -> void:
	body_entered.connect(_update_cover.unbind(1))
	body_exited.connect(_update_cover.unbind(1))

func _update_cover() -> void:
	var open := false
	for visitor in get_overlapping_bodies():
		if visitor is PlayerType:
			open = true
			break
	if movement:
		movement.kill()
	movement = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	movement.tween_property(front, "position:x", -38.0 if open else 0.0, 0.22)
	movement.tween_property(front, "modulate:a", 0.09 if open else 1.0, 0.22)
