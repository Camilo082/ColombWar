extends SceneTree

var ammo_scene: PackedScene
var pickup_scene: PackedScene

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	failures += int(not ok)


func set_crew(campaign: Node, profiles: Array[int]) -> Node:
	var roster: Array[Dictionary] = []
	for id in profiles:
		roster.append({"profile": id})
	campaign._load_level(1, {"crew": roster})
	await scene_changed
	await create_timer(1.65).timeout
	return current_scene


func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://r151-suministros-%d.cfg" % OS.get_process_id()
	ammo_scene = load("res://scenes/AmmoBox.tscn")
	pickup_scene = load("res://scenes/Pickup.tscn")
	for id: int in [0, 1, 2, 4, 5]:
		var solo := await set_crew(campaign, [id])
		await test_pickup(solo, solo.crew[0])
		await test_balcony(solo, solo.crew[0], id)
	var coop := await set_crew(campaign, [0, 4])
	await test_pickup(coop, coop.crew[1])
	await test_archive(coop)
	print("R151_SUMINISTROS_CONGRESO_FAILS ", failures)
	if failures == 0:
		root.get_node("Sound").request_quit()
	else:
		quit(1)


func test_pickup(stage: Node, member: Node) -> void:
	member.set_physics_process(false)
	member.position = Vector2(1175, 420)
	member.health = member.max_health - 1
	member.hybrid.reserves[1] = 0
	member.hybrid.reserves[2] = 0
	var ammo = ammo_scene.instantiate()
	ammo.position = Vector2(1240, 420)
	var medkit = pickup_scene.instantiate()
	medkit.kind = 1
	medkit.position = Vector2(1310, 420)
	stage.add_child(ammo)
	stage.add_child(medkit)
	var expected := 0
	for slot in [1, 2]:
		var spec: Dictionary = member.hybrid.spec(slot)
		expected += mini(maxi(ammo.rounds, ceili(float(spec.capacity) * 0.65)), int(spec.reserve))
	await physics_frame
	member.position = ammo.position
	await create_timer(0.12).timeout
	check(ammo.collected and member.hybrid.reserves[1] + member.hybrid.reserves[2] == expected,
		"Munición recogida por %s con la cantidad de campaña" % member.profile.title)
	member.position = medkit.position
	await create_timer(0.12).timeout
	check(medkit.taken and member.health == member.max_health,
		"Botiquín recupera un corazón de %s" % member.profile.title)
	member.position = Vector2(1175, 420)
	await create_timer(0.32).timeout
	if is_instance_valid(ammo):
		ammo.queue_free()
	if is_instance_valid(medkit):
		medkit.queue_free()


func test_balcony(stage: Node, member: Node, id: int) -> void:
	member.set_physics_process(true)
	member.position = Vector2(5760, 320)
	member.velocity = Vector2.ZERO
	member.controls.remote = true
	member.controls.receive(0.0, 0.0, 0, 0)
	for _tick in 5:
		await physics_frame
	var balcony := stage.get_node("Platforms/BalconDeEmbajadores") as StaticBody2D
	var reached := false
	for tick in 61:
		var direction := 1.0 if member.position.x < 5900.0 else 0.0
		member.controls.receive(direction, 0.0, 1, 1 if tick == 0 else 0)
		await physics_frame
		for index in member.get_slide_collision_count():
			reached = reached or member.get_slide_collision(index).get_collider() == balcony
	check(reached, "Balcón alcanzable con un salto de %s (%d)" % [member.profile.title, id])


func test_archive(stage: Node) -> void:
	var first = stage.crew[0]
	var second = stage.crew[1]
	first.set_physics_process(false)
	second.set_physics_process(false)
	var cover = stage.get_node("PasoDeDuplicados/Frente")
	var camera = stage.get_node("LevelCamera")
	var fixed: Array[Node] = []
	for shelf in stage.get_node("Platforms").get_children():
		if shelf.get_meta("archivo", "") == "estante":
			fixed.append(shelf)
	var stable := true
	for x in [140, 1250, 2400, 3150, 3890, 4538, 5220, 5840, 6500, 7480, 7670, 6500, 5220, 4538, 3890, 3150, 2400, 1250, 140]:
		first.position = Vector2(x, 420)
		second.position = Vector2(x - 36, 420)
		camera._snap_to_target()
		await create_timer(0.26).timeout
		for shelf in fixed:
			var art := shelf.get_node("WalkableLedge") as Sprite2D
			stable = stable and art.is_visible_in_tree() and art.modulate.a == 1.0 and art.z_index == -2
			stable = stable and not shelf.get_node("CollisionShape2D").disabled
	check(stable and fixed.size() == 5, "Libreros fijos durante visita y regreso por las seis zonas")
	first.position = Vector2(4538, 420)
	second.position = Vector2(4498, 420)
	await create_timer(0.25).timeout
	first.position = Vector2(4820, 420)
	await create_timer(0.36).timeout
	check(is_equal_approx(cover.modulate.a, 0.45), "El pasadizo sigue revelado mientras queda J2")
	second.position = Vector2(4855, 420)
	await create_timer(0.36).timeout
	check(is_equal_approx(cover.modulate.a, 1.0), "El pasadizo recupera opacidad cuando salen ambos (%.2f)" % cover.modulate.a)
	var marker := stage.get_node("CheckpointGaleria/SpawnPoint") as Marker2D
	first.position = marker.global_position
	await create_timer(0.16).timeout
	check(first.respawn_point == marker and second.respawn_point == marker, "Punto de control compartido")
	second.resume_at_checkpoint(second.health)
	await create_timer(0.16).timeout
	check(second.position.distance_to(marker.global_position) < 60, "Reaparición conserva el punto de control")
