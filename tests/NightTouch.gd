extends Node

const CONTROLS := preload("res://scripts/MobileControls.gd")

func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var panel := CONTROLS.new()
	add_child(panel)
	await get_tree().process_frame
	panel.layout.clear()
	for index in [9, 10, 11]:
		assert(not panel.is_visible_control(index))
	panel.set_control_value(10, "visible", true)
	assert(panel.is_visible_control(10))
	panel.set_control_value(0, "scale", 1.5)
	assert(is_equal_approx(panel._radius(0), 48.0 * panel._control_scale(panel._safe_rect())))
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
	for dimensions: Vector2 in [Vector2(480, 270), Vector2(960, 540), Vector2(1280, 540)]:
		panel.size = dimensions
		var bounds := panel._safe_rect()
		var factor := panel._control_scale(bounds)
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
	print("TACTIL 0")
	get_tree().quit()
