extends Node

## Captura el menú principal a un PNG para revisión visual.

@export var salida := "res://.prototype-verification/modulo_a_despues.png"
@export var escena := "res://scenes/MainMenu.tscn"
@export var espera := 1.4


func _ready() -> void:
	var instancia: Node = load(escena).instantiate()
	add_child(instancia)
	await get_tree().create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	var imagen := get_viewport().get_texture().get_image()
	var ruta := ProjectSettings.globalize_path(salida)
	var error := imagen.save_png(ruta)
	print("CAPTURA ", ruta, " -> ", error)
	get_tree().quit()
