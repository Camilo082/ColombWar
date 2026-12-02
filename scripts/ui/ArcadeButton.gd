class_name ArcadeButton
extends Button

enum Symbol {
	NONE, PLAY, CONTINUE, CHARACTERS, OPTIONS, MAP, BACK, SHOP, INVENTORY,
	STATS, PAUSE, MULTIPLAYER, CONFIRM, RETRY, CLOSE,
}

const SKIN := preload("res://assets/ui/arcade/ArcadeTheme.tres")
const SYMBOLS := preload("res://assets/ui/arcade/iconos.png")
const SYMBOL_SIZE := 13
const SELECTED_STYLE := &"ArcadeSelectedButton"

@export var symbol: Symbol = Symbol.NONE:
	set(value):
		symbol = value
		if is_node_ready():
			_apply_button_role()
			_apply_symbol()
@export var feedback_sound := true
@export var confirmation_sound := true

var _symbol_icon: AtlasTexture
var _feedback: Tween
var _base_modulate: Color
var _held := false
var _emphasis := 0.0
var _depression := 0.0
var _target := Vector2.ZERO


func _ready() -> void:
	if theme == null:
		theme = SKIN
	texture_filter = TEXTURE_FILTER_LINEAR
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_base_modulate = self_modulate
	_apply_button_role()
	_apply_symbol()
	_update_pivot()
	resized.connect(_update_pivot)
	var container := get_parent() as Container
	if container:
		container.sort_children.connect(_restore_scale, CONNECT_DEFERRED)
	draw.connect(_sync_feedback, CONNECT_DEFERRED)
	button_down.connect(_set_held.bind(true))
	button_up.connect(_set_held.bind(false))
	mouse_entered.connect(_play_selection_on_hover)
	focus_entered.connect(_play_selection_on_focus)
	pressed.connect(_play_confirmation)


func _apply_button_role() -> void:
	if toggle_mode or theme_type_variation not in [&"", &"ArcadeConfirmButton", &"ArcadeCancelButton"]:
		return
	match symbol:
		Symbol.CONFIRM, Symbol.RETRY:
			theme_type_variation = &"ArcadeConfirmButton"
		Symbol.BACK, Symbol.CLOSE:
			theme_type_variation = &"ArcadeCancelButton"
		_:
			theme_type_variation = &""


func _apply_symbol() -> void:
	if icon != null and icon != _symbol_icon:
		return
	if symbol == Symbol.NONE:
		icon = null
		_symbol_icon = null
		return
	if _symbol_icon == null:
		_symbol_icon = AtlasTexture.new()
		_symbol_icon.atlas = SYMBOLS
		_symbol_icon.filter_clip = true
	_symbol_icon.region = Rect2((symbol - 1) * SYMBOL_SIZE, 0, SYMBOL_SIZE, SYMBOL_SIZE)
	_update_symbol_offset()
	icon = _symbol_icon


func _sync_feedback() -> void:
	var focused := has_focus() and not disabled
	var variation := theme_type_variation
	match theme_type_variation:
		&"", SELECTED_STYLE, &"ArcadeFocusButton":
			variation = SELECTED_STYLE if toggle_mode and button_pressed and not _held else &"ArcadeFocusButton" if focused else &""
		&"HomeArcadeButton", &"HomeFocusButton":
			variation = &"HomeFocusButton" if focused else &"HomeArcadeButton"
	if theme_type_variation != variation:
		theme_type_variation = variation

	var highlighted := not disabled and (is_hovered() or has_focus())
	var target := Vector2(float(highlighted), float(not disabled and _held))
	if target == _target:
		return
	_target = target
	if _feedback and _feedback.is_valid():
		_feedback.kill()
	_feedback = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_feedback.tween_method(_animate_feedback, Vector2(_emphasis, _depression), _target, 0.14)


func _set_held(value: bool) -> void:
	_held = value
	queue_redraw()


func _animate_feedback(value: Vector2) -> void:
	_emphasis = value.x
	_depression = value.y
	_restore_scale()
	self_modulate = _base_modulate * Color(1.0 + 0.09 * _emphasis, 1.0 + 0.08 * _emphasis, 1.0 + 0.05 * _emphasis)
	_update_symbol_offset()


func _restore_scale() -> void:
	scale = Vector2.ONE * (1.0 + 0.025 * _emphasis * (1.0 - _depression))


func _update_symbol_offset() -> void:
	if _symbol_icon != null:
		# The atlas cell keeps its size while the glyph moves inside its padding.
		_symbol_icon.margin = Rect2(0.5 + 2.0 * _emphasis, 0.5 + 2.0 * _depression, 3.0, 3.0)


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _play_selection_on_hover() -> void:
	if feedback_sound and not disabled and not has_focus():
		Sound.play(&"ui_button_select")


func _play_selection_on_focus() -> void:
	if feedback_sound and not disabled and not is_hovered():
		Sound.play(&"ui_button_select")


func _play_confirmation() -> void:
	if feedback_sound and confirmation_sound and not disabled:
		Sound.play(&"ui_button_confirm")
