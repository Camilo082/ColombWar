extends SceneTree

const Visual := preload("res://scripts/r10/RegionalEnemyVisual.gd")
const LEVEL_NAMES := ["congreso", "estacion", "medayork", "bogotham", "caribe", "cafe", "llano"]
var failures := 0
var reviewed := {}
var total := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r105-regionales-%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	var film := args.has("video")
	var first := int(args[0]) if args.size() > 0 else 1
	var last := first if film else 7
	for level in range(first, last + 1):
		campaign._load_level(level, {"crew": [{"profile": 1}]})
		await scene_changed
		await wait_frames(110)
		var replacements: Array[Node2D] = []
		var actors := get_nodes_in_group(&"aim_targets")
		var level_total := 0
		for actor in actors:
			if not actor.has_method(&"show_attack") or actor.has_method(&"restore_health"):
				continue
			level_total += 1
			var art_path := Visual.resource_path_for(actor.scene_file_path)
			if art_path.is_empty():
				continue
			var art := actor.get_node_or_null("RegionalEnemyVisual")
			if not check(art != null, "%s / recurso activo" % actor.scene_file_path):
				continue
			replacements.append(actor)
			var old := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			check(art.frames.resource_path == art_path and art.visible and not actor.sprite.visible
				and (old == null or not old.visible), "%s / sólo arte nuevo" % actor.name)
		total += level_total
		print("R105 NIVEL %d / enemigos %d / nuevos %d" % [level, level_total, replacements.size()])
		if film and check(not replacements.is_empty(), "enemigo representativo"):
			await record(level, replacements)
		elif not film:
			for actor in replacements:
				if is_instance_valid(actor) and not reviewed.has(actor.scene_file_path):
					await verify(actor)
	if not film:
		check(reviewed.size() == Visual.ENEMIES.size(), "cobertura de los %d tipos presentes" % Visual.ENEMIES.size())
	print("R105_REGIONALES_FAILS %d / tipos verificados %d / enemigos presentes %d" % [failures, reviewed.size(), total])
	quit(int(failures > 0))


func verify(actor: Node2D) -> void:
	var art = actor.get_node("RegionalEnemyVisual")
	var source := actor.scene_file_path
	reviewed[source] = true
	var unique := {}
	var poses := 0
	for clip in art.frames.get_animation_names():
		for index in art.frames.get_frame_count(clip):
			var img: Image = art.frames.get_frame_texture(clip, index).get_image()
			check(img.detect_alpha() != Image.ALPHA_NONE,
				"transparencia %s/%s" % [source, clip])
			var fingerprint := hash(img.get_data())
			check(img.get_used_rect().has_area() and not unique.has(fingerprint),
				"fotograma distinto %s/%s/%d" % [source, clip, index])
			unique[fingerprint] = true
			poses += 1
	for clip in [&"idle", &"move", &"windup", &"attack", &"recover", &"hurt", &"defeat"]:
		check(art.frames.has_animation(clip), "%s contiene %s" % [source, clip])
	# The combat path calls these methods on the same enemy instances used in the levels.
	actor.show_attack()
	await wait_frames(2)
	check(art.active_clip == &"attack", "%s / animación enlazada al ataque" % source)
	if actor.hit_points > 1:
		var health: int = actor.hit_points
		actor.take_projectile_hit(1)
		await wait_frames(2)
		check(actor.hit_points < health and art.active_clip == &"hurt", "%s / daño y reacción" % source)
	var defeats := [0]
	actor.defeated.connect(func(): defeats[0] += 1)
	var parent := actor.get_parent()
	var frames: SpriteFrames = art.frames
	actor.take_projectile_hit(1000)
	await wait_frames(3)
	var found := false
	for child in parent.get_children():
		if child is AnimatedSprite2D and child.sprite_frames == frames and child.animation == &"defeat":
			found = true
			break
	check(found, "%s / animación de derrota" % source)
	await wait_frames(85)
	check(not is_instance_valid(actor) and defeats[0] == 1, "%s / señal única y borrado" % source)
	print("R105 TIPO %s / %d fotogramas" % [source, poses])


func record(level: int, candidates: Array[Node2D]) -> void:
	var player = current_scene.crew[0]
	var target: Node2D
	var spawn := Vector2.ZERO
	var world := candidates[0].get_world_2d().direct_space_state
	var closest_x := INF
	for actor in candidates:
		var start := actor.global_position
		if start.y < 250.0 or not actor.settle_on_terrain or start.x >= closest_x:
			continue
		var floor_y := ground_at(world, start, actor.get_rid())
		for offset in [-112, 112, -88, 88, -72, 72]:
			var beside := start + Vector2(offset, -8)
			var landing_y := ground_at(world, beside, actor.get_rid())
			if is_inf(floor_y) or absf(floor_y - landing_y) > 16.0:
				continue
			target = actor
			spawn = Vector2(beside.x, landing_y - 35.0)
			closest_x = start.x
			break
	if target == null:
		target = candidates[0]
		spawn = Vector2(target.global_position.x - 106.0, 420.0)
	player.controls.remote = true
	player.hybrid.set_secondary(7)
	player.hybrid.mode = 2
	player.global_position = spawn
	player.set("velocity", Vector2.ZERO)
	player.facing = signf(target.global_position.x - spawn.x)
	player.emit_signal("repositioned")
	var art = target.get_node("RegionalEnemyVisual")
	var seen := {}
	for tick in 210:
		await process_frame
		if not is_instance_valid(target) or player.health <= 0:
			break
		seen[art.active_clip] = true
		if tick == 85 or tick == 125 or tick == 179:
			player.facing = signf(target.global_position.x - player.global_position.x)
			player.controls.receive(0.0, 0.0, 2, 2)
			await wait_frames(2)
			player.controls.receive(0.0, 0.0, 0, 0)
		if tick == 75 and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var file := "res://Evidencia_R105_Regionales/%02d-%s.png" % [level, LEVEL_NAMES[level - 1]]
			check(root.get_texture().get_image().save_png(file) == OK, "captura " + file)
	print("R105 VIDEO %s / estados %s" % [LEVEL_NAMES[level - 1], seen.keys()])
	await wait_frames(28)


func ground_at(world: PhysicsDirectSpaceState2D, start: Vector2, exclude: RID) -> float:
	var ray := PhysicsRayQueryParameters2D.create(start, start + Vector2(0, 180), 9, [exclude])
	var floor_hit := world.intersect_ray(ray)
	return INF if floor_hit.is_empty() else float(floor_hit.position.y)


func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		printerr("R105 FAIL ", label)
	return ok


func wait_frames(count: int) -> void:
	for _frame in count:
		await process_frame
