extends CanvasLayer

const Regions = preload("res://scripts/r9_extensos/Regions.gd")
const DisplayFont := preload("res://assets/ui/menu/fuente_arcade.ttf")
const Style := preload("res://scripts/ArcadeMenuStyle.gd")
const BACKDROPS := [
	"congreso_art/portico/portada.png",
	"plaza_estacion_v1/10-2-cielo.png",
	"medayork_10_2/noche.png",
	"bogotham_10_2/noche.png",
	"caribe_10_2/colonial.png",
	"reino_cafe/correccion/cocora.png",
	"ley_llano/correccion/sabana.png",
]

var panel: Control


func present(level: int, resuming: bool) -> void:
	var index := level - 1
	var accent: Color = Regions.ACCENTS[index]
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var horizon := TextureRect.new()
	horizon.texture = load("res://assets/levels/" + BACKDROPS[index])
	horizon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	horizon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	horizon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(horizon)
	horizon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#16182138"), Color("#161821ef")])
	var scrim := GradientTexture2D.new()
	scrim.gradient = ramp
	scrim.fill_to = Vector2(0, 1)
	shade.texture = scrim
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plaque := Style.plaque(Color("#191620ec"), accent.darkened(0.24))
	plaque.content_margin_left = 24.0
	plaque.content_margin_right = 24.0
	plaque.content_margin_top = 17.0
	plaque.content_margin_bottom = 16.0
	frame.add_theme_stylebox_override("panel", plaque)
	panel.add_child(frame)
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_theme_constant_override("separation", 8)
	frame.add_child(copy)
	_line(copy, Regions.PLACES[index], 18, accent)
	var title := _line(copy, Regions.TITLES[index], 40, Color("#fff0ce"))
	title.name = "RegionTitle"
	title.add_theme_font_override("font", DisplayFont)
	var rule := ColorRect.new()
	rule.color = accent
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(74, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	copy.add_child(rule)
	var brief: String = "Retoma el recorrido desde tu punto de control." if resuming else Regions.BRIEFS[index]
	_line(copy, brief, 20, Color("#fff2dc"))
	_line(copy, "Reanudando misión…" if resuming else "Preparando misión…", 14, accent)
	var layout := func() -> void:
		var view := get_viewport().get_visible_rect().size
		frame.position = (view * Vector2(0.075, 0.49)).round()
		var width := floorf(view.x * 0.82)
		frame.size.x = width
		frame.set_deferred(&"size", Vector2(width, 0.0))
	get_viewport().size_changed.connect(layout)
	layout.call()


func dismiss(immediate: bool) -> void:
	if immediate:
		queue_free()
		return
	var fade := create_tween()
	fade.tween_property(panel, "modulate:a", 0.0, 0.38).set_delay(0.25)
	fade.tween_callback(queue_free)


func _line(parent: VBoxContainer, message: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#14131a"))
	label.add_theme_constant_override("outline_size", 5)
	parent.add_child(label)
	return label
