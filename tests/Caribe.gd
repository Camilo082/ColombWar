extends Node

var failures := 0

func _ready() -> void:
	run.call_deferred()

func check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1

func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/" + name + ".png")

func run() -> void:
	Campaign.save_path = "res://.prototype-verification/caribe-%d.cfg" % Time.get_ticks_usec()
	var old := ConfigFile.new()
	old.set_value("progress","version",2)
	old.set_value("progress","unlocked_level",4)
	old.set_value("progress","campaign_cleared",true)
	check(old.save(Campaign.save_path) == OK,"Guardado previo de prueba")
	Campaign.load_progress()
	check(Campaign.unlocked_level == 5 and not Campaign.campaign_cleared,"Migración N4 → N5")
	Campaign.requested_level = 5
	var menu = preload("res://scenes/MainMenu.tscn").instantiate()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(menu)
	menu._on_select_pressed()
	check(menu.level_page.markers.size() == Campaign.LEVELS.size() and not menu.level_page.play.disabled,"Mapa habilita N5")
	menu.queue_free()
	await get_tree().process_frame
	var stage = preload("res://scenes/Level5.tscn").instantiate()
	add_child(stage)
	await get_tree().physics_frame
	for profile in 3:
		stage.player.set_profile(profile,false)
		check(stage.player.profile_index == profile and stage.player.health > 0,"Perfil %d" % profile)
	await get_tree().create_timer(0.7).timeout
	var grounded_count := 0
	for lookout in range(14):
		var actor = stage.get_node('Vigía%d' % lookout)
		if not actor.settle_on_terrain:
			check(actor.scene_file_path.ends_with("FlyingEnemy.tscn"),"Vuelo conservado " + String(actor.name))
			continue
		stage.player.global_position = actor.global_position + Vector2(-110,0)
		stage.get_node("LevelCamera")._snap_to_target()
		await get_tree().create_timer(0.14).timeout
		var toes: Vector2 = actor.global_position + Vector2(0,actor._foot_offset())
		var probe := PhysicsRayQueryParameters2D.create(toes-Vector2(0,5),toes+Vector2(0,5),8)
		var hit = actor.get_world_2d().direct_space_state.intersect_ray(probe)
		var texture: Texture2D = actor.sprite.texture
		var opaque_bottom := texture.get_image().get_used_rect().end.y - texture.get_height() * 0.5
		var drawn_toe: float = actor.sprite.global_position.y + opaque_bottom * actor.sprite.scale.y
		check(is_instance_valid(actor.foot_support) and not hit.is_empty() and absf(hit.position.y-toes.y) < 1.0
			and absf(drawn_toe-toes.y) <= 1.0, "Colisión y pies de " + String(actor.name))
		await capture("caribe-apoyo-" + String(actor.name))
		grounded_count += 1
	check(grounded_count == 12,"Los doce vigías terrestres")
	var lift: Node2D = stage.get_node("Grúa0")
	var start: Vector2 = lift.position
	await get_tree().create_timer(0.35).timeout
	check(lift.position.distance_to(start) > 0.5,"Plataforma se mueve")
	stage.get_node("Checkpoint2")._on_body_entered(stage.player)
	check(Campaign.has_saved_run() and Campaign.saved_run.checkpoint.contains("Checkpoint2") and stage.get_node("Checkpoint2").get_child_count() == 2,"Checkpoint invisible y persistido")
	stage.get_node("Puesto0").take_projectile_hit(99)
	await get_tree().process_frame
	check(stage.removed_objects.has("Puesto0"),"Puesto destruye y progresa objetivo")
	for x in [180,2530,4590,8520,13310,16250]:
		stage.player.global_position = Vector2(x,418)
		stage.get_node("LevelCamera")._snap_to_target()
		await get_tree().create_timer(0.18).timeout
		await capture("caribe-corregido-%d" % x)
	var plaza = stage.get_node("PlazaDelDiscurso")
	var boss = stage.finish_enemy
	check(not plaza.entered and not boss.entry_shown and stage.get_node("LevelCamera").limit_right == 16600,"La cámara del recorrido excluye la plaza")
	stage.player.global_position = Vector2(16498,420)
	await get_tree().create_timer(0.30).timeout
	check(plaza.entered and not plaza.combat_ready and not plaza.skippable,"Primera entrada y cierre")
	check(not plaza.get_node("GateLeft/CollisionShape2D").disabled and stage.player.global_position.x >= 16704 and stage.get_node("LevelCamera").limit_left == 16600,"Cruce bajo cortina y cámara confinada")
	await capture("plaza-introduccion")
	await get_tree().create_timer(3.4).timeout
	check(plaza.combat_ready and boss.entry_shown and Campaign.plaza_intro_seen,"Activación del enfrentamiento")
	check(Campaign.saved_run.checkpoint.contains("CheckpointArena"),"Reaparición en la plaza")
	boss.set_physics_process(false)
	for expected_phase in [1,2,3]:
		boss.restore_health([42,24,10][expected_phase-1])
		boss.attack = boss.Attack.RECOVERY
		boss._physics_process(0.0)
		check(boss.art.sprite_frames.resource_path.ends_with("MegafonoF%d.tres" % expected_phase),"Forma F%d" % expected_phase)
		var first_pattern: Array = boss._pattern()
		check(first_pattern != boss._pattern(),"Patrones variados F%d" % expected_phase)
		if expected_phase == 3 and DisplayServer.get_name() != "headless":
			await get_tree().create_timer(3.85).timeout
		await capture("plaza-fase-%d" % expected_phase)
	boss.restore_health(10)
	for profile in 3:
		stage.player.set_profile(profile,false)
		boss.attack = boss.Attack.RECOVERY
		boss.hit_cooldown = 0
		var prior_hp: int = boss.hit_points
		boss.take_projectile_hit(stage.player.profile.power)
		check(boss.hit_points < prior_hp,"Daño base de %s" % stage.player.profile.title)
	boss.attack = boss.Attack.RECOVERY
	boss.hit_cooldown = 0
	boss.take_projectile_hit(99)
	await get_tree().create_timer(2.15).timeout
	check(stage.completed and Campaign.unlocked_level == 6 and stage.boss_reward == 15000,"Victoria y recompensa final")
	var points: int = Campaign.total_points
	Campaign.award(5,"boss",15000)
	check(Campaign.total_points == points,"Premio único al repetir el evento")
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	stage = preload("res://scenes/Level5.tscn").instantiate()
	add_child(stage)
	stage.player.global_position = Vector2(16498,420)
	await get_tree().create_timer(0.25).timeout
	plaza = stage.get_node("PlazaDelDiscurso")
	check(plaza.skippable,"Introducción omisible en el segundo intento")
	var skip := InputEventAction.new()
	skip.action = &"jump"
	skip.pressed = true
	plaza._input(skip)
	check(plaza.combat_ready,"Omitir llega al combate")
	stage.get_node("AltavozIzquierdo").take_projectile_hit(99)
	await get_tree().create_timer(0.15).timeout
	check(not stage.has_node("AltavozIzquierdo"),"Altavoz destruible")
	stage.queue_free()
	await get_tree().process_frame
	for index in 4:
		stage = load(Campaign.LEVELS[index]).instantiate()
		add_child(stage)
		if index == 3:
			check(stage.has_node("CampaignArt/Cerros"), "Frente de Bogotá integrado")
		else:
			var art: Sprite2D = stage.get_node("CongressPresentation/InstitutionalArchitecture/PortadaDelCondor") if index == 0 else stage.get_node("CampaignArt/Far").get_child(0)
			check(art.texture != null, "Panorama de N%d integrado" % (index+1))
		await get_tree().create_timer(0.18).timeout
		await capture("panorama-n%d" % (index+1))
		if index == 3:
			check(stage.level_goal.next_stage_available and stage.level_goal.get_node("Overlay/NextButton").visible,"N4 ofrece paso al Caribe")
		stage.queue_free()
		await get_tree().process_frame
	print("CARIBE ",failures)
	get_tree().quit(1 if failures else 0)
