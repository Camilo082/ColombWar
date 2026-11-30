extends Node

const ROUND := preload("res://scripts/EnemyProjectile.gd")
var failures := 0

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	for entry in [["Main","CongressGuard",1,-1], ["Level2","ShooterA",2,-1],
			["Main","CongressGuard",1,1], ["Level2","ShooterA",2,1]]:
		var heading: int = entry[3]
		var stage = load("res://scenes/%s.tscn" % entry[0]).instantiate()
		add_child(stage)
		var actor = stage.get_node(entry[1])
		var player = stage.player
		player.global_position = actor.global_position + Vector2(heading * 110, 0)
		player.set_physics_process(false)
		stage.get_node("LevelCamera")._snap_to_target()
		var seen := {}
		var warning := 0
		var captures := 0
		for tick in 360:
			await get_tree().physics_frame
			if actor.aim_cue.visible:
				warning += 1
			for node in stage.get_children():
				if node is ROUND and node.shooter_rid == actor.get_rid() and not seen.has(node.get_instance_id()):
					seen[node.get_instance_id()] = true
					check(warning >= 10, "Disparo sin aviso")
					check(node.direction == heading and actor.animated.animation == &"shoot"
						and actor.animated.frame == 3, "Disparo desincronizado")
					var tip := Vector2((45.0 if entry[2] == 1 else 35.0) * heading, -15.0)
					var offset: Vector2 = node.global_position - actor.global_position - tip
					check(offset.length() <= ROUND.SPEED / Engine.physics_ticks_per_second + 0.1,
						"El proyectil no salió de la boca del arma")
					if captures == 0 and DisplayServer.get_name() != "headless":
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(
							"res://.prototype-verification/renovacion-10/8a-%s-%d.png" % [entry[1], heading])
						captures += 1
					if entry[2] == 2 and seen.size() == 1:
						var original_position: Vector2 = player.global_position
						player.global_position = actor.global_position - Vector2(heading * 110, 0)
						actor.reaction_left = 0.08
						for frame in 3:
							await get_tree().physics_frame
						await get_tree().process_frame
						check(actor.sprite.flip_h != (heading < 0), "El cruce no cambió el blanco del Revisor")
						check(actor.animated.animation == &"shoot" and actor.animated.flip_h == (heading < 0),
							"El Revisor invirtió la animación de un disparo en curso")
						player.global_position = original_position
					warning = 0
			if actor.exposed_left > 0:
				check(seen.size() == entry[2], "Cantidad de disparos incorrecta")
				var hp: int = actor.hit_points
				actor.take_projectile_hit(1)
				check(actor.hit_points == hp - 2, "Fallo de vulnerabilidad")
				break
		check(seen.size() == entry[2], "%s no ejecutó el patrón" % entry[1])
		stage.queue_free()
		await get_tree().process_frame
	print("PATRONES_C3 ", failures)
	get_tree().quit(failures)
