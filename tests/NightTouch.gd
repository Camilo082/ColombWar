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
	panel.free()
	assert(not Input.is_action_pressed(&"move_right"))
	print("TACTIL 0")
	get_tree().quit()
