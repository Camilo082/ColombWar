extends Node

const CONTROLS := preload("res://scripts/MobileControls.gd")

func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var panel := CONTROLS.new()
	add_child(panel)
	await get_tree().process_frame
	panel.layout.clear()
	for index in range(-1, panel.ACTIONS.size()):
		assert(panel.is_visible_control(index))
		assert(not panel._icon_paths(index).is_empty())
	panel.set_control_value(0, "scale", 1.5)
	assert(is_equal_approx(panel._radius(0), 67.5 * panel._control_scale(panel._safe_rect())))
	panel.set_control_value(0, "position", Vector2(0.1, 0.25))
	assert(panel._safe_rect().has_point(panel._button_center(0)))
	panel.layout.clear()
	var movement := InputEventScreenTouch.new()
	movement.index = 0
	movement.position = panel._stick_center() + Vector2(40, 0)
	movement.pressed = true
	panel._input(movement)
	var attack := InputEventScreenTouch.new()
	attack.index = 1
	attack.position = panel._button_center(1)
	attack.pressed = true
	panel._input(attack)
	assert(Input.is_action_pressed(&"move_right") and Input.is_action_pressed(&"melee"))
	attack.pressed = false
	panel._input(attack)
	assert(Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"melee"))
	var drag := InputEventScreenDrag.new()
	drag.index = movement.index
	drag.position = panel._stick_center() + Vector2(18, -45)
	panel._input(drag)
	if Input.is_action_pressed(&"move_right") or not Input.is_action_pressed(&"aim_up"):
		push_error("Una inclinación casi vertical debe apuntar arriba sin desplazar al jugador")
		get_tree().quit(1)
		return
	drag.position = panel._stick_center() + Vector2(36, -36)
	panel._input(drag)
	assert(Input.is_action_pressed(&"aim_up") and Input.is_action_pressed(&"move_right"))
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	if Input.is_action_pressed(&"aim_up") or Input.is_action_pressed(&"move_right"):
		push_error("Pausar debe soltar el joystick táctil")
		get_tree().quit(1)
		return
	get_tree().paused = false
	panel._input(drag)
	assert(not Input.is_action_pressed(&"move_right"))
	panel._input(movement)
	assert(Input.is_action_pressed(&"move_right"))
	panel.competitive = true
	panel._set_competitive_grenades(1)
	assert(panel._caption(6) == "GRAN.")
	panel._set_competitive_grenades(0)
	assert(panel._caption(6) == "GUARD.")
	var slide := InputEventScreenTouch.new()
	slide.index = 2
	slide.position = panel._button_center(5)
	slide.pressed = true
	panel._input(slide)
	assert(Input.is_action_pressed(&"slide") and not Input.is_action_pressed(&"aim_down"))
	slide.pressed = false
	panel._input(slide)
	movement.pressed = false
	panel._input(movement)
	for dimensions: Vector2 in [Vector2(480, 270), Vector2(720, 540), Vector2(960, 540), Vector2(1280, 540)]:
		panel.size = dimensions
		var bounds := panel._safe_rect()
		assert(panel.layout_valid())
		for index in panel.ACTIONS.size():
			if not panel.is_visible_control(index):
				continue
			var center: Vector2 = panel._button_center(index)
			assert(bounds.grow(-panel._radius(index) + 0.01).has_point(center))
			assert(center.distance_to(panel._stick_center()) >= panel._radius(-1) + panel._radius(index))
			if index == 8:
				continue
			var tap := InputEventScreenTouch.new()
			tap.index = 7
			tap.position = center
			tap.pressed = true
			panel._input(tap)
			assert(Input.is_action_pressed(panel.ACTIONS[index]))
			tap.pressed = false
			panel._input(tap)
			assert(not Input.is_action_pressed(panel.ACTIONS[index]))
	panel.free()
	assert(not Input.is_action_pressed(&"move_right"))
	await _test_editor()
	print("TACTIL 0")
	get_tree().quit()

func _test_editor() -> void:
	var editor = preload("res://scenes/TouchLayoutEditor.tscn").instantiate()
	add_child(editor)
	await get_tree().process_frame
	var preview = editor.preview
	preview.layout.clear()
	var evidence := OS.get_environment("CW_TOUCH_EVIDENCE")
	if not evidence.is_empty():
		await RenderingServer.frame_post_draw
		assert(get_viewport().get_texture().get_image().save_png(evidence.path_join("editor.png")) == OK)
		await _render_controls(evidence)
	assert(editor.selector.item_count == 13)
	assert(preview.size.x > 0 and preview.size.y > 0)
	for index in range(-1, preview.ACTIONS.size()):
		editor._select(index)
		assert(editor.visible_toggle.button_pressed)
		editor.visible_toggle.button_pressed = false
		assert(not preview.is_visible_control(index))
		editor.visible_toggle.button_pressed = true

	var tap := InputEventScreenTouch.new()
	tap.index = 3
	tap.position = preview.get_global_transform_with_canvas() * preview._button_center(11)
	tap.pressed = true
	preview._input(tap)
	assert(editor.selected == 11)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = preview.get_global_transform_with_canvas() * (preview.size * Vector2(0.5, 0.45))
	preview._input(drag)
	tap.pressed = false
	preview._input(tap)
	assert(preview._entry(11).position.is_equal_approx(Vector2(0.5, 0.45)))
	editor.scale_slider.value = 1.35
	editor.opacity_slider.value = 0.45
	editor.visible_toggle.button_pressed = false
	var path := "user://touch_layout_test.cfg"
	assert(preview.save_layout(path))
	var saved := CONTROLS.load_layout(path)
	assert(saved == preview.layout)
	assert(is_equal_approx(saved["11"].opacity, 0.45) and not saved["11"].visible)
	assert(is_equal_approx(saved["11"].scale, 1.35))
	var reloaded := CONTROLS.new()
	reloaded.layout = saved
	reloaded.size = Vector2(1280, 540)
	assert(reloaded._button_center(11).is_equal_approx(reloaded.size * Vector2(0.5, 0.45)))
	reloaded.free()
	assert(DirAccess.remove_absolute(path) == OK)
	editor._reset()
	assert(preview.layout.is_empty() and preview.is_visible_control(11))
	editor.free()

func _render_controls(evidence: String) -> void:
	for dimensions: Vector2i in [Vector2i(480, 270), Vector2i(720, 540), Vector2i(1280, 540)]:
		var surface := SubViewport.new()
		surface.size = dimensions
		surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(surface)
		var hud := CONTROLS.new()
		surface.add_child(hud)
		hud.layout.clear()
		hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var name := "hud-%dx%d.png" % [dimensions.x, dimensions.y]
		assert(surface.get_texture().get_image().save_png(evidence.path_join(name)) == OK)
		surface.free()
