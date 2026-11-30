extends TextureRect

# El encuadre depende únicamente del tamaño de la ventana.
func _ready() -> void:
	texture = preload("res://assets/ui/menu/plaza_del_ocaso.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
