extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	Campaign.duel_stage = 2
	Campaign.start_training()
	await tree.scene_changed
	var arena = tree.current_scene
	if not arena.has_method("cpu_input"):
		push_error("El versus aún no admite CPU")
		tree.quit(1)
		return
	await tree.create_timer(2.5).timeout
	assert(arena.crew[0].profile.title == "Duque" and arena.crew[1].profile.title == "Cepeda")
	assert(arena.crew[1].controls.remote)
	assert(arena.crew[1].position.x < 1000.0)
	assert(arena.get_node("PlazaArt").stage_index == 2)
	var cpu = arena.crew[1]
	var player = arena.crew[0]
	cpu.position = Vector2(605, 205)
	player.position = Vector2(753, 159)
	cpu.hybrid.mode = 1
	cpu.hybrid.magazines[1] = 4
	var tempo := 72 - 8 * Campaign.duel_cpu_level
	arena.cpu_tick = posmod(8 - 11, tempo)
	arena.cpu_input(1)
	assert(cpu.controls.remote_held & 2 and cpu.controls.remote_aim < 0)
	cpu.hybrid.magazines[1] = 0
	arena.cpu_tick = posmod(2 - 11, tempo)
	arena.cpu_input(1)
	assert(cpu.controls.remote_held & 8 and cpu.controls.remote_aim > 0)
	print("R8_CPU_AIM_RELOAD_OK")
	arena.crew[0].health = 0
	arena._on_health_changed(0)
	await tree.process_frame
	assert(arena.crew[0].health > 0 and arena.state == arena.State.FIGHT)
	Campaign.start_fair()
	await tree.scene_changed
	arena = tree.current_scene
	assert(arena.crew.size() == 2 and arena.crew[0].profile.title == "Duque" and arena.crew[1].profile.title == "Cepeda")
	print("ENTRENAMIENTO_FERIA 0")
	tree.quit()
