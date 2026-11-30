extends Area2D

const Player = preload("res://scripts/Player.gd")

@onready var spawn_point: Marker2D = $SpawnPoint


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player != null and player.health > 0 and player.respawn_point != spawn_point:
		activate(player)
		if get_parent().has_method("save_checkpoint"):
			get_parent().save_checkpoint()


func activate(player: Player) -> void:
	player.respawn_point = spawn_point
	for member in get_tree().get_nodes_in_group(&"crew"):
		member.respawn_point = spawn_point
