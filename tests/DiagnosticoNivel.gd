extends Node

## Diagnóstico: imprime sprites grandes y su textura en Level2.

func _ready() -> void:
	var nivel: Node = load("res://scenes/Level2.tscn").instantiate()
	add_child(nivel)
	await get_tree().create_timer(0.6).timeout
	for node in nivel.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null:
			continue
		var path := sprite.texture.resource_path
		if path.contains("arbol") or path.contains("vines") or path.contains("canopy") or path.contains("plaza") or path.contains("iglesia") or path.contains("casa"):
			print("SPRITE ", sprite.name, " ", path, " pos=", sprite.global_position, " scale=", sprite.scale, " size=", sprite.texture.get_size())
	for node in nivel.find_children("*", "Sprite2D", true, false):
		var s := node as Sprite2D
		if s.texture == null:
			continue
		var used := s.texture.get_image().get_used_rect()
		if used.size.y > 150 and s.global_position.y < 300 and s.scale.y > 0.5:
			print("GRANDE ", s.name, " ", s.texture.resource_path, " pos=", s.global_position, " usedH=", used.size.y, " scale=", s.scale)
	get_tree().quit()
