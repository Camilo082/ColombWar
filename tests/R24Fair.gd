extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r24-fair-%d.cfg" % OS.get_process_id()
	for level in range(1, 8):
		campaign._load_level(level, {"crew": [{"profile": 0}, {"profile": 4}]})
		await scene_changed
		await create_timer(0.5).timeout
		var stage = current_scene
		assert(stage.level_number == level and stage.crew.size() == 2)
		var checked := 0
		for actor in get_nodes_in_group(&"aim_targets"):
			if actor.has_method("show_attack") and actor.get("sprite") is Sprite2D:
				var sprite: Sprite2D = actor.sprite
				if not sprite.visible:
					checked += 1
					continue
				var texture := sprite.texture
				assert(texture != null)
				if texture is AtlasTexture:
					texture = texture.atlas
				assert(texture.resource_path != "res://assets/enemy/enemy.png")
				checked += 1
		print("R24 LEVEL ", level, " ENEMY_VISUALS ", checked)
	print("R24_FAIR OK")
	quit()
