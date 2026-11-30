extends Node

func _ready() -> void:
	record.call_deferred()


func record() -> void:
	var tree := get_tree()
	tree.current_scene = null
	Campaign.duel_stage = 2
	Campaign.start_duel([4, 5, 0, 1], 60)
	await tree.scene_changed
	var arena = tree.current_scene
	for member in arena.crew:
		member.controls.remote = true
	for tick in 420:
		await tree.physics_frame
		for slot in arena.crew.size():
			var member = arena.crew[slot]
			var rival = arena.crew[(slot ^ 2) if tick < 230 else (slot + 1) % arena.crew.size()]
			var gap: float = rival.position.x - member.position.x
			var direction := signf(gap) if absf(gap) > 36.0 else 0.0
			var buttons := 0
			if tick % 51 == (slot * 11) % 51:
				buttons |= 1
			if tick % 58 == slot * 7:
				buttons |= 2
			if tick > 135 and tick % 43 == slot * 5:
				buttons |= 16
			if tick % 156 == slot * 28:
				buttons |= 4
			if tick % 120 in range(62 + slot * 5, 74 + slot * 5):
				buttons |= 64
			if tick % 112 == 50 + slot * 8:
				buttons |= 128
			member.controls.receive(direction, 1.0 if buttons & 64 else 0.0, buttons, buttons)
		if tick in [84, 118, 154, 172]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("FERIA_CAPTURAS").path_join("lucha-%d.png" % tick) if OS.has_environment("FERIA_CAPTURAS") else "res://Entrega_Nocturna/lucha-%d.png" % tick)
		if not is_instance_valid(arena) or arena.state >= arena.State.KNOCKOUT:
			break
	await tree.create_timer(0.7).timeout
	print("CAPTURA_HITO 0")
	tree.quit()

