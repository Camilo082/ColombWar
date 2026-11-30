extends CanvasLayer

const Layers := preload("res://scripts/r9_modular_nuevo/RegionalHorizon.gdshader")

@export var sky: Texture2D
@export var mountains: Texture2D
@export var horizon: Texture2D
@export var zenith := Color("#4f5d8e")
@export var haze := Color("#33465a")
@export var mask_sheet_edges := false

var palette: ShaderMaterial


func _ready() -> void:
	layer = -20
	palette = ShaderMaterial.new()
	palette.shader = Layers
	palette.set_shader_parameter(&"sky", sky)
	palette.set_shader_parameter(&"mountains", mountains)
	palette.set_shader_parameter(&"horizon", horizon)
	palette.set_shader_parameter(&"zenith", zenith)
	palette.set_shader_parameter(&"haze", haze)
	palette.set_shader_parameter(&"mask_sheet_edges", mask_sheet_edges)
	var backdrop := ColorRect.new()
	backdrop.material = palette
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	palette.set_shader_parameter(&"view_size", get_viewport().get_visible_rect().size / camera.zoom)
	palette.set_shader_parameter(&"view_center", camera.get_screen_center_position())
