extends Node

signal graphics_changed
signal preview_finished(kept: bool)

const BASE := Vector2i(960, 540)
const MODES := [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED, Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
const MODE_NAMES := ["Ventana", "Ventana maximizada", "Pantalla completa sin bordes", "Pantalla completa exclusiva"]
const RESOLUTIONS := [Vector2i(960,540), Vector2i(1024,768), Vector2i(1280,720), Vector2i(1366,768),
	Vector2i(1600,900), Vector2i(1920,1080), Vector2i(1920,1200), Vector2i(2560,1440),
	Vector2i(2560,1080), Vector2i(3440,1440), Vector2i(3840,2160)]
const FPS_LIMITS := [0, 30, 60, 90, 120, 144, 240]
const PROFILE_NAMES := ["Bajo", "Medio", "Alto", "Ultra", "Personalizado"]
const DEFAULTS := {"mode": 0, "resolution": Vector2i(1280,720), "integer": false, "vsync": true,
	"fps": 60, "particles": 2, "lights": 2, "shadows": 2, "reduced_flashes": false,
	"last_window_mode": 0, "last_fullscreen_mode": 2, "skip_cinematics": false}

var config_path := "user://display.cfg"
var values: Dictionary = DEFAULTS.duplicate()
var restore_state: Dictionary = {}
var preview_timer: Timer
var panel: CanvasLayer
var native := false
var interface_theme: Theme

func _ready() -> void:
	interface_theme = load("res://assets/ui/arcade/ArcadeTheme.tres") as Theme
	get_window().theme = interface_theme
	get_tree().node_added.connect(_theme_canvas_root)
	process_mode = PROCESS_MODE_ALWAYS
	native = DisplayServer.get_name() != "headless"
	preview_timer = Timer.new()
	preview_timer.one_shot = true
	preview_timer.ignore_time_scale = true
	add_child(preview_timer)
	preview_timer.timeout.connect(revert)
	load_preferences()

func _theme_canvas_root(node: Node) -> void:
	var control := node as Control
	if control and control.theme == null and not control.get_parent() is Control:
		control.theme = interface_theme


func load_preferences() -> void:
	var file := ConfigFile.new()
	var loaded := file.load(config_path) == OK
	var stored: Dictionary = {}
	if loaded:
		for key in DEFAULTS:
			stored[key] = file.get_value("display", key, DEFAULTS[key])
	values = validated(stored)
	# Respect the engine's launch resolution on a fresh profile.
	_apply(values, loaded)

func validated(raw: Dictionary) -> Dictionary:
	var clean := DEFAULTS.duplicate()
	for key in DEFAULTS:
		if raw.has(key) and typeof(raw[key]) == typeof(DEFAULTS[key]):
			clean[key] = raw[key]
	clean.mode = clampi(clean.mode, 0, 3 if supports_exclusive() else 2)
	clean.last_window_mode = clampi(clean.last_window_mode, 0, 1)
	clean.last_fullscreen_mode = clampi(clean.last_fullscreen_mode, 2, MODES.size() - 1 if supports_exclusive() else 2)
	var dimensions: Vector2i = clean.resolution
	if dimensions.x < 480 or dimensions.y < 270 or dimensions.x > 16384 or dimensions.y > 16384:
		clean.resolution = DEFAULTS.resolution
	if not clean.fps in FPS_LIMITS:
		clean.fps = DEFAULTS.fps
	for key in ["particles", "lights", "shadows"]:
		clean[key] = clampi(clean[key], 0, 3)
	return clean

func supports_exclusive() -> bool:
	return OS.get_name() in ["Windows", "Linux", "FreeBSD", "NetBSD", "OpenBSD"]

func detail(key: String) -> int:
	return values.get(key, 2)

func profile_index(settings: Dictionary) -> int:
	return settings.particles if settings.particles == settings.lights and settings.lights == settings.shadows else 4

func current_settings() -> Dictionary:
	var actual := values.duplicate()
	if native:
		var index := MODES.find(get_window().mode)
		if index >= 0:
			actual.mode = index
		if index == 0:
			actual.resolution = get_window().size
	return actual

func begin_preview(candidate: Dictionary) -> void:
	if not restore_state.is_empty():
		revert()
	restore_state = {"settings": current_settings(), "position": get_window().position}
	var next := validated(candidate)
	if next.mode <= 1:
		next.last_window_mode = next.mode
	else:
		next.last_fullscreen_mode = next.mode
	if restore_state.settings.mode == 0 and next.mode != 0:
		next.resolution = restore_state.settings.resolution
	if next.mode >= 2 and restore_state.settings.mode <= 1:
		next.last_window_mode = restore_state.settings.mode
	values = next
	_apply(values)
	preview_timer.start(12)

func confirm() -> bool:
	if restore_state.is_empty():
		return false
	# A crash during the countdown leaves the previous configuration on disk.
	var file := ConfigFile.new()
	for key in DEFAULTS:
		file.set_value("display", key, values[key])
	if file.save(config_path) != OK:
		revert()
		return false
	restore_state.clear()
	preview_timer.stop()
	preview_finished.emit(true)
	return true

func revert() -> void:
	if restore_state.is_empty():
		return
	values = restore_state.settings
	_apply(values)
	if native and values.mode == 0:
		get_window().position = restore_state.position
	restore_state.clear()
	preview_timer.stop()
	preview_finished.emit(false)

func _apply(settings: Dictionary, apply_mode := true) -> void:
	var window := get_window()
	window.content_scale_size = BASE
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if settings.integer else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	Engine.max_fps = settings.fps
	if native:
		window.min_size = Vector2i(480, 270)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
		if apply_mode:
			window.mode = MODES[settings.mode]
			if settings.mode == 0:
				var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
				var border := (window.get_size_with_decorations() - window.size).max(Vector2i.ZERO)
				var extent: Vector2i = settings.resolution
				window.size = extent.min((usable.size - border).max(window.min_size))
				window.position = usable.position + (usable.size - window.size) / 2
	graphics_changed.emit()

func toggle_fullscreen() -> void:
	if not restore_state.is_empty():
		revert()
		return
	var next := current_settings()
	next.mode = next.last_window_mode if next.mode >= 2 else next.last_fullscreen_mode
	begin_preview(next)
	confirm()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F11 or event.physical_keycode == KEY_F11):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()

func open_panel(host: Node) -> void:
	if is_instance_valid(panel):
		return
	panel = load("res://scripts/display/DisplayOptions.gd").new()
	host.add_child(panel)
