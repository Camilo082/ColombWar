extends Node

const STAGE := preload("res://scenes/Level2.tscn")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	for heading in [-1, 1]:
		await check_encounter(heading)
	print("GUARDAGUJAS_8B ", failures)
	get_tree().quit(failures)


func check_encounter(heading: int) -> void:
	var stage = STAGE.instantiate()
	add_child(stage)
	var actor = stage.get_node("PatrolB")
	if actor.get_script().resource_path != "res://scripts/Guardagujas.gd":
		check(false, "El Guardagujas falta en Plaza y Estación")
		stage.queue_free()
		return
	var art: AnimatedSprite2D = actor.get_node("AnimatedSprite2D")
	check(art.animation == &"idle" and art.is_playing(), "Reposo ausente al entrar al nivel")
	var defeats := [0]
	actor.defeated.connect(func() -> void: defeats[0] += 1)
	var player = stage.player
	player.set_physics_process(false)
	player.global_position = actor.global_position + Vector2(heading * 105, 0)
	stage.get_node("LevelCamera")._snap_to_target()

	for clip in art.sprite_frames.get_animation_names():
		for frame in art.sprite_frames.get_frame_count(clip):
			var texture := art.sprite_frames.get_frame_texture(clip, frame)
			var bounds := texture.get_image().get_used_rect()
			check(bounds.position.x > 0 and bounds.end.x < texture.get_width()
				and bounds.position.y > 0 and bounds.end.y < texture.get_height(), "Fotograma recortado")
			check(absf(art.position.y + bounds.end.y - texture.get_height() / 2.0 - actor._foot_offset()) <= 1,
				"Fotograma sin apoyo en el piso")

	var starting_x: float = actor.global_position.x
	var initial_health: int = player.health
	var warning_frames := 0
	var walked := false
	var warning_x := 0.0
	var struck := false
	var recovered := false
	for tick in 240:
		await get_tree().physics_frame
		check(absf(actor.global_position.y + actor._foot_offset() - 444.0) < 0.5, "Colisión fuera del piso")
		if not walked and art.animation == &"walk":
			walked = absf(actor.global_position.x - starting_x) > 0.05
			await capture("marcha", heading)
		if art.animation == &"windup":
			warning_frames += 1
			check(player.health == initial_health and art.flip_h == (heading < 0), "El aviso causó daño o se invirtió")
			if warning_frames == 1:
				warning_x = actor.global_position.x
				await capture("aviso", heading)
				if heading < 0:
					player.global_position = actor.global_position + Vector2(58 * heading, 0)
		elif art.animation == &"strike" and not struck:
			struck = true
			check(art.flip_h == (heading < 0), "Golpe en sentido incorrecto")
			check(absf(actor.global_position.x - warning_x) < 0.05, "El ataque desplazó la colisión")
			check(player.health == initial_health - int(heading > 0), "El alcance no coincide con el golpe")
			await capture("golpe", heading)
		elif art.animation == &"recover":
			recovered = true
			await capture("recuperacion", heading)
			var hp: int = actor.hit_points
			actor.take_projectile_hit(1)
			check(art.animation == &"hit" and actor.hit_points == hp - 2, "Falta el daño adicional en recuperación")
			await capture("dano", heading)
			actor.take_projectile_hit(100)
			check(art.animation == &"die" and not actor.is_in_group(&"aim_targets"), "Derrota desincronizada")
			await get_tree().create_timer(0.20).timeout
			check(art.frame >= 1 and actor.collision_layer == 0, "La caída no avanzó o retuvo la colisión")
			await capture("derrota", heading)
			await get_tree().create_timer(0.5).timeout
			check(not is_instance_valid(actor) and defeats[0] == 1, "La derrota no retiró al actor una sola vez")
			break
	check(walked and warning_frames >= 15
		and struck and recovered, "No se completó el patrón del Guardagujas")
	stage.queue_free()
	await get_tree().process_frame


func capture(pose: String, heading: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"res://.prototype-verification/renovacion-10/8b-%s-%s.png" % [pose, "izq" if heading < 0 else "der"])
