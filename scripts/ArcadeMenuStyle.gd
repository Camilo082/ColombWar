extends RefCounted

const FUENTE := "res://assets/ui/menu/fuente_arcade.ttf"


static func skin(original: Theme) -> Theme:
	var result := original.duplicate() as Theme
	var fuente := load(FUENTE) as Font
	if fuente != null:
		result.default_font = fuente
		result.default_font_size = 18
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var is_select: bool = state in ["hover", "pressed"]
		var style: StyleBox
		if state == "focus":
			style = plaque(Color.TRANSPARENT, Color("#fff0ae"))
		else:
			style = _button_frame(is_select, state == "disabled")
		result.set_stylebox(state, "Button", style)
	result.set_color("font_color", "Button", Color("#ffecc4"))
	result.set_color("font_hover_color", "Button", Color("#fff6d8"))
	result.set_color("font_pressed_color", "Button", Color("#ffdf9e"))
	result.set_color("font_disabled_color", "Button", Color("#a2968c"))
	result.set_color("font_outline_color", "Button", Color("#24100c"))
	result.set_constant("outline_size", "Button", 4)
	result.set_font_size("font_size", "Button", 18)
	return result


static func plaque(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.shadow_color = Color(0.10, 0.035, 0.06, 0.64)
	style.shadow_size = 4
	style.shadow_offset = Vector2(2, 3)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


static func _button_frame(active: bool, disabled: bool) -> StyleBoxTexture:
	var art := Image.create_empty(72, 30, false, Image.FORMAT_RGBA8)
	var middle := Color("#57332e") if active else Color("#43272a")
	var edge := Color("#f0c973") if active else Color("#c69544")
	if disabled:
		middle = Color("#3a3034")
		edge = Color("#8a7158")
	for y in range(29):
		var bevel := maxi(0, 4 - mini(y, 28 - y))
		art.fill_rect(Rect2i(bevel, y, 72 - bevel * 2, 1), Color("#1d100c"))
	for y in range(2, 27):
		var bevel := maxi(2, 6 - mini(y, 28 - y))
		art.fill_rect(Rect2i(bevel, y, 72 - bevel * 2, 1), edge.lightened(0.18) if y < 9 else edge.darkened(0.14))
	for y in range(5, 24):
		var bevel := maxi(5, 9 - mini(y, 28 - y))
		var shade := middle.lightened(0.15 * (1.0 - (y - 5) / 18.0))
		art.fill_rect(Rect2i(bevel, y, 72 - bevel * 2, 1), shade)
	for x in [15, 56]:
		for dy in range(-3, 4):
			var radius := 3 - absi(dy)
			art.fill_rect(Rect2i(x - radius, 15 + dy, radius * 2 + 1, 1), edge.lightened(0.30))
		art.set_pixel(x, 15, Color("#6b3f2f"))
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(art)
	style.set_texture_margin(SIDE_LEFT, 20)
	style.set_texture_margin(SIDE_RIGHT, 20)
	style.set_texture_margin(SIDE_TOP, 9)
	style.set_texture_margin(SIDE_BOTTOM, 9)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style
