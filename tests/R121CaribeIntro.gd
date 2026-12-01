extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r121-caribe-%d.cfg" % OS.get_process_id()
	campaign._load_level(5, {"crew": [{"profile": 1}]})
	await scene_changed
	var stage = current_scene
	var actor = stage.player
	var arena = stage.get_node("PlazaDelDiscurso")
	var checkpoint = stage.get_node("CheckpointArena/SpawnPoint")
	await create_timer(1.8).timeout
	actor.global_position = arena.global_position + Vector2(-98, 420)
	actor.velocity = Vector2.ZERO
	arena._enter()
	var intro_active: bool = arena.entered and not arena.combat_ready
	var prior := str(stage.get_path_to(actor.respawn_point))
	actor.resume_at_checkpoint(actor.health)
	await physics_frame
	var inside: bool = actor.global_position.x >= checkpoint.global_position.x - 16.0
	print("CARIBE_INTRO_REAPARICION ", intro_active and inside, " punto=", prior, " x=", actor.global_position.x)
	quit(int(not (intro_active and inside)))