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
