extends SceneTree

const LEVELS := [4, 6, 7]
const ACTORS := ["Articulado", "Despulpadora", "Coloso"]
const GATES := ["RejaTaller", "RejaBeneficio", "RejaComplejo"]
const NAMES := ["articulado", "despulpadora", "coloso"]
const COUNTS := {
	&"idle": 6, &"move": 8, &"windup": 6, &"primary": 8, &"secondary": 8,
	&"recover": 6, &"hurt": 4, &"phase": 8, &"defeat": 10,
}

var failures := 0
var capture := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r104-minijefes-%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 0
	var last := int(args[1]) if args.size() > 1 else 2
	var size := int(args[2]) if args.size() > 2 else 1
	capture = args.has("capturas") and DisplayServer.get_name() != "headless"
	if first < 0 or last >= LEVELS.size() or first > last or size not in [1, 2]:
		quit(1)
		return
	for index in range(first, last + 1):
		var crew := [{"profile": 1}]
		if size == 2:
			crew.append({"profile": 2})
		campaign._load_level(LEVELS[index], {"crew": crew})
		await scene_changed
		await create_timer(1.7).timeout
		await fight(current_scene, index, size)
	print("R104_MINIJEFES_FAILS ", failures)
	quit(int(failures != 0))


func fight(stage: Node, index: int, size: int) -> void:
	var boss = stage.get_node_or_null(ACTORS[index])
	var gate = stage.get_node_or_null(GATES[index])
	if not check(boss != null and gate != null, "minijefe y portón del nivel %d" % LEVELS[index]):
		return
	var art := boss.get("visual_frames") as SpriteFrames
	if not check(art != null and art.resource_path.begins_with("res://assets/enemy/r10/minibosses/"),
		"arte de " + NAMES[index]):
		return
	var unique := {}
	for clip in COUNTS:
		check(art.get_frame_count(clip) == COUNTS[clip], "%s / %s" % [NAMES[index], clip])
		for frame in art.get_frame_count(clip):
			var image := art.get_frame_texture(clip, frame).get_image()
			check(image.detect_alpha() != Image.ALPHA_NONE, "transparencia de %s / %s" % [NAMES[index], clip])
			unique[hash(image.get_data())] = true
	check(unique.size() == 64, "64 fotogramas independientes de " + NAMES[index])
	check(stage.crew.size() == size and boss.phase_count == 2 and not gate.barrier.disabled,
		"equipo de %d y portón cerrado de %s" % [size, NAMES[index]])

	var player = stage.crew[0]
	player.controls.remote = true
	player.hybrid.set_secondary(7)
	player.hybrid.mode = 2
	player.facing = 1.0
	place(player, boss.position.x - 210.0)
	if size == 2:
		place(stage.crew[1], boss.position.x - 292.0)
	var starting_health: int = player.health
	var origin: float = boss.position.x
	var initial_hp: int = boss.hit_points
	var seen := {}
	var checked_guard := false
	for tick in 310:
		await process_frame
		seen[boss.active_clip] = true
		if boss.active_clip == &"windup" and not checked_guard:
			checked_guard = true
			boss.take_projectile_hit(1)
			check(boss.blocks_projectile(player.global_position) and boss.hit_points == initial_hp,
				"blindaje durante aviso de " + NAMES[index])
			await shot(index, "aviso")
		if boss.active_clip == &"recover":
			await wait_frames(18)
			break
	check(boss.entry_shown and absf(origin - boss.position.x) > 1.0 and seen.has(&"move"),
		"entrada y desplazamiento de " + NAMES[index])
	check(checked_guard and starting_health > player.health and seen.has(&"secondary"),
		"ataque de área y daño real de " + NAMES[index])
	check(boss.attack == boss.Attack.RECOVERY and not boss.blocks_projectile(player.global_position),
		"ventana vulnerable de " + NAMES[index])
	await shot(index, "nucleo")

	place(player, boss.position.x - 144.0)
	player.facing = 1.0
	var starting_shots: int = player.shots_fired
	# The pistol accumulates fractional damage. Two hits make one whole point.
	for attempt in 2:
		player.controls.receive(0.0, 0.0, 2, 2)
		await wait_frames(2)
		player.controls.receive(0.0, 0.0, 0, 0)
		for tick in 24:
			await process_frame
			if boss.active_clip == &"hurt" and not seen.has(&"hurt"):
				await shot(index, "dano")
			seen[boss.active_clip] = true
	check(boss.hit_points == initial_hp - 1 and seen.has(&"hurt") and player.shots_fired == starting_shots + 2,
		"impacto de pistola de %s (PV %d→%d, disparos %d, jugador %s, minijefe %s, poses %s)"
		% [NAMES[index], initial_hp, boss.hit_points, player.shots_fired,
			player.position, boss.position, seen.keys()])
	var threshold := floori(boss.max_health * boss.second_phase_health)
	boss.take_projectile_hit(maxi(1, boss.hit_points - threshold))
	await wait_frames(12)
	check(boss.phase == 2 and boss.active_clip == &"phase", "transición de " + NAMES[index])
	await shot(index, "fase")
	for tick in 360:
		await process_frame
		seen[boss.active_clip] = true
		if seen.has(&"primary") and boss.active_clip == &"recover":
			break
	check(seen.has(&"primary"), "ataque de proyectil de " + NAMES[index])
	var defeats := [0]
	boss.defeated.connect(func(): defeats[0] += 1)
	boss.take_projectile_hit(1000)
	await wait_frames(15)
	check(boss.dying and boss.collision_layer == 0 and boss.active_clip == &"defeat",
		"derrota sin colisiones de " + NAMES[index])
	await shot(index, "derrota")
	await create_timer(1.1).timeout
	check(defeats[0] == 1 and not is_instance_valid(boss), "señal de derrota única de " + NAMES[index])
	check(not is_instance_valid(gate) or gate.barrier.disabled, "progresión abre el portón de " + NAMES[index])
	check(not stage.completed and is_instance_valid(stage.finish_enemy),
		"progresión conserva al jefe principal del nivel %d" % LEVELS[index])


func place(player: Node2D, x: float) -> void:
	player.global_position = Vector2(x, 420.0)
	player.set("velocity", Vector2.ZERO)
	player.emit_signal("repositioned")


func wait_frames(count: int) -> void:
	for frame in count:
		await process_frame


func shot(index: int, label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var file := "res://Evidencia_R104_Minijefes/%s-%s.png" % [NAMES[index], label]
		check(root.get_texture().get_image().save_png(file) == OK, "captura " + file)


func check(ok: bool, label: String) -> bool:
	if not ok:
		print("FAIL ", label)
		failures += 1
	return ok
