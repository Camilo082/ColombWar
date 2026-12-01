extends SceneTree

const COUNTS := {&"patrol": 4, &"alert": 2, &"chase": 4, &"attack": 3, &"hurt": 2}

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r10-rondador-%d.cfg" % OS.get_process_id()
	campaign._load_level(1, {})
	await scene_changed
	await create_timer(1.6).timeout
	var stage := current_scene
	var player = stage.get_node("Player")
	for actor in get_nodes_in_group("aim_targets"):
		actor.queue_free()
	await process_frame
	player.controls.remote = true
	player.global_position = Vector2(120, 420)
	player.velocity = Vector2.ZERO
	var raider_scene := load("res://scenes/r9_extensos/RegionalRaider.tscn") as PackedScene
	var raider = raider_scene.instantiate()
	raider.position = Vector2(530, 420)
	raider.patrol_limit = 38.0
	stage.add_child(raider)
	var frames := raider.get("visual_frames") as SpriteFrames
	check(frames != null and raider.visual_sheet == null and raider.alternate_poses.is_empty(),
		"recurso exclusivo sin poses compartidas")
	check(raider.hit_points == 2 and raider.detection_range == 324.0 and raider.patrol_speed == 101.0
		and raider.attack_range == 38.0 and not raider.can_fire and not raider.charge_attack
		and not raider.armored_advance and raider.melee_windup == 0.30 and raider.melee_recovery == 0.72,
		"configuración del Rondador")
	if frames != null:
		var unique := {}
		for clip in COUNTS:
			check(frames.get_frame_count(clip) == COUNTS[clip], "%s tiene sus cuadros" % clip)
			for i in range(frames.get_frame_count(clip)):
				var texture := frames.get_frame_texture(clip, i)
				if texture != null:
					unique[texture.get_image().get_data().hex_encode()] = true
		check(unique.size() == 15, "15 cuadros gráficamente distintos")
		var origin: float = raider.position.x
		var seen := {}
		for tick in 25:
			await process_frame
			record(raider, frames, seen)
		check(seen.has(&"patrol") and absf(raider.position.x - origin) > 2.0, "patrulla y muestra sus poses")
		raider.patrol_limit = 220.0
		player.global_position = raider.global_position + Vector2(-145, 0)
		player.velocity = Vector2.ZERO
		var health: int = player.health
		for tick in 180:
			await process_frame
			record(raider, frames, seen)
			if raider.melee_state == raider.Melee.WINDUP:
				player.global_position.x = raider.global_position.x + raider.melee_heading * 20.0
			if seen.has(&"attack") and player.health < health:
				break
		check(seen.has(&"alert"), "aviso con pose propia")
		check(seen.has(&"chase") and raider.detected_player == player, "persigue y muestra sus poses")
		check(seen.has(&"attack") and player.health < health, "ataca, muestra su pose y hace daño")
		raider.take_projectile_hit(1)
		for tick in 8:
			await process_frame
			record(raider, frames, seen)
		check(raider.hit_points == 1 and seen.has(&"hurt"), "recibe un impacto y muestra su pose de daño")
		var defeated := [false]
		raider.defeated.connect(func(): defeated[0] = true)
		raider.take_projectile_hit(1)
		await process_frame
		await process_frame
		check(not is_instance_valid(raider) and defeated[0], "derrota y eliminación del actor")
	for role in range(1, 4):
		var legacy = raider_scene.instantiate()
		legacy.role = role
		legacy.position = Vector2(1000 + role * 80, 420)
		stage.add_child(legacy)
		check(legacy.get("visual_frames") == null and legacy.alternate_poses.size() == 4
			and legacy.visual_sheet.resource_path.ends_with("/ruta_%d.png" % role), "flujo anterior para role %d" % role)
		legacy.queue_free()
	print("R10_RONDADOR_FAILS ", failures)
	quit(int(failures != 0))


func record(actor: Node, frames: SpriteFrames, seen: Dictionary) -> void:
	for clip in COUNTS:
		for index in range(frames.get_frame_count(clip)):
			if actor.sprite.texture == frames.get_frame_texture(clip, index):
				seen[clip] = true
				return


func check(ok: bool, caption: String) -> void:
	print(("PASS " if ok else "FAIL ") + caption)
	failures += int(not ok)
