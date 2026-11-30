extends Node

const STAGE := preload("res://scenes/Level5.tscn")
const ENEMY := preload("res://scripts/Enemy.gd")
const CATALOG := preload("res://scripts/WeaponCatalog.gd")
const GATES := ["RejaAtrio", "RejaMercado", "RejaMuelle", "RejaEscollera"]
const OUTPUT := "res://.prototype-verification/renovacion-10/"
const ACTIONS := [&"move_left", &"move_right", &"shoot", &"jump", &"grenade"]
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	Campaign.save_path = "user://caribe-integral-%d.cfg" % Time.get_ticks_usec()
	Campaign.campaign_cleared = false
	Campaign.achievements.erase("Megáfono Supremo")
	Campaign.plaza_intro_seen = false
	check(not Campaign.weapon_available(CATALOG.ENERGY), "Cañón disponible antes de la victoria")
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	verify_start(stage)
	var plaza = stage.get_node("PlazaDelDiscurso")
	var player = stage.player
	var boss = stage.finish_enemy
	var stops := [655, 2530, 4590, 6370, 8520, 10940, 13310, 15600]
	var record := 0.0
	var last_advance := 0
	var jump_at := -40
	var warnings := 0
	var openings := 0
	var cinematic := false
	var victory_cut := false
	for tick in 60 * 230:
		await get_tree().physics_frame
		if stage.completed or stage.lives == 0:
			break
		if player.position.x > record + 6:
			record = player.position.x
			last_advance = tick
		var advance := 1
		var jump := tick - last_advance > 22
		var grenade := false
		var target := gate_target(stage, player)
		if plaza.entered:
			advance = 0
			jump = false
			if not cinematic and not plaza.combat_ready:
				cinematic = true
				await capture("12-13-entrada")
			if plaza.combat_ready and is_instance_valid(boss):
				var gap: float = boss.position.x - player.position.x
				var heading := int(signf(gap))
				advance = heading if absf(gap) > 185.0 or player.facing != heading else 0
				if boss.attack == boss.Attack.WARNING:
					var flag: int = 1 << (boss.phase - 1)
					if (warnings & flag) == 0:
						await capture("12-13-fase-%d" % boss.phase)
					warnings |= flag
					var floor_hazard: bool = Array(boss.danger_columns).any(
						func(x: float) -> bool: return absf(x - player.position.x) < boss.marker_radius + 6)
					jump = (floor_hazard or boss.shot_guide.visible) and boss.attack_timer < 0.30
					if floor_hazard and boss.attack_timer > 0.26:
						advance = heading
				if boss.attack == boss.Attack.RECOVERY:
					openings |= 1 << (boss.phase - 1)
					grenade = tick % 61 == 0 and absf(gap) < 227
				if boss.dying and not victory_cut:
					victory_cut = true
					advance = 0
					await capture("12-13-victoria")
		elif target != null:
			var difference: Vector2 = target.position - player.position
			var direction := int(signf(difference.x))
			advance = direction if absf(difference.x) > (28.0 if difference.y > 29.0 else 116.0) or player.facing != direction else 0
			jump = difference.y < -45.0 or (difference.y < 26.0 and advance != 0 and tick - last_advance > 22)
		hold(&"move_left", advance < 0)
		hold(&"move_right", advance > 0)
		hold(&"shoot", (plaza.combat_ready or not plaza.entered) and tick % 9 != 8)
		hold(&"grenade", grenade)
		if jump and player.is_on_floor() and tick - jump_at > 44:
			jump_at = tick
		hold(&"jump", tick - jump_at < (28 if plaza.entered else 5))
		if not stops.is_empty() and player.position.x >= stops.front():
			var x: int = stops.pop_front()
			await capture("12-%d" % x)
			print("x=", x, " t=", snappedf(stage.mission_time, 0.1), " bajas=", stage.enemies_defeated)
		if tick % 900 == 0:
			print("Posición ", player.position.round(), " guardia ", target.name if target != null else "-",
				" jefe ", boss.hit_points if is_instance_valid(boss) else 0, " vidas ", stage.lives)
	for action in ACTIONS:
		Input.action_release(action)
	check(stops.is_empty() and cinematic and victory_cut and warnings == 7 and openings == 7,
		"Falta un tramo, fase, exposición o escena")
	check(GATES.all(func(gate: String) -> bool: return not stage.has_node(gate)), "Quedó una reja cerrada")
	check(stage.completed and stage.boss_reward == 15000 and Campaign.weapon_available(CATALOG.ENERGY),
		"Falta la victoria, recompensa o desbloqueo")
	check(Campaign.unlocked_level == 6 and stage.level_goal.next_stage_available and Campaign.level_entries.has(6),
		"La victoria no habilitó el Reino del Café")
	check(stage.mission_time >= 60.0 and stage.enemies_defeated >= 18, "Ruta demasiado corta o con pocas bajas")
	print("CARIBE_INTEGRAL ", failures, " t=", snappedf(stage.mission_time, 0.01), " x=", record,
		" bajas=", stage.enemies_defeated, " vidas=", stage.lives, " fases=", warnings,
		" aperturas=", openings, " premio=", stage.boss_reward)
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)


func verify_start(stage: Node2D) -> void:
	for x in [3599, 3600, 7599, 7600, 11699, 11700, 16599, 16600]:
		var probe := PhysicsRayQueryParameters2D.create(Vector2(x, 438), Vector2(x, 449), 1)
		var hit := stage.get_world_2d().direct_space_state.intersect_ray(probe)
		check(not hit.is_empty() and is_equal_approx(hit.position.y, 444.0), "Piso discontinuo en %d" % x)
	for label in ["Redera", "Vendedora", "Tamborero", "Cargador"]:
		var civil := stage.get_node(label)
		check(civil.collision_layer == 0 and not civil.is_in_group("aim_targets")
			and civil.get_node("AnimatedSprite2D").is_playing(), "Civil sin animación o en combate")


func gate_target(stage: Node2D, player: Node2D) -> ENEMY:
	for name in GATES:
		var gate = stage.get_node_or_null(name)
		if gate == null or gate.position.x - player.position.x > 635:
			continue
		var nearest: ENEMY
		var distance := INF
		for sentry in gate.sentries:
			var actor := stage.get_node_or_null(sentry) as ENEMY
			if actor != null and actor.hit_points > 0:
				var gap := actor.position.distance_to(player.position)
				if gap < distance:
					distance = gap
					nearest = actor
		return nearest
	return null


func hold(action: StringName, pressed: bool) -> void:
	if pressed == Input.is_action_pressed(action):
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUTPUT + name + ".png")
