extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var failed := 0
	for entry in [["Main", "CongressGuard"], ["Level2", "ShooterA"], ["Level3", "Silletera"], ["Level4", "Pregonero"]]:
		var stage = load("res://scenes/%s.tscn" % entry[0]).instantiate()
		add_child(stage)
		var actor = stage.get_node(entry[1])
		stage.player.global_position = actor.global_position + Vector2(-110, 0)
		stage.get_node("LevelCamera")._snap_to_target()
		await get_tree().create_timer(0.4).timeout
		var art: AnimatedSprite2D = actor.get_node("AnimatedSprite2D")
		var toe: float = actor._foot_offset()
		for clip in art.sprite_frames.get_animation_names():
			for i in art.sprite_frames.get_frame_count(clip):
				var frame := art.sprite_frames.get_frame_texture(clip, i)
				var rect := frame.get_image().get_used_rect()
				if rect.size.x == 0 or rect.position.x == 0 or rect.end.x >= frame.get_width():
					push_error("%s %s %d recorte" % [entry[1], clip, i])
					failed += 1
				if clip == &"walk" and absf(art.position.y + (rect.end.y - frame.get_height()/2.0) * art.scale.y - toe) > 1.5:
					push_error("%s apoyo" % entry[1])
					failed += 1
		if actor.has_method("take_projectile_hit"):
			actor.take_projectile_hit(1)
			if art.animation != &"hit": failed += 1
		elif not is_instance_valid(actor.foot_support) or actor.is_in_group("aim_targets"):
			failed += 1
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://.prototype-verification/c2-%s.png" % entry[1])
		if actor.has_method("take_projectile_hit"):
			actor.take_projectile_hit(100)
			await get_tree().create_timer(0.8).timeout
			if is_instance_valid(actor): failed += 1
		stage.queue_free()
		await get_tree().process_frame
	print("ARQUETIPOS_C2 ", failed)
	get_tree().quit(failed)
