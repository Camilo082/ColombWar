extends SceneTree

const LABELS := ["rondador", "ariete", "vigia", "bastion"]
const COUNTS := [
	{&"patrol": 4, &"alert": 2, &"chase": 4, &"attack": 3, &"hurt": 2},
	{&"idle": 4, &"move": 6, &"windup": 4, &"rush": 6, &"recover": 4, &"hurt": 3, &"defeat": 5},
	{&"idle": 4, &"move": 6, &"aim": 4, &"fire": 5, &"retreat": 6, &"hurt": 3, &"defeat": 5},
	{&"idle": 4, &"move": 6, &"block": 4, &"windup": 4, &"strike": 6, &"recover": 4, &"hurt": 3, &"defeat": 6},
]
const ATTACKS := [&"attack", &"rush", &"fire", &"strike"]
var failures := 0
var capture := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	capture = OS.get_cmdline_user_args().has("capturas") and DisplayServer.get_name() != "headless"
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r10-combate-regional-%d.cfg" % OS.get_process_id()
	var scene := load("res://scenes/r9_extensos/RegionalRaider.tscn") as PackedScene
	for role in LABELS.size():
		campaign._load_level(1, {"crew": [{"profile": 1}]})
		await scene_changed
		await create_timer(1.5).timeout
		var stage := current_scene
		for other in get_nodes_in_group("aim_targets"):
			other.queue_free()
		await process_frame
		await play(stage, scene, role)
	print("R10_COMBATE_REGIONAL_FAILS ", failures)
	quit(int(failures != 0))


func play(stage: Node, scene: PackedScene, role: int) -> void:
	var player = stage.get_node("Player")
	player.controls.remote = true
	player.hybrid.set_secondary(7)
	player.hybrid.mode = 2
	place(player, 115.0)
	var actor = scene.instantiate()
	actor.role = role
	actor.position = Vector2(535, 420)
	stage.add_child(actor)
	check(actor.visual_sheet == null and actor.alternate_poses.is_empty(), role, "sin las poses antiguas")
	check(actor.hit_points == [2, 3, 2, 4][role] and actor.detection_range == [324.0, 360.0, 368.0, 278.0][role]
		and actor.patrol_speed == [101.0, 115.0, 85.0, 80.0][role]
		and actor.attack_range == [38.0, 37.0, 34.0, 46.0][role]
		and actor.can_fire == (role == 2) and actor.charge_attack == (role == 1)
		and actor.armored_advance == (role == 3), role, "configuración de combate")
	var seen := {}
	var frames: SpriteFrames = actor.visual_frames
	var frame_hashes := {}
	for clip in COUNTS[role]:
		check(frames.get_frame_count(clip) == COUNTS[role][clip], role, "cuadros de %s" % clip)
		for index in frames.get_frame_count(clip):
			var img := frames.get_frame_texture(clip, index).get_image()
			check(img.detect_alpha() != Image.ALPHA_NONE and not img.get_used_rect().has_point(Vector2i.ZERO),
				role, "transparencia de %s/%d" % [clip, index])
			frame_hashes[hash(img.get_data())] = true
	var expected := 0
	for count in COUNTS[role].values():
		expected += count
	check(frame_hashes.size() == expected, role, "cuadros independientes")
	for tick in 25:
		await process_frame
		record(actor, seen)
	if role == 2:
		place(player, actor.position.x - 61.0)
		for tick in 20:
			await process_frame
			record(actor, seen)
	place(player, actor.position.x - (135.0 if role != 2 else 185.0))
	var hp: int = player.health
	var attack_captured := false
	for tick in 180:
		await process_frame
		record(actor, seen)
		if seen.has(ATTACKS[role]) and not attack_captured:
			attack_captured = true
			await screenshot(role, "ataque")
		if role != 2 and (actor.melee_state == actor.Melee.WINDUP or actor.charge_state == actor.Charge.RUSH):
			var heading: float = actor.charge_heading if actor.charge_state == actor.Charge.RUSH else actor.melee_heading
			player.position.x = actor.position.x + heading * 22.0
		if seen.has(ATTACKS[role]) and player.health < hp:
			break
	check(seen.has(ATTACKS[role]) and player.health < hp, role, "ataque con daño real al jugador")
	for tick in 14:
		await process_frame
		record(actor, seen)
	if role == 1 or role == 3:
		check(seen.has(&"windup") and seen.has(&"recover"), role, "preparación y recuperación reales")
	if role == 3:
		check(seen.has(&"block"), role, "guardia visual al encararse")
	if role == 2:
		check(seen.has(&"aim") and seen.has(&"retreat"), role, "apunta y retrocede")

	var defeated := [false]
	actor.defeated.connect(func(): defeated[0] = true)
	var first_hit := false
	for attempt in 8:
		if not is_instance_valid(actor):
			break
		place(player, actor.position.x - 108.0)
		player.facing = 1.0
		player.controls.receive(0.0, 0.0, 2, 2)
		await process_frame
		await process_frame
		player.controls.receive(0.0, 0.0, 0, 0)
		for tick in 24:
			await process_frame
			if not is_instance_valid(actor):
				break
			record(actor, seen)
			if not first_hit and seen.has(&"hurt"):
				first_hit = true
				await screenshot(role, "dano")
	check(first_hit, role, "reacción a un disparo del jugador")
	check(defeated[0] and not is_instance_valid(actor), role, "derrota y retirada de colisiones")
	if role > 0:
		var remains := stage.get_node_or_null("RegionalDefeat") as AnimatedSprite2D
		check(remains != null and remains.animation == &"defeat", role, "animación de derrota independiente")
		if remains != null:
			await create_timer(0.18).timeout
			await screenshot(role, "derrota")
			await create_timer(0.25).timeout
	else:
		await screenshot(role, "derrota")
	await create_timer(0.36).timeout


func place(player: Node2D, x: float) -> void:
	player.global_position = Vector2(x, 420)
	player.set("velocity", Vector2.ZERO)
	player.emit_signal("repositioned")


func record(actor: Node, seen: Dictionary) -> void:
	for clip in actor.visual_frames.get_animation_names():
		for index in actor.visual_frames.get_frame_count(clip):
			if actor.sprite.texture == actor.visual_frames.get_frame_texture(clip, index):
				seen[clip] = true
				return


func screenshot(role: int, event: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var path := "res://Evidencia_R10_Enemigos/%s-%s.png" % [LABELS[role], event]
		check(root.get_texture().get_image().save_png(path) == OK, role, "captura %s" % event)


func check(ok: bool, role: int, caption: String) -> void:
	if not ok:
		print("FAIL ", LABELS[role], " ", caption)
		failures += 1
