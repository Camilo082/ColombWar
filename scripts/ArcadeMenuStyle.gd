extends RefCounted

const ARCADE := preload("res://assets/ui/arcade/ArcadeTheme.tres")


static func skin(original: Theme) -> Theme:
	var result := original.duplicate() as Theme
	result.default_font = ARCADE.default_font
	result.default_font_size = 18
	for type in [&"Button", &"OptionButton", &"CheckButton"]:
		for state in ARCADE.get_stylebox_list(type):
			result.set_stylebox(state, type, ARCADE.get_stylebox(state, type))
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


static func window_frame(tint: Color) -> StyleBoxTexture:
	var frame := ARCADE.get_stylebox("panel", "ArcadeModalPanel").duplicate() as StyleBoxTexture
	frame.modulate_color *= tint.lerp(Color.WHITE, 0.73)
	frame.content_margin_left = 14
	frame.content_margin_right = 14
	frame.content_margin_top = 6
	frame.content_margin_bottom = 6
	return frame
