extends Node
var failed := false

func check(condition: bool, what: String) -> void:
	print(("PASS " if condition else "FAIL ") + what)
	failed = failed or not condition

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	Campaign.save_path = "res://.prototype-verification/edition4/capataz-%d.cfg" % Time.get_ticks_usec()
	Campaign.load_progress()
	var stage = preload("res://scenes/Level2.tscn").instantiate()
	add_child(stage)
	var boss = stage.finish_enemy
	var hero = stage.player
	hero.global_position = boss.global_position + Vector2(-160,21)
	stage.get_node("LevelCamera")._snap_to_target()
	await get_tree().create_timer(1.2).timeout
	boss.set_physics_process(false)
	hero.set_physics_process(false)
	boss.strikes.assign([boss.Strike.RUPTURE])
	boss._warn_next_strike()
	check(boss.mark.visible and is_equal_approx(boss.target_x,hero.global_position.x),"Aviso en el suelo")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/edition4/capataz.png")
	hero.position.y -= 70
	var before: int = hero.health
	boss._execute_strike()
	check(hero.health == before and not boss.mark.visible,"Salto evita compactación")
	hero.global_position = Vector2(boss.target_x,boss.global_position.y+21)
	hero.damage_cooldown = 0.0
	boss._perform_strike(boss.Strike.RUPTURE)
	check(hero.health < before,"Impacto dentro de la franja")
	boss.take_projectile_hit(12)
	check(boss.phase == 2,"Segunda fase")
	boss.take_projectile_hit(99)
	await get_tree().create_timer(0.8).timeout
	check(stage.completed and stage.boss_reward == 2500,"Victoria y premio de minijefe")
	stage.queue_free()
	await get_tree().process_frame
	print("CAPATAZ ",int(failed))
	get_tree().quit(int(failed))
