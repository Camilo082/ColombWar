extends SceneTree

func _initialize() -> void:
	verify.call_deferred()

func pad(device: int, button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = true
	return event

func verify() -> void:
	var campaign = root.get_node("Campaign")
	var controls = load("res://scripts/PlayerControls.gd")
	assert(controls.campaign_assignments(2, [5, 8], []) == [5, 8])
	assert(controls.campaign_assignments(2, [8], [5, 8]) == [5, 8])
	assert(controls.campaign_assignments(2, [3, 8], [5, 8]) == [3, 8])
	assert(controls.campaign_assignments(2, [2], []) == [-1, 2])
	campaign.request_selection(1, 2)
	await scene_changed
	var selector = current_scene
	selector.campaign_devices.assign([5, 8])
	selector._input(pad(8, JOY_BUTTON_A))
	assert(selector.chosen.is_empty())
	selector._input(pad(5, JOY_BUTTON_A))
	assert(selector.chosen.size() == 1)
	selector._input(pad(5, JOY_BUTTON_A))
	assert(selector.chosen.size() == 1)
	selector._input(pad(8, JOY_BUTTON_DPAD_RIGHT))
	selector._input(pad(8, JOY_BUTTON_A))
	await scene_changed
	var stage = current_scene
	assert(stage.crew.size() == 2)
	assert(stage.crew[0].profile_index != stage.crew[1].profile_index)
	assert(stage.crew[0].controls.assigned_joypad == 5)
	assert(stage.crew[1].controls.assigned_joypad == 8)
	var shelves: Array[Node] = []
	for body in stage.get_node("Platforms").get_children():
		if body.get_meta("archivo", "") == "estante":
			shelves.append(body)
	assert(shelves.size() == 5)
	for x in [3000, 4700, 2900]:
		stage.crew[0].position.x = x
		stage.crew[1].position.x = x + 35
		await create_timer(0.25).timeout
		for shelf in shelves:
			assert(shelf.get_node("WalkableLedge").is_visible_in_tree())
			assert(not shelf.get_node("CollisionShape2D").disabled)
	print("R14_COOP_OK: selección, dos dispositivos, carga y cinco libreros persistentes")
	root.get_node("Sound").request_quit()
