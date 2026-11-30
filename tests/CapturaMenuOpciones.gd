extends Node

## Captura un submenú del menú principal para revisar tipografía y estilos.

@export var salida := "res://.prototype-verification/modulo_a_opciones.png"


func _ready() -> void:
	var menu: Control = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(0.5).timeout
	(menu.get_node("Home/Panel/Buttons/Options") as Button).pressed.emit()
	await get_tree().create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	var imagen := get_viewport().get_texture().get_image()
	var ruta := ProjectSettings.globalize_path(salida)
	print("CAPTURA ", ruta, " -> ", imagen.save_png(ruta))
	get_tree().quit()
