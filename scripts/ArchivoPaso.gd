extends Area2D
const PlayerType := preload("res://scripts/Player.gd")

# Las tapas pertenecen al primer plano. El dintel y su colisión quedan fijos.
@export_range(0.0, 1.0, 0.01) var revealed_opacity := 0.09
@onready var front: Node2D = $Frente
var movement: Tween
var cover_open := false

func _ready() -> void:
	body_entered.connect(_update_cover.unbind(1), CONNECT_DEFERRED)
	body_exited.connect(_update_cover.unbind(1), CONNECT_DEFERRED)

func _update_cover() -> void:
	var open := false
	for visitor in get_overlapping_bodies():
		if visitor is PlayerType:
			open = true
			break
	if open == cover_open:
		return
	cover_open = open
	if movement:
		movement.kill()
	movement = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	movement.tween_property(front, "position:x", -38.0 if open else 0.0, 0.22)
	movement.tween_property(front, "modulate:a", revealed_opacity if open else 1.0, 0.22)
