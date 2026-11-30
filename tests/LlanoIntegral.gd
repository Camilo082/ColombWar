extends Node

const STAGE := preload("res://scenes/Level7.tscn")
const ENEMY := preload("res://scripts/Enemy.gd")
const BOSS := preload("res://scripts/Boss.gd")
const GATES := ["RejaSabana", "RejaHato", "RejaEstero", "RejaRio", "RejaComplejo", "RejaPozo"]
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
	Campaign.save_path = "res://.prototype-verification/llano-integral-%d.cfg" % Time.get_ticks_usec()
	verify_entry()
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	verify_stage(stage)
	var player = stage.player
	var stops := [720, 4330, 7470, 11240, 14380, 17930]
	var record := 0.0
	var last_advance := 0
	var jump_at := -45
	var cues := 0
	var openings := 0
	var scenarios := 0
	for tick in 60 * 220:
		await get_tree().physics_frame
		if stage.completed or stage.lives == 0:
			break
		if player.position.x > record + 6:
			record = player.position.x
			last_advance = tick
		var advance := 1
		var jump := tick - last_advance > 19
		var grenade := false
		var target := encounter(stage, player)
		if target != null:
			var delta: Vector2 = target.position - player.position
			var direction := int(signf(delta.x))
			var gap := absf(delta.x)
			if target is BOSS:
				var flag := 2 if target == stage.finish_enemy else 1
				advance = direction if gap > 181.0 or player.facing != direction else 0
				jump = false
				if target.attack == BOSS.Attack.WARNING:
					if (cues & flag) == 0:
						await capture("15-jefe-%d" % flag)
					cues |= flag
					var stomp: bool = target.strikes[0] == BOSS.Strike.RUPTURE
					if stomp and absf(player.position.x - target.target_x) < 70.0:
						advance = -direction
					jump = target.attack_timer < 0.30 and (target.shot_guide.visible or stomp)
				if target.attack == BOSS.Attack.RECOVERY:
					openings |= flag
					grenade = tick % 55 == 0 and gap < 218
				if target == stage.finish_enemy:
					scenarios |= 1 << (target.phase - 1)
			else:
				advance = direction if gap > (22.0 if delta.y > 25.0 else 111.0) or direction != player.facing else 0
				jump = delta.y < -35.0 or (advance != 0 and player.is_on_wall())
				var view := PhysicsRayQueryParameters2D.create(
					player.position - Vector2(0, 13), target.position - Vector2(0, 9), 1)
				if not player.get_world_2d().direct_space_state.intersect_ray(view).is_empty():
					advance = direction
					jump = player.is_on_wall()
				if gap < 48 and absf(delta.y) < 37:
					advance = -direction
					jump = false

		hold(&"move_left", advance < 0)
		hold(&"move_right", advance > 0)
		hold(&"shoot", tick % 9 != 8)
		hold(&"grenade", grenade)
		if jump and player.is_on_floor() and tick - jump_at > 45:
			jump_at = tick
		hold(&"jump", tick - jump_at < (28 if target is BOSS else 5))
		if not stops.is_empty() and player.position.x >= stops.front():
			var x: int = stops.pop_front()
			await capture("15-%d" % x)
			print("Tramo ", x, " · ", snappedf(stage.mission_time, 0.1), " s · bajas ", stage.enemies_defeated)
		if tick % 900 == 0:
			print("Posición ", player.position.round(), " rival ", target.name if target != null else "-", " vidas ", stage.lives)
	for action in ACTIONS:
		Input.action_release(action)
	check(stops.is_empty() and cues == 3 and openings == 3 and scenarios == 3,
		"Falta terreno, aviso, apertura o fase")
	check(GATES.all(func(gate: String) -> bool: return not stage.has_node(gate)), "Quedó una reja cerrada")
	check(stage.completed and stage.boss_reward == 7500 and stage.mission_time >= 60 and stage.enemies_defeated >= 19,
		"Falta victoria, recompensa o recorrido largo")
	check(Campaign.level_entries.has(8) and Campaign.unlocked_level == 7
		and not stage.level_goal.next_stage_available and not Campaign.campaign_cleared,
		"La victoria no dejó listo el paso al Pacífico")
	Campaign.load_progress()
	check(Campaign.level_entries.has(8) and Campaign.unlocked_level == 7, "Continuación al 8 no persistió")
	print("LLANO_INTEGRAL ", failures, " t=", snappedf(stage.mission_time, 0.01),
		" x=", record, " bajas=", stage.enemies_defeated, " vidas=", stage.lives,
		" avisos=", cues, " aperturas=", openings, " fases=", scenarios, " premio=", stage.boss_reward)
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)


func verify_entry() -> void:
	var pending := ConfigFile.new()
	pending.set_value("progress", "version", 3)
	pending.set_value("progress", "unlocked_level", 6)
	pending.set_value("progress", "profile", 2)
	pending.set_value("progress", "level_entries", {7: {"score": 9400, "crew": [{"profile": 2}]}})
	pending.set_value("market", "inventory", {"arma/energy": 1})
	pending.set_value("market", "achievements", {"Megáfono Supremo": true})
	Campaign._apply_slot(pending)
	check(Campaign.unlocked_level == 7 and Campaign.last_profile == 2 and Campaign.owns_secondary(10)
		and Campaign.level_entries[7].score == 9400, "Paso conservado desde el Café y compra previa")
	Campaign._apply_slot(ConfigFile.new())
	Campaign.complete_level(5, 700, {"boss": true})
	Campaign.complete_level(6, 1100, {"boss": true, "crew": [{"profile": 0}]})
	check(Campaign.unlocked_level == 7 and Campaign.level_entries.has(7) and Campaign.weapon_available(10),
		"Victoria del Café no habilitó el Llano o perdió el acceso al cañón")

func verify_stage(stage: Node2D) -> void:
	check(Sound.current_track == &"joropo" and stage.has_node("StageHUD/CampaignHUDPresentation"),
		"HUD o música de campaña")
	var plates: Array[Texture2D] = stage.get_node("CampaignArt/Paisaje").plates
	var districts := ["sabana", "hato", "estero", "rio", "industria"]
	check(plates.size() == districts.size(), "Faltan paisajes regionales")
	for index in mini(plates.size(), districts.size()):
		var plate := plates[index]
		check(plate != null and plate.resource_path.ends_with("/" + districts[index] + ".png"),
			"Falta el paisaje " + districts[index])
	for name in ["Cabrestera", "Ordeñadora", "Arpista", "Cuatro", "Maraquero"]:
		var civil := stage.get_node(name)
		check(civil.collision_layer == 0 and not civil.is_in_group("aim_targets")
			and civil.get_node("AnimatedSprite2D").is_playing(), "Civil sin animación o en combate")
	for x in [3549, 3550, 7039, 7040, 7380, 7810, 8840, 9620, 10589, 10590, 11980, 13999, 14000]:
		var probe := PhysicsRayQueryParameters2D.create(Vector2(x, 438), Vector2(x, 449), 1)
		var hit := stage.get_world_2d().direct_space_state.intersect_ray(probe)
		check(not hit.is_empty() and is_equal_approx(hit.position.y, 444.0), "Falta apoyo en %d" % x)
	for profile in [1, 2, 0]:
		stage.player.set_profile(profile, false)
		check(stage.player.profile_index == profile and stage.player.health > 0, "Perfil no disponible")
	for animal in stage.get_node("CampaignArt/Fauna").get_children():
		check(not animal is CollisionObject2D and not animal.is_in_group("aim_targets"), "Fauna en combate")
	check(stage.get_node("Control17430").get_child_count() == 2, "Checkpoint visible")
	for actor in stage.get_children():
		if not actor is ENEMY or actor.scene_file_path.ends_with("DronLlano.tscn"):
			continue
		var toe: Vector2 = actor.position + Vector2.DOWN * actor._foot_offset()
		var probe := PhysicsRayQueryParameters2D.create(toe - Vector2(0, 7), toe + Vector2(0, 7), 8, [actor.get_rid()])
		var support := stage.get_world_2d().direct_space_state.intersect_ray(probe)
		check(not support.is_empty() and absf(support.position.y - toe.y) <= 2.0,
			"Apoyo de " + str(actor.name))
	for label in ["Ronda00", "Ronda01", "Cabrestera", "Ordeñadora", "Arpista", "Cuatro", "Maraquero"]:
		var atlas: SpriteFrames = stage.get_node(label + "/AnimatedSprite2D").sprite_frames
		for clip in atlas.get_animation_names():
			for frame in atlas.get_frame_count(clip):
				var image := atlas.get_frame_texture(clip, frame).get_image()
				var bounds := image.get_used_rect()
				check(bounds.position.x > 0 and bounds.position.y > 0 and bounds.end.x < image.get_width()
					and bounds.end.y < image.get_height(), "Atlas llanero recortado")


func encounter(stage: Node2D, player: Node2D) -> ENEMY:
	var final := stage.get_node_or_null("Boss") as ENEMY
	if final != null and stage.arena_reached:
		return final
	var mill := stage.get_node_or_null("Coloso") as ENEMY
	if mill != null and mill.hit_points > 0 and player.position.x >= 14570.0:
		return mill
	for name in GATES:
		var gate = stage.get_node_or_null(name)
		if gate == null or gate.position.x - player.position.x > 640:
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
