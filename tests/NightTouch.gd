extends Node

const CONTROLS := preload("res://scripts/MobileControls.gd")

func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var panel := CONTROLS.new()
	add_child(panel)
	await get_tree().process_frame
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
	assert(panel._caption(6) == "GRAN")
	panel._set_competitive_grenades(0)
	assert(panel._caption(6) == "DEF")
	var slide := InputEventScreenTouch.new()
	slide.index = 2
	slide.position = panel._button_center(5)
	slide.pressed = true
	panel._input(slide)
	assert(Input.is_action_pressed(&"slide") and not Input.is_action_pressed(&"aim_down"))
	panel.free()
	assert(not Input.is_action_pressed(&"move_right"))
	print("TACTIL 0")
	get_tree().quit()
