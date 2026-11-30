extends Node

const STAGE := preload("res://scenes/Level2.tscn")
const ENEMY := preload("res://scripts/Enemy.gd")
const OUTPUT := "res://.prototype-verification/renovacion-10/"
const GATES := ["PatioCarga", "PatioRemaches", "PatioCalderas", "SectorPlazoleta",
	"SectorGaleria", "SectorTransbordo", "SectorForja"]


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Campaign.save_path = "user://plaza-estacion-integral-%d.cfg" % Time.get_ticks_usec()
	var stage := STAGE.instantiate()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	var player = stage.player
	var boss = stage.finish_enemy
	await get_tree().physics_frame
	var support_ok := verify_support(stage)
	var stops := [480, 2140, 5480, 7920, 10510, 12180, 14380, 16235, 19050, 20560, 21580]
	var record := 0.0
	var last_advance := 0
	var jump_at := -30
	var life_floor: int = stage.lives
	var start := Time.get_ticks_msec()
	var frames := 0
	var max_frame_ms := 0
	var frame_times := PackedFloat32Array()
	var last_frame := start
	var saw_boss_warning := false
	for tick in 60 * 160:
		await get_tree().physics_frame
		if stage.completed:
			break
		if player.global_position.x > record + 6.0:
			record = player.global_position.x
			last_advance = tick
		if stage.lives < life_floor:
			life_floor = stage.lives
			print("Reaparición disponible en ", player.respawn_point.global_position)
		var advance := 1
		var stuck := tick - last_advance > 23
		var should_jump: bool = stuck
		if is_instance_valid(boss) and boss.entry_shown:
			var gap: float = boss.global_position.x - player.global_position.x
			advance = int(signf(gap)) if absf(gap) > 125.0 else 0
			if advance == 0 and player.facing != signf(gap):
				advance = int(signf(gap))
			should_jump = boss.mark.visible and boss.attack_timer <= 0.27
			saw_boss_warning = saw_boss_warning or boss.mark.visible or boss.warning.visible
		else:
			var threat := yard_target(stage, player)
			if threat != null:
				var gap: float = threat.global_position.x - player.global_position.x
				advance = int(signf(gap)) if absf(gap) > 175.0 or signf(gap) != player.facing else 0
				should_jump = absf(threat.global_position.y - player.global_position.y) > 34.0 or (advance != 0 and stuck)
		hold(&"move_left", advance < 0)
		hold(&"move_right", advance > 0)
		hold(&"shoot", tick % 11 != 10)
		if should_jump and player.is_on_floor() and tick - jump_at > 48:
			jump_at = tick
		hold(&"jump", tick - jump_at < 36)
		if not stops.is_empty() and player.global_position.x >= stops.front():
			var x: int = stops.pop_front()
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OUTPUT + "9e-%d.png" % x)
				last_frame = Time.get_ticks_msec()
			print("x=", x, " t=", snappedf(stage.mission_time, 0.1), " bajas=", stage.enemies_defeated)
		var now := Time.get_ticks_msec()
		max_frame_ms = maxi(max_frame_ms, now - last_frame)
		frame_times.append(now - last_frame)
		last_frame = now
		frames += 1
		if stage.lives == 0:
			break
	for action in [&"move_left", &"move_right", &"shoot", &"jump"]:
		Input.action_release(action)
	var gates_open := GATES.all(func(gate: String) -> bool: return not stage.has_node(NodePath(gate)))
	var passed: bool = (support_ok and stage.completed and stage.boss_reward == 2500 and gates_open
		and stage.enemies_defeated >= 22 and saw_boss_warning)
	frame_times.sort()
	var p95 := frame_times[floori((frame_times.size() - 1) * 0.95)]
	print("PLAZA_INTEGRAL ", int(not passed), " t=", snappedf(stage.mission_time, 0.01), " x=", record,
		" bajas=", stage.enemies_defeated, " vidas=", stage.lives, " aviso_jefe=", saw_boss_warning,
		" checkpoint=", player.respawn_point.get_parent().name, " muestras=", frames, " pico_ms=", max_frame_ms,
		" p95_ms=", p95, " reloj_ms=", Time.get_ticks_msec() - start)
	get_tree().quit(int(not passed))


func verify_support(stage: Node) -> bool:
	var okay := true
	for node in stage.get_children():
		if not node is ENEMY or node.name == &"Boss" or node.scene_file_path.ends_with("FlyingEnemy.tscn"):
			continue
		var foot: Vector2 = node.global_position + Vector2.DOWN * node._foot_offset()
		var query := PhysicsRayQueryParameters2D.create(foot - Vector2(0, 5), foot + Vector2(0, 5), 1,
			[node.get_rid()])
		var hit: Dictionary = node.get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or absf(hit.position.y - foot.y) > 2.0:
			push_error("Apoyo fuera de superficie: %s @ %s" % [node.name, foot])
			okay = false
		var art := node.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if art != null and (art.sprite_frames.get_frame_count(art.animation) == 0 or not art.is_playing()):
			push_error("Animación inicial inactiva: %s" % node.name)
			okay = false
	return okay


func yard_target(stage: Node, player: Node2D) -> ENEMY:
	for name in GATES:
		var gate = stage.get_node_or_null(name)
		if gate == null or gate.position.x - player.position.x > 2600.0:
			continue
		var nearest: ENEMY
		var distance := INF
		for sentry in gate.sentries:
			var enemy := stage.get_node_or_null(NodePath(sentry)) as ENEMY
			if enemy != null and enemy.hit_points > 0:
				var gap := absf(enemy.position.x - player.position.x)
				if gap < distance:
					distance = gap
					nearest = enemy
		return nearest
	return null


func hold(action: StringName, pressed: bool) -> void:
	if pressed == Input.is_action_pressed(action):
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
