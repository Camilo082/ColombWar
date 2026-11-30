extends Node

const ENEMY := preload("res://scripts/Enemy.gd")
const FLYING := preload("res://scripts/FlyingEnemy.gd")
const CARIBE := preload("res://scenes/Level5.tscn")
const ACTOR := preload("res://scripts/CampaignActor.gd")
const NPC := preload("res://scenes/AmbientNPC.tscn")
const TEST_POSES := preload("res://assets/enemy/EnemyFrames.tres")

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	failures += int(not condition)


func _run() -> void:
	Campaign.save_path = "res://.prototype-verification/renovacion-8/c1-actors-%d.cfg" % OS.get_process_id()
	Campaign.load_progress()
	var stage = CARIBE.instantiate()
	add_child(stage)
	await get_tree().create_timer(0.72).timeout
	var supported := 0
	var airborne := 0
	for index in 14:
		var actor: ENEMY = stage.get_node("Vigía%d" % index)
		_check(actor is ACTOR, "Vigía %d usa la base de campaña" % index)
		_check(actor.is_in_group(&"aim_targets"), "Vigía %d conserva la selección como objetivo" % index)
		if actor is FLYING:
			airborne += int(not actor.settle_on_terrain and not is_instance_valid(actor.foot_support))
			continue
		stage.player.global_position = actor.global_position + Vector2(-110, 0)
		stage.get_node("LevelCamera")._snap_to_target()
		await get_tree().create_timer(0.10).timeout
		var toes := actor.global_position + Vector2(0.0, actor._foot_offset())
		var query := PhysicsRayQueryParameters2D.create(toes - Vector2(0, 4), toes + Vector2(0, 4), 8)
		var hit := actor.get_world_2d().direct_space_state.intersect_ray(query)
		var texture := actor.sprite.texture
		var opaque_bottom := texture.get_image().get_used_rect().end.y - texture.get_height() * 0.5
		var drawn_toe := actor.sprite.global_position.y + opaque_bottom * actor.sprite.scale.y
		supported += int(is_instance_valid(actor.foot_support) and not hit.is_empty()
			and absf(hit.position.y - toes.y) < 1.0 and absf(drawn_toe - toes.y) <= 1.0)
		if index == 0:
			await _capture("c1-guardia-caribe")
	_check(supported == 12 and airborne == 2, "Los doce vigías apoyan los pies y los dos drones conservan el vuelo")
	var guard: ENEMY = stage.get_node("Vigía0")
	var name_before := str(guard.name)
	guard.take_projectile_hit(100)
	await get_tree().process_frame
	_check(not is_instance_valid(guard) and stage.removed_objects.has(name_before),
		"Derrotar a un vigía conserva el registro de campaña")
	stage.queue_free()
	await get_tree().process_frame
	await _check_npc()
	if Sound.fade and Sound.fade.is_valid():
		Sound.fade.kill()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await get_tree().create_timer(0.24).timeout
	print("ACTORES_C1 ", failures)
	get_tree().quit(int(failures > 0))


func _check_npc() -> void:
	var platform := AnimatableBody2D.new()
	platform.sync_to_physics = false
	platform.position = Vector2(200, 451)
	platform.collision_layer = 9
	platform.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(100, 14)
	collider.shape = shape
	platform.add_child(collider)
	add_child(platform)
	var npc = NPC.instantiate()
	npc.position = Vector2(200, 363)
	npc.settle_on_terrain = true
	npc.patrol_limit = 9.0
	npc.turn_pause = 0.16
	var frames := SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.add_animation(&"walk")
	frames.add_frame(&"idle", TEST_POSES.get_frame_texture(&"patrol", 0))
	for index in TEST_POSES.get_frame_count(&"patrol"):
		frames.add_frame(&"walk", TEST_POSES.get_frame_texture(&"patrol", index))
	npc.get_node("AnimatedSprite2D").sprite_frames = frames
	add_child(npc)
	await _physics_frames(28)
	_check(npc is ACTOR and not npc is ENEMY and npc.collision_layer == 0
		and not npc.has_method(&"take_projectile_hit") and not npc.is_in_group(&"aim_targets"),
		"El NPC usa la base sin entrar en los sistemas de ataque")
	_check(npc.foot_support == platform and is_equal_approx(npc.global_position.y + npc._foot_offset(), 444.0),
		"El NPC cae y se apoya en la superficie")
	_check(npc.animation.animation == &"idle" and npc.animation.is_playing(),
		"El NPC acepta fotogramas de reposo proporcionados por su escena")
	npc.routine = npc.Routine.PATROL
	await _physics_frames(9)
	_check(npc.global_position.x < 198 and npc.animation.animation == &"walk",
		"La patrulla usa la locomoción de la base y activa la marcha")
	await _physics_frames(11)
	_check(npc.direction > 0 and npc.animation.animation == &"idle" and npc.global_position.x >= 191,
		"La patrulla respeta el límite, gira y espera")
	await _physics_frames(11)
	_check(npc.animation.animation == &"walk" and not npc.animation.flip_h,
		"Tras la pausa, el NPC marcha con la orientación correcta")
	npc.routine = npc.Routine.IDLE
	npc.patrol_limit = 400.0
	_check(not npc._try_ground_step(Vector2(130, 0)), "La base rechaza un paso sin suelo")
	var before: Vector2 = npc.global_position
	var motion := Vector2(12, -7)
	platform.global_position += motion
	await _physics_frames(4)
	_check(npc.foot_support == platform and npc.global_position.distance_to(before + motion) < 0.5,
		"El NPC mantiene los pies en una plataforma móvil")
	npc.queue_free()
	platform.queue_free()
	await get_tree().process_frame


func _physics_frames(count: int) -> void:
	for frame in count:
		await get_tree().physics_frame


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.prototype-verification/renovacion-8/%s.png" % name)
