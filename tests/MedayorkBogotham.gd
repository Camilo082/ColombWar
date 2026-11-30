extends Node

const ENEMY := preload("res://scripts/Enemy.gd")
const ROUND := preload("res://scripts/EnemyProjectile.gd")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	for heading in [-1, 1]:
		await check_encounter(3, "PatrolA", "Silletera", heading)
		await check_encounter(4, "GuardMaintenance", "Pregonero", heading)
	print("ENCUENTROS_8C ", failures)
	get_tree().quit(failures)


func check_encounter(level: int, slot: String, civil: String, heading: int) -> void:
	var stage = load("res://scenes/Level%d.tscn" % level).instantiate()
	add_child(stage)
	var actor = stage.get_node(slot)
	var art: AnimatedSprite2D = actor.get_node("AnimatedSprite2D")
	check(not stage.get_node(civil).is_in_group(&"aim_targets"), "El civil debe seguir siendo neutral")
	if heading < 0:
		check_atlas(art, actor._foot_offset())
	var player = stage.player
	player.set_physics_process(false)
	player.global_position = actor.global_position + Vector2(heading * (110 if level == 3 else 105), 0)
	stage.get_node("LevelCamera")._snap_to_target()
	var initial_health: int = player.health
	var warning := 0
	var released := false
	var origin_x := 0.0
	var recovered := false
	for tick in 360:
		await get_tree().physics_frame
		var in_warning: bool = actor.charge_state == ENEMY.Charge.WINDUP if level == 3 else actor.aim_cue.visible
		if in_warning:
			warning += 1
			if warning == 8:
				check(player.health == initial_health, "Daño durante la preparación")
				check(art.flip_h == (heading < 0), "Preparación orientada al lado incorrecto")
				await capture(level, heading, "aviso")
				if level == 3 and heading > 0:
					player.global_position = actor.global_position + Vector2(60, 0)
		if not released and level == 3 and actor.charge_state == ENEMY.Charge.RUSH:
			released = true
			origin_x = actor.global_position.x
			check(art.animation == &"strike" and art.flip_h == (heading < 0), "Embestida fuera de fase")
			await capture(level, heading, "ataque")
		if not released and level == 4:
			for node in stage.get_children():
				if node is ROUND and node.shooter_rid == actor.get_rid():
					released = true
					origin_x = actor.global_position.x
					var muzzle := Vector2(33 * heading, -17)
					check(node.direction == heading and node.slope == 0.0, "Pulso fuera del eje")
					check((node.global_position - actor.global_position - muzzle).length() < 6.0
						and art.animation == &"shoot" and art.frame == 3, "Pulso fuera del farol")
					await capture(level, heading, "ataque")
					break
		if art.animation == &"recover" and released:
			check((actor.global_position.x - origin_x) * heading * (1 if level == 3 else -1) > 3.0,
				"Falta el desplazamiento del patrón")
			check(is_equal_approx(actor.global_position.y + actor._foot_offset(), 444.0), "Pies fuera del piso")
			if level == 3:
				check(player.health == initial_health - int(heading > 0),
					"Alcance incorrecto de la embestida: lado %d, salud %d/%d, contacto %s, x %.1f → %.1f, jugador %.1f" %
					[heading, player.health, initial_health, actor.rush_spent, origin_x, actor.global_position.x, player.global_position.x])
			await capture(level, heading, "recuperacion")
			var hp: int = actor.hit_points
			actor.take_projectile_hit(1)
			check(actor.hit_points == hp - 2 and art.animation == &"hit", "Recuperación sin vulnerabilidad")
			actor.take_projectile_hit(99)
			await get_tree().create_timer(0.2).timeout
			check(art.animation == &"die" and art.frame > 0 and actor.collision_layer == 0, "Caída o colisión incorrectas")
			await capture(level, heading, "derrota")
			await get_tree().create_timer(0.45).timeout
			check(not is_instance_valid(actor), "El enemigo derrotado sigue activo")
			recovered = true
			break
	check(warning >= 15 and released and recovered, "Patrón incompleto en nivel %d lado %d: aviso %d, ataque %s, recuperación %s" %
		[level, heading, warning, released, recovered])
	stage.queue_free()
	await get_tree().process_frame


func check_atlas(art: AnimatedSprite2D, foot_offset: float) -> void:
	for clip in art.sprite_frames.get_animation_names():
		for frame in art.sprite_frames.get_frame_count(clip):
			var tex := art.sprite_frames.get_frame_texture(clip, frame)
			var pixels := tex.get_image()
			var bounds := pixels.get_used_rect()
			check(bounds.position.x > 0 and bounds.position.y > 0 and bounds.end.x < tex.get_width()
				and bounds.end.y < tex.get_height(), "Recorte en %s/%d" % [clip, frame])
			check(absf(art.position.y + bounds.end.y - tex.get_height() * 0.5 - foot_offset) <= 1,
				"Pivote desalineado en %s/%d" % [clip, frame])
			var fringe := false
			for y in range(bounds.position.y, bounds.end.y):
				for x in range(bounds.position.x, bounds.end.x):
					var c := pixels.get_pixel(x, y)
					if c.a > 0 and c.r > 0.6 and c.b > 0.56 and c.g < 0.3:
						fringe = true
			check(not fringe and pixels.get_pixel(0, 0).a == 0.0, "Fondo residual en %s" % clip)


func capture(level: int, heading: int, pose: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"res://.prototype-verification/renovacion-10/8c-%d-%d-%s.png" % [level, heading, pose])
