extends SceneTree

const COUNTS := {
	&"idle": 6, &"move": 8, &"windup": 6, &"primary": 8, &"secondary": 8,
	&"recover": 5, &"hurt": 4, &"phase": 8, &"defeat": 10,
}
var failures := 0
var solo := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r103-jefes-%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	solo = args.has("solo")
	var first := int(args[0]) if not args.is_empty() else 1
	var last := int(args[1]) if args.size() > 1 and args[1].is_valid_int() else first
	if first < 1 or last > 7 or first > last:
		push_error("Intervalo de niveles R10.3 inválido")
		quit(1)
		return
	for level in range(first, last + 1):
		var crew := [{"profile": 1}]
		if not solo:
			crew.append({"profile": 2})
		campaign._load_level(level, {"crew": crew})
		await scene_changed
		await create_timer(1.8).timeout
		await verify_level(current_scene, level)
	print("R103_JEFES_FAILS ", failures)
	quit(int(failures != 0))


func verify_level(stage: Node, level: int) -> void:
	var boss = stage.get_node("GateGuard" if level == 1 else "Boss")
	var art := boss.get("visual_frames") as SpriteFrames
	check(art != null and boss.get("visual_sheet") == null, "arte nuevo %d" % level)
	if art == null:
		return
	var distinct := {}
	for clip in COUNTS:
		check(art.get_frame_count(clip) == COUNTS[clip], "%d cuadros de %s" % [level, clip])
		for index in art.get_frame_count(clip):
			var image := art.get_frame_texture(clip, index).get_image()
			check(image.detect_alpha() != Image.ALPHA_NONE, "%d transparencia %s/%d" % [level, clip, index])
			distinct[hash(image.get_data())] = true
	check(distinct.size() == 63, "63 cuadros distintos %d" % level)
	check(stage.crew.size() == (1 if solo else 2), "tamaño de equipo local %d" % level)
	var player = stage.crew[0]
	var ally = null if solo else stage.crew[1]
	place(player, boss.global_position + Vector2(-254, 0))
	if ally != null:
		place(ally, boss.global_position + Vector2(-315, 0))
	var origin: float = boss.global_position.x
	var alive := true
	var seen := {}
	for tick in 175:
		await process_frame
		seen[boss.active_clip] = true
		alive = alive and player.health > 0 and (ally == null or ally.health > 0)
	check(alive and boss.entry_shown, "entrada en presencia del equipo %d" % level)
	check(absf(origin - boss.global_position.x) > 1.0 and seen.has(&"move"), "desplazamiento %d" % level)
	check(seen.has(&"windup") and (seen.has(&"primary") or seen.has(&"secondary")), "aviso y ataque sincronizados %d" % level)
	await screenshot(level, "arena")
	var health: int = boss.hit_points
	boss.take_projectile_hit(1)
	await create_timer(0.05).timeout
	check(boss.hit_points == health - 1 and boss.active_clip == &"hurt", "daño y reacción %d" % level)
	boss.take_projectile_hit(int(ceil(boss.max_health * 0.44)))
	await create_timer(0.18).timeout
	check(boss.phase > 1 and boss.active_clip == &"phase", "transición de fase %d" % level)
	await screenshot(level, "fase")
	for tick in 420:
		await process_frame
		seen[boss.active_clip] = true
		if seen.has(&"primary") and seen.has(&"secondary"):
			break
	check(seen.has(&"primary") and seen.has(&"secondary"), "ataques principal y secundario %d (%s)" % [level, seen.keys()])
	if boss.phase_count == 3:
		var threshold := floori(boss.max_health * boss.final_phase_health)
		boss.take_projectile_hit(maxi(1, boss.hit_points - threshold))
		await create_timer(0.18).timeout
		check(boss.phase == 3 and boss.active_clip == &"phase", "tercera fase %d" % level)
	await create_timer(0.95).timeout
	boss.take_projectile_hit(1000)
	await create_timer(0.28).timeout
	check(boss.dying and boss.collision_layer == 0, "derrota y colisión retirada %d" % level)
	await screenshot(level, "derrota")
	await create_timer(0.52).timeout
	check(not is_instance_valid(boss), "fin de animación %d" % level)
	if level == 1:
		for guard_name in stage.exit_guards:
			var guard = stage.get_node_or_null(NodePath(guard_name))
			if is_instance_valid(guard):
				guard.take_projectile_hit(1000)
		await create_timer(1.0).timeout
		place(player, stage.level_goal.global_position + Vector2(0, -20))
		if ally != null:
			place(ally, stage.level_goal.global_position + Vector2(-45, -20))
	await create_timer(0.50).timeout
	check(stage.completed, "progresión conserva el resultado %d" % level)


func place(player: Node2D, at: Vector2) -> void:
	player.global_position = at
	player.set("velocity", Vector2.ZERO)
	player.emit_signal("repositioned")


func screenshot(level: int, caption: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var file := "res://Evidencia_R103_Jefes/%d-%s.png" % [level, caption]
		check(root.get_texture().get_image().save_png(file) == OK, "captura %s %d" % [caption, level])


func check(ok: bool, caption: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", caption)
