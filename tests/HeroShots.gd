extends Node

const LEVEL := preload("res://scenes/Main.tscn")
const Bullet := preload("res://scripts/Projectile.gd")

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	failures += int(not condition)


func _run() -> void:
	Campaign.pending_resume = {"crew": [{"profile": 1}]}
	var stage := LEVEL.instantiate()
	add_child(stage)
	await get_tree().create_timer(0.36).timeout
	var hero = stage.player
	# Esta suite prueba el armamento clásico. R8Campana cubre la ruta híbrida por defecto.
	hero.set_campaign_hybrid(false)
	hero.set_physics_process(false)
	hero.controls.remote = true
	hero.base_weapon = 1 # Ejecuta los cinco perdigones de la escopeta, incluso con armería inicial.
	var start: Vector2 = hero.position
	for side: float in [1.0, -1.0]:
		hero.controls.remote_move = side
		var all_frames_match := true
		for frame in hero.PETRO_RUN_BARRELS.size():
			hero.position = start
			hero.velocity = Vector2(190.0 * side, 0)
			hero.rapid_cooldown = 0.0
			hero.recoil_time = 0.0
			hero.fire_buffer_left = 0.085
			hero.sprite.play(&"run")
			hero.sprite.set_frame_and_progress(frame, 0.25)
			hero.controls.remote_tick = Time.get_ticks_msec()
			hero._physics_process(1.0 / 60.0)
			var barrel: Vector2 = _visible_barrel(hero)
			var pellets := 0
			for child in stage.get_children():
				if child is Bullet and child.source_player == hero and not child.is_queued_for_deletion():
					pellets += 1
					all_frames_match = all_frames_match and child.global_position.is_equal_approx(barrel) and child.direction == side
					if frame < 5:
						child.queue_free()
			all_frames_match = all_frames_match and pellets == 5 and hero.sprite.animation == &"run_shoot" and hero.sprite.frame == frame
			all_frames_match = all_frames_match and hero.muzzle.visible and hero.muzzle.global_position.is_equal_approx(barrel)
		hero.controls.remote_move = 0.0
		var direction := "derecha" if side > 0.0 else "izquierda"
		_check(all_frames_match, "Petro: el proyectil y el destello coinciden con los seis fotogramas hacia la " + direction)
		if DisplayServer.get_name() != "headless":
			hero.sprite.pause()
			await _capture("petro-canon-" + direction)
		for child in stage.get_children():
			if child is Bullet and child.source_player == hero:
				child.queue_free()
		await get_tree().process_frame
	stage.queue_free()
	await get_tree().process_frame
	await _abelardo()
	for slot in range(3):
		await _airborne(slot)
	await _impact()
	print("DISPAROS ", failures)
	get_tree().quit(int(failures > 0))


func _abelardo() -> void:
	Campaign.pending_resume = {"crew": [{"profile": 0}]}
	var stage := LEVEL.instantiate()
	add_child(stage)
	await get_tree().create_timer(0.34).timeout
	var hero = stage.player
	# Esta suite prueba el armamento clásico. R8Campana cubre la ruta híbrida por defecto.
	hero.set_campaign_hybrid(false)
	var stills: SpriteFrames = hero.sprite.sprite_frames
	var clean := true
	for frame in stills.get_frame_count(&"shoot"):
		var texture := stills.get_frame_texture(&"shoot", frame) as AtlasTexture
		var bounds := texture.atlas.get_image().get_region(Rect2i(texture.region)).get_used_rect()
		clean = clean and texture.atlas.resource_path.ends_with("/disparo_estatico.png")
		clean = clean and bounds.end.y == 74 and Rect2i(2, 2, 76, 76).encloses(bounds)
	_check(clean, "Abelardo: atlas exclusivo, sin recortes y con los pies anclados")
	hero.fire_buffer_left = 0.085
	await get_tree().physics_frame
	await get_tree().process_frame
	_check(hero.sprite.animation == &"shoot" and hero.weapon_rig.visible, "Abelardo: la partida usa la pose estática y su fusil")
	if DisplayServer.get_name() != "headless":
		await _capture("abelardo-disparo-estatico")
	hero.set_physics_process(false)
	var both_sides := true
	for side: float in [1.0, -1.0]:
		hero.facing = side
		hero.sprite.flip_h = side < 0.0
		for clip in [&"idle", &"run", &"run_shoot", &"jump", &"fall", &"shoot"]:
			hero.sprite.play(clip)
			for frame in stills.get_frame_count(clip):
				hero.sprite.set_frame_and_progress(frame, 0)
				hero.recoil_time = 0.0
				hero._sync_weapon(0, Vector2(side, 0))
				var row := int(hero.hands_art.region_rect.position.y / 80)
				var column := int(hero.hands_art.region_rect.position.x / 80)
				var palm: Vector2 = hero._frame_pixel(hero.ABELARDO_HANDS[row][column])
				both_sides = both_sides and hero.hands_art.visible and hero.hands_art.flip_h == hero.sprite.flip_h
				both_sides = both_sides and hero.hands_art.scale == hero.sprite.scale
				both_sides = both_sides and (hero.weapon_rig.transform * hero.FOREGRIP).is_equal_approx(palm)
				if DisplayServer.get_name() != "headless" and frame == 3 and clip in [&"run_shoot", &"shoot"]:
					hero.sprite.pause()
					await _capture("abelardo-agarre-%s-%s" % [clip, "derecha" if side > 0.0 else "izquierda"])
	_check(both_sides, "Abelardo: guantes y empuñadura coinciden en las poses revisadas de ambos lados")
	stage.queue_free()
	await get_tree().process_frame


func _visible_barrel(hero: Node2D) -> Vector2:
	return hero.muzzle_point.global_position if hero.weapon_rig.visible else hero.barrel_tip_art.global_position


func _capture(caption: String) -> void:
	await RenderingServer.frame_post_draw
	_check(get_viewport().get_texture().get_image().save_png("res://.prototype-verification/%s.png" % caption) == OK,
		"Captura " + caption)


func _airborne(slot: int) -> void:
	Campaign.pending_resume = {"crew": [{"profile": slot}]}
	var stage := LEVEL.instantiate()
	add_child(stage)
	await get_tree().create_timer(0.34).timeout
	var hero = stage.player
	# Esta suite prueba el armamento clásico. R8Campana cubre la ruta híbrida por defecto.
	hero.set_campaign_hybrid(false)
	hero.set_physics_process(false)
	hero.controls.remote = true
	var start: Vector2 = hero.position + Vector2(210, -105)
	var original_scale: Vector2 = hero.sprite.scale
	var frames: SpriteFrames = hero.sprite.sprite_frames
	var uniform := true
	for clip in [&"idle", &"run", &"jump", &"fall", &"shoot"]:
		for index in frames.get_frame_count(clip):
			uniform = uniform and frames.get_frame_texture(clip, index).get_size() == Vector2(80, 80)
	_check(uniform, "%s: mismo lienzo de 80 px entre reposo, carrera, salto y disparo" % hero.profile.title)
	for clip: StringName in [&"jump", &"fall"]:
		for side: float in [1.0, -1.0]:
			hero.controls.remote_move = side
			var aligned := true
			for index in frames.get_frame_count(clip):
				hero.position = start
				hero.velocity = Vector2(105 * side, -205 if clip == &"jump" else 155)
				hero.rapid_cooldown = 0.0
				hero.recoil_time = 0.0
				hero.fire_buffer_left = 0.085
				hero.sprite.play(clip)
				hero.sprite.set_frame_and_progress(index, 0.25)
				hero.controls.remote_tick = Time.get_ticks_msec()
				hero._physics_process(1.0 / 60.0)
				var barrel: Vector2 = _visible_barrel(hero)
				var pellets := 0
				for child in stage.get_children():
					if child is Bullet and child.source_player == hero and not child.is_queued_for_deletion():
						pellets += 1
						aligned = aligned and child.direction == side and child.global_position.is_equal_approx(barrel)
						aligned = aligned and child.get_node("Body") is Sprite2D
						if index + 1 < frames.get_frame_count(clip):
							child.queue_free()
				aligned = aligned and pellets > 0 and hero.sprite.scale == original_scale
				aligned = aligned and hero.sprite.animation == clip and hero.sprite.frame == index
				aligned = aligned and hero.muzzle.visible and hero.muzzle.global_position.is_equal_approx(barrel)
			hero.controls.remote_move = 0.0
			var orientation := "derecha" if side > 0.0 else "izquierda"
			_check(aligned, "%s: %s hacia %s conserva escala y todos los disparos parten del cañón" % [hero.profile.title, clip, orientation])
			if DisplayServer.get_name() != "headless" and (side > 0.0) == (clip == &"jump"):
				hero.sprite.pause()
				await _capture("%s-%s-%s" % [String(hero.profile.title).to_lower(), clip, orientation])
			for child in stage.get_children():
				if child is Bullet and child.source_player == hero:
					child.queue_free()
			await get_tree().process_frame
	stage.queue_free()
	await get_tree().process_frame


func _impact() -> void:
	Campaign.pending_resume = {"crew": [{"profile": 0}]}
	var stage := LEVEL.instantiate()
	add_child(stage)
	await get_tree().create_timer(0.34).timeout
	var hero = stage.player
	# Esta suite prueba el armamento clásico. R8Campana cubre la ruta híbrida por defecto.
	hero.set_campaign_hybrid(false)
	hero.controls.remote = true
	hero.controls.remote_aim = 1.0
	hero.controls.remote_tick = Time.get_ticks_msec()
	hero.fire_buffer_left = 0.085
	var spark: Sprite2D
	for tick in 14:
		await get_tree().physics_frame
		for child in stage.get_children():
			if child is Sprite2D and child.texture and child.texture.resource_path.ends_with("/hd/impact.png"):
				spark = child
				break
		if spark:
			break
	hero.controls.remote_aim = 0.0
	_check(is_instance_valid(spark), "Una colisión del proyectil genera la chispa de impacto")
	if is_instance_valid(spark) and DisplayServer.get_name() != "headless":
		await _capture("pulido-impacto")
	stage.queue_free()
	await get_tree().process_frame
