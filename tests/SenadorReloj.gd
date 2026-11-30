extends Node

var failed := false

func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	failed = failed or not condition

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	Campaign.save_path = "res://.prototype-verification/senador-%d.cfg" % Time.get_ticks_usec()
	Campaign.load_progress()
	var stage = preload("res://scenes/Level3.tscn").instantiate()
	add_child(stage)
	var boss = stage.finish_enemy
	stage.player.global_position = boss.global_position + Vector2(-183, 23)
	stage.get_node("LevelCamera")._snap_to_target()
	await get_tree().create_timer(0.17).timeout
	check(boss.art.sprite_frames.resource_path.ends_with("SenadorReloj.tres"), "Atlas integrado en Los Faroles")
	check(boss.art.animation == &"intro", "Entrada cinematográfica")
	await get_tree().create_timer(1.0).timeout
	boss.set_physics_process(false)
	for i in range(1,4):
		boss.restore_health([30,18,8][i-1])
		boss._physics_process(0.0)
		boss.strikes.assign(boss._pattern())
		check(boss.phase == i and boss.strikes[0] == i + 5, "Patrón exclusivo F%d" % i)
		boss._warn_next_strike()
		check(boss.warning.visible and boss.art.is_playing(), "Aviso y animación F%d" % i)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://.prototype-verification/senador-f%d.png" % i)
		boss._execute_strike()
		boss._clear_warning()
	boss.attack = boss.Attack.RECOVERY
	boss.take_projectile_hit(1)
	check(boss.hit_points == 8 - 1 - 2 - boss.recovery_bonus, "Daño adicional con el reloj expuesto")
	boss.take_projectile_hit(99)
	check(boss.art.animation == &"death", "Secuencia de derrota")
	await get_tree().create_timer(1.8).timeout
	check(stage.completed and stage.boss_reward == 7500 and Campaign.total_points >= 7500, "Victoria y economía")
	get_tree().quit(int(failed))
