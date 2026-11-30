extends Node

const ENEMY := preload("res://scripts/Enemy.gd")
const STAGE := preload("res://scenes/Level3.tscn")
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	Campaign.save_path = "user://medayork-test-%d.cfg" % Time.get_ticks_usec()
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	for name in ["BarrioPaisa", "Comuna13", "Metro", "Metrocable", "MedayorkNocturno"]:
		check(stage.has_node("CampaignArt/" + name), "Falta la zona " + name)
	verify_surfaces(stage)
	var stops := [540, 2780, 4635, 6290, 7600, 8490]
	var player = stage.player
	var boss = stage.finish_enemy
	var record := 0.0
	var last_advance := 0
	var jump_at := -30
	var saw_warning := false
	var saw_train := false
	var saw_rain := false
	var train := stage.get_node("CampaignArt/Metro/PassingTrain") as Node2D
	var rain := stage.get_node("Weather/Rain") as Node2D
	for tick in 6600:
		await get_tree().physics_frame
		if stage.completed or stage.lives == 0:
			break
		if player.position.x > record + 6:
			record = player.position.x
			last_advance = tick
		if player.position.x >= 3740 and player.position.x < 5530:
			saw_train = saw_train or train.modulate.a > 0.4
		if player.position.x > 7400:
			saw_rain = saw_rain or rain.visible
		var advance := 1
		var jump := tick - last_advance > 18
		if is_instance_valid(boss) and stage.arena_reached and not boss.dying:
			var gap: float = boss.position.x - player.position.x
			advance = int(signf(gap)) if absf(gap) > 180 or player.facing != signf(gap) else 0
			saw_warning = saw_warning or boss.warning.visible
			jump = boss.warning.visible and tick % 60 < 25
		hold(&"move_left", advance < 0)
		hold(&"move_right", advance > 0)
		hold(&"shoot", tick % 11 != 10)
		hold(&"grenade", stage.arena_reached and tick % 36 == 0)
		if jump and player.is_on_floor() and tick - jump_at > 43:
			jump_at = tick
		hold(&"jump", tick - jump_at < 28)
		if not stops.is_empty() and player.position.x >= stops.front():
			var x: int = stops.pop_front()
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(
					"res://.prototype-verification/renovacion-10/10-%d.png" % x)
	for action in [&"move_left", &"move_right", &"shoot", &"jump", &"grenade"]:
		Input.action_release(action)
	check(saw_train and saw_rain, "Falta un evento ambiental durante el recorrido")
	check(stops.is_empty(), "El recorrido no cruzó las cinco zonas")
	check(stage.enemies_defeated >= 5 and saw_warning, "El combate del recorrido no se ejecutó")
	check(stage.completed and stage.boss_reward == 7500, "Falta victoria y premio")
	var summary := [snappedf(stage.mission_time, 0.01), record, stage.enemies_defeated, stage.lives, saw_warning, player.respawn_point.get_parent().name]
	stage.queue_free()
	await get_tree().process_frame
	await verify_cable()
	print("MEDAYORK ", failures, " tiempo=%s x=%s bajas=%s vidas=%s aviso=%s control=%s" % summary)
	get_tree().quit(failures)


func verify_surfaces(stage: Node2D) -> void:
	var space := stage.get_world_2d().direct_space_state
	for seam in [2080, 3740, 5530, 7100]:
		for offset in [-2, 0, 2]:
			var x: int = seam + offset
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(
				Vector2(x, 442), Vector2(x, 448), 1))
			check(not hit.is_empty() and is_equal_approx(hit.position.y, 444.0),
				"Piso discontinuo en x=%d" % x)
	for actor in stage.get_children():
		if not actor is ENEMY or actor.name in [&"Boss", &"NightLookout"]:
			continue
		var foot: Vector2 = actor.position + Vector2.DOWN * actor._foot_offset()
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(
			foot - Vector2(0, 10), foot + Vector2(0, 10), 1, [actor.get_rid()]))
		check(not hit.is_empty(), "Enemigo sin apoyo: " + str(actor.name))
	for name in ["Silletera", "CronistaComuna", "CronistaTerminal"]:
		var civil := stage.get_node(name)
		check(not civil.is_in_group("aim_targets") and civil.get_node("AnimatedSprite2D").is_playing(),
			"NPC sin animación o confundido con enemigo: " + name)


func verify_cable() -> void:
	get_tree().paused = false
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	var player = stage.player
	var lift = stage.get_node("RooftopCargo")
	player.position = Vector2(6260, 420)
	for tick in 4:
		await get_tree().physics_frame
	hold(&"jump", true)
	for tick in 31:
		await get_tree().physics_frame
	hold(&"jump", false)
	var start_x: float = player.position.x
	var before: int = stage.medals_collected
	var boarded := false
	for tick in 240:
		await get_tree().physics_frame
		boarded = boarded or (player.is_on_floor() and player.position.x > start_x + 180)
		if lift.position.x >= 6512.0:
			break
	check(boarded, "La cabina no transportó al jugador")
	hold(&"jump", true)
	hold(&"move_right", true)
	for tick in 24:
		await get_tree().physics_frame
	hold(&"jump", false)
	hold(&"move_right", false)
	for tick in 60:
		await get_tree().physics_frame
	check(stage.medals_collected == before + 1 and not stage.has_node("MedallaCabina"),
		"El desembarco no alcanzó la medalla de la cabina")
	stage.queue_free()
	await get_tree().process_frame

func hold(action: StringName, pressed: bool) -> void:
	if pressed == Input.is_action_pressed(action):
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
