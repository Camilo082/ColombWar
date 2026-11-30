extends Node

const STAGE := preload("res://scenes/Level5.tscn")
const ROUND := preload("res://scenes/Projectile.tscn")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	for heading in [-1, 1]:
		await check_port(heading)
	print("PUERTO_8D ", failures)
	get_tree().quit(failures)


func check_port(heading: int) -> void:
	var stage = STAGE.instantiate()
	add_child(stage)
	var player = stage.player
	player.set_physics_process(false)
	var actor = stage.get_node("Amarrador")
	var worker = stage.get_node("Redera")
	var art: AnimatedSprite2D = actor.animated
	if heading < 0:
		check_atlas(actor, art)
		check_atlas(worker, worker.animation)
		var phases := {}
		var faces := {}
		for tick in 300:
			await get_tree().physics_frame
			phases[worker.animation.animation] = true
			faces[worker.animation.flip_h] = true
			if faces.size() == 2:
				break
		check(phases.has(&"idle") and phases.has(&"walk") and faces.size() == 2,
			"Patrulla civil incompleta: %s, %s, posición %s" % [phases, faces, worker.global_position])
		check(worker.collision_layer == 0 and not worker.is_in_group(&"aim_targets"), "El civil debe ser neutral")
		check(worker.foot_support == stage.get_node("Puerto") and absf(worker.global_position.y - 420.0) < 0.5,
			"La Redera perdió apoyo en el muelle")
		player.global_position = worker.global_position + Vector2(65, 0)
		stage.get_node("LevelCamera")._snap_to_target()
		await capture("redera", heading)

	player.global_position = actor.global_position + Vector2(heading * 78, 0)
	stage.get_node("LevelCamera")._snap_to_target()
	var health: int = player.health
	var hp: int = actor.hit_points
	var warning := 0
	var struck := false
	var recovered := false
	for tick in 250:
		await get_tree().physics_frame
		if art.animation == &"windup":
			warning += 1
			if warning == 7:
				check(player.health == health and art.flip_h == (heading < 0), "Aviso invertido o dañino")
				check(actor.blocks_projectile(actor.global_position + Vector2(heading * 60, 0))
					and not actor.blocks_projectile(actor.global_position - Vector2(heading * 60, 0)),
					"El escudo debe cubrir solo el frente")
				var blocked := fire(stage, actor, heading)
				for frame in 8:
					await get_tree().physics_frame
				check(not is_instance_valid(blocked) and actor.hit_points == hp, "El proyectil atravesó el escudo")
				await capture("aviso", heading)
				if heading < 0:
					player.global_position = actor.global_position + Vector2(-63, 0)
		elif art.animation == &"strike" and not struck:
			struck = true
			check(art.flip_h == (heading < 0) and player.health == health - int(heading > 0),
				"Alcance o sentido incorrecto de la palanca")
			check(is_instance_valid(actor.foot_support) and absf(actor.global_position.y - 420.0) < 0.5,
				"El Amarrador perdió apoyo durante el golpe")
			await capture("golpe", heading)
		elif art.animation == &"recover" and struck:
			recovered = true
			await capture("recuperacion", heading)
			var opened := fire(stage, actor, heading)
			for frame in 8:
				await get_tree().physics_frame
			check(not is_instance_valid(opened) and actor.hit_points == hp - 2 and art.animation == &"hit",
				"El proyectil debe aprovechar la apertura")
			actor.take_projectile_hit(99)
			await get_tree().create_timer(0.2).timeout
			check(art.animation == &"die" and art.frame > 0 and actor.collision_layer == 0,
				"Caída o colisión incorrecta")
			await capture("derrota", heading)
			await get_tree().create_timer(0.45).timeout
			check(not is_instance_valid(actor), "El Amarrador derrotado sigue activo")
			break
	check(warning >= 16 and struck and recovered, "Patrón portuario incompleto")
	stage.queue_free()
	await get_tree().process_frame


func fire(stage: Node, actor: Node2D, heading: int) -> Node2D:
	var bullet = ROUND.instantiate()
	bullet.direction = -heading
	bullet.excluded.append(stage.player.get_rid())
	stage.add_child(bullet)
	bullet.global_position = actor.global_position + Vector2(heading * 54, -12)
	return bullet


func check_atlas(actor: Node2D, art: AnimatedSprite2D) -> void:
	for clip in art.sprite_frames.get_animation_names():
		for frame in art.sprite_frames.get_frame_count(clip):
			var pixels := art.sprite_frames.get_frame_texture(clip, frame).get_image()
			var bounds := pixels.get_used_rect()
			check(bounds.position.x > 0 and bounds.position.y > 0 and bounds.end.x < pixels.get_width()
				and bounds.end.y < pixels.get_height(), "Recorte en %s/%s" % [actor.name, clip])
			check(absf(art.position.y + bounds.end.y - pixels.get_height() * 0.5 - actor._foot_offset()) <= 1,
				"Pivote desalineado en %s/%s" % [actor.name, clip])
			var fringe := false
			for y in range(bounds.position.y, bounds.end.y):
				for x in range(bounds.position.x, bounds.end.x):
					var c := pixels.get_pixel(x, y)
					fringe = fringe or (c.a > 0 and c.r > 0.6 and c.b > 0.56 and c.g < 0.3)
			check(not fringe, "Fondo residual en %s/%s" % [actor.name, clip])


func capture(pose: String, heading: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"res://.prototype-verification/renovacion-10/8d-%s-%d.png" % [pose, heading])
