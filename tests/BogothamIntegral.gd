extends Node

const STAGE := preload("res://scenes/Level4.tscn")
const ENEMY := preload("res://scripts/Enemy.gd")
const BOSS := preload("res://scripts/Boss.gd")
const ARTICULADO := preload("res://scripts/Articulado.gd")
const GATES := ["RejaCandelaria", "RejaSeptima", "RejaTaller", "RejaNocturna", "RejaCerros"]
const OUTPUT := "res://.prototype-verification/renovacion-10/"
const ACTIONS := [&"move_left", &"move_right", &"shoot", &"jump", &"grenade", &"aim_up"]
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	Campaign.save_path = "user://bogotham-test-%d.cfg" % Time.get_ticks_usec()
	var stage := STAGE.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	verify_start(stage)
	var player = stage.player
	var stops := [640, 2650, 4750, 7510, 9500, 11760, 14900, 16855]
	var record := 0.0
	var last_advance := 0
	var jump_at := -40
	var warnings := 0
	var saw_open := false
	var traffic_seen := false
	var last_status := ""
	for tick in 60 * 200:
		await get_tree().physics_frame
		if stage.completed or stage.lives == 0:
			break
		if player.position.x > record + 6.0:
			record = player.position.x
			last_advance = tick
		var move := 1
		var jump := tick - last_advance > 21
		var up := false
		var grenade := false
		var foe := encounter_target(stage, player)
		if foe != null:
			var delta: Vector2 = foe.position - player.position
			var direction := int(signf(delta.x))
			var gap := absf(delta.x)
			if foe is BOSS:
				move = direction if gap > (197.0 if foe is ARTICULADO else 157.0) or direction != player.facing else 0
				if foe is ARTICULADO:
					var stomp: bool = foe.attack == BOSS.Attack.WARNING and foe.strikes[0] == BOSS.Strike.RUPTURE
					if stomp and (warnings & 1) == 0:
						await capture("11-articulado-pisoton")
					if foe.warning.visible and (warnings & 2) == 0:
						await capture("11-articulado-descarga")
					if foe.body_art.open_core and not saw_open:
						await capture("11-articulado-nucleo")
					warnings |= (1 if stomp else 0) | (2 if foe.warning.visible else 0)
					saw_open = saw_open or foe.body_art.open_core
					if stomp:
						move = -direction if absf(player.position.x - foe.target_x) < 72.0 else 0
					jump = stomp and foe.attack_timer < 0.29
					grenade = foe.attack == BOSS.Attack.RECOVERY and tick % 75 == 0
				else:
					jump = foe.warning.visible and foe.attack_timer < 0.27
					grenade = foe.attack == BOSS.Attack.RECOVERY and tick % 45 == 0
			else:
				var airborne := delta.y < -45.0
				var elevated := delta.y > 28.0
				move = direction if gap > (23.0 if elevated else 84.0 if airborne else 110.0) or direction != player.facing else 0
				up = airborne and gap < 30.0
				jump = airborne and gap < 156.0 or (move != 0 and tick - last_advance > 25)
		hold(&"move_left", move < 0)
		hold(&"move_right", move > 0)
		hold(&"shoot", tick % 9 != 8)
		hold(&"aim_up", up)
		hold(&"grenade", grenade)
		if jump and player.is_on_floor() and tick - jump_at > 42:
			jump_at = tick
		hold(&"jump", tick - jump_at < 28)
		if player.position.x > 6950 and player.position.x < 8930:
			traffic_seen = traffic_seen or stage.get_node("CampaignArt").traffic.modulate.a > 0.5
		if not stops.is_empty() and player.position.x >= stops.front():
			var x: int = stops.pop_front()
			await capture("11-%d" % x)
			print("Tramo ", x, " en ", snappedf(stage.mission_time, 0.1), " s · bajas ", stage.enemies_defeated)
		if tick % 600 == 0:
			var status := "x=%d y=%d rival=%s vidas=%d" % [player.position.x, player.position.y,
				str(foe.name) if foe != null else "-", stage.lives]
			if status != last_status:
				print(status)
				last_status = status
	for action in ACTIONS:
		Input.action_release(action)
	check(traffic_seen, "No se vio el servicio troncal")
	check(warnings == 3 and saw_open, "Falta un aviso o la exposición del Articulado")
	check(stops.is_empty() and stage.completed and stage.boss_reward == 7500,
		"Falta el recorrido, la victoria o el premio")
	check(GATES.all(func(gate: String) -> bool: return not stage.has_node(gate)), "Quedó una reja cerrada")
	check(stage.mission_time >= 60.0 and stage.enemies_defeated >= 20,
		"Ritmo de la ruta principal o población por debajo del mínimo")
	print("BOGOTHAM ", failures, " t=", snappedf(stage.mission_time, 0.01),
		" x=", record, " bajas=", stage.enemies_defeated, " vidas=", stage.lives,
		" avisos_bus=", warnings, " expuesto=", saw_open, " premio=", stage.boss_reward)
	get_tree().quit(failures)


func verify_start(stage: Node2D) -> void:
	var space := stage.get_world_2d().direct_space_state
	for name in ["Candelaria", "Septima", "Transporte", "Nocturno", "Cerros"]:
		check(stage.has_node("CampaignArt/" + name), "Falta " + name)
	for x in [3349, 3350, 6849, 6850, 10349, 10350, 13849, 13850]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(
			Vector2(x, 442), Vector2(x, 447), 1))
		check(not hit.is_empty() and is_equal_approx(hit.position.y, 444.0),
			"Falta apoyo entre barrios en x=%d" % x)
	for actor in stage.get_children():
		if actor is ENEMY and not (actor is BOSS or actor.scene_file_path.ends_with("FlyingEnemy.tscn")):
			var toe: Vector2 = actor.position + Vector2.DOWN * actor._foot_offset()
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(
				toe - Vector2(0, 8), toe + Vector2(0, 8), 1, [actor.get_rid()]))
			check(not hit.is_empty(), "Apoyo inicial de " + str(actor.name))
		if actor.scene_file_path.ends_with("BogothamCivil.tscn"):
			var sprite := actor.get_node("AnimatedSprite2D") as AnimatedSprite2D
			check(actor.collision_layer == 0 and not actor.is_in_group("aim_targets") and sprite.is_playing(),
				"Civil sin animación o en combate: " + str(actor.name))
	for name in ["Pursuer", "InterventorSeptima", "CiclistaSeptima", "TinteroAtrio"]:
		var sprite := stage.get_node(name + "/AnimatedSprite2D") as AnimatedSprite2D
		for clip in sprite.sprite_frames.get_animation_names():
			for frame in sprite.sprite_frames.get_frame_count(clip):
				var image := sprite.sprite_frames.get_frame_texture(clip, frame).get_image()
				var bounds := image.get_used_rect()
				check(bounds.position.x > 0 and bounds.position.y > 0 and bounds.end.x < image.get_width()
					and bounds.end.y < image.get_height(), "Recorte en %s %s/%d" % [name, clip, frame])


func encounter_target(stage: Node2D, player: Node2D) -> ENEMY:
	var final := stage.get_node_or_null("Boss") as ENEMY
	if final != null and stage.arena_reached:
		return final
	for name in GATES:
		var gate = stage.get_node_or_null(name)
		if gate == null or gate.position.x - player.position.x > 730.0:
			continue
		var nearest: ENEMY
		var distance := INF
		for path in gate.sentries:
			var actor := stage.get_node_or_null(path) as ENEMY
			if actor != null and actor.hit_points > 0:
				var gap := actor.position.distance_to(player.position)
				if gap < distance:
					nearest = actor
					distance = gap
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
