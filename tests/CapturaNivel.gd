extends Node

## Captura varios puntos de un nivel para revisar composición, parallax y alineación.
## Uso: godot --path . res://tests/CapturaNivel.tscn
## Requiere que la escena exportada tenga LevelCamera.

@export var escena := "res://scenes/Level2.tscn"
@export var prefijo := "res://.prototype-verification/nivel2"
@export var posiciones: Array[float] = [520.0, 2200.0, 4000.0, 6100.0]
@export var espera := 1.2


func _ready() -> void:
	var nivel: Node = load(escena).instantiate()
	add_child(nivel)
	await get_tree().create_timer(espera).timeout
	var cam := nivel.get_node_or_null("LevelCamera") as Camera2D
	if cam == null:
		print("CAPTURA sin LevelCamera")
		get_tree().quit()
		return
	cam.set_physics_process(false)
	cam.set_process(false)
	for i in posiciones.size():
		var x: float = posiciones[i]
		cam.global_position = Vector2(x, cam.global_position.y)
		cam.force_update_scroll()
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var imagen := get_viewport().get_texture().get_image()
		var ruta := ProjectSettings.globalize_path("%s_%d.png" % [prefijo, i])
		print("CAPTURA ", ruta, " -> ", imagen.save_png(ruta))
	get_tree().quit()
