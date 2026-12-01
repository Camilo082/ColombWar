extends SceneTree

const AIM := [Vector2.UP, Vector2.DOWN, Vector2(1,-1), Vector2(-1,-1), Vector2(1,1), Vector2(-1,1)]
const WEAPONS := [0, 1, 2, 3, 8, 9, 15, 16, 17, 18]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, name: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", name)

func run() -> void:
	var campaign := root.get_node("Campaign")
	for id: int in [0, 1, 2, 4, 5]:
		var roster: Array[int] = [id, 5 if id != 5 else 4]
		campaign.duel_devices.assign([-1,-1])
		campaign.start_duel(roster, 120)
		await scene_changed
		var player = current_scene.crew[0]
		player.controls.remote = true
		player.set_physics_process(false)
		player.hybrid.mode = 1
		var bridge = player.get_node("R8VisualBridge")
		for index: int in WEAPONS:
			player.hybrid.set_principal(index)
			for dir: Vector2 in AIM:
				player.position = Vector2(620, 255)
				player.velocity = Vector2(100, -140 if dir.y < 0.0 else 130)
				player.facing = -1.0 if dir.x < 0.0 else 1.0
				player.sprite.flip_h = player.facing < 0.0
				player.controls.receive(dir.x, dir.y, 2, 2)
				player.controls.sample()
				player.hybrid.cooldown = 0.0
				player.hybrid_shot_left = 0.0
				player.hybrid.magazines[1] = 50
				var prev: Array = player.get_parent().get_children()
				player._try_hybrid_fire()
				var tag := "%d/%d/%s" % [id, index, dir]
				check(player.sprite.animation == &"r_air_shoot", tag + " clip")
				check(bridge.using_modular_pose(), tag + " modular")
				var data: Dictionary = player.hybrid.spec(1)
				var weapon: Dictionary = bridge.art.catalog.weapons[data.get("art", "rifle_dorado")]
				var tip: Vector2 = bridge.art.weapon_point(data.get("barrel", Vector2(350, 45)))
				var grip: Vector2 = bridge.art.weapon_point(Vector2(weapon.grip[0], weapon.grip[1]))
				var heading := (tip - grip).normalized()
				check(heading.dot(dir.normalized()) > 0.90, tag + " aligns with aim")
				var spawned := 0
				for node in player.get_parent().get_children():
					if node in prev or node.scene_file_path != "res://scenes/Projectile.tscn":
						continue
					spawned += 1
					check(node.global_position.is_equal_approx(tip), tag + " projectile from muzzle")
					node.queue_free()
				check(spawned == data.get("spread", [0.0]).size(), tag + " projectile count")
				check(is_equal_approx(player.velocity.x, 100.0) and absf(player.velocity.y) >= 130.0, tag + " retains motion")
		for face: bool in [false, true]:
			player.sprite.flip_h = face
			player.shot_direction = Vector2.LEFT if face else Vector2.RIGHT
			player.sprite.play(&"r_air_shoot")
			player.sprite.set_frame_and_progress(0, 0.0)
			bridge.sync_pose()
			var first_tip: Vector2 = bridge.art.weapon_point(Vector2(350,45))
			player.sprite.set_frame_and_progress(1, 0.0)
			bridge.sync_pose()
			var second_tip: Vector2 = bridge.art.weapon_point(Vector2(350,45))
			check(first_tip.distance_to(second_tip) > 1.0, "%d horizontal aerial firing frame differs (%s)" % [id, face])
	print("R121_ARMAS_LARGAS ", failures)
	quit(int(failures != 0))
