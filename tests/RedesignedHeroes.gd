extends Node

const Roster := preload("res://scripts/Roster.gd")
const LEVEL := preload("res://scenes/Main.tscn")
const SELECTOR := preload("res://scenes/CharacterSelect.tscn")
const CLIPS := [&"idle", &"walk", &"run", &"jump", &"fall", &"land", &"shoot", &"run_shoot", &"hurt",
	&"death", &"victory", &"special", &"throw", &"melee", &"respawn"]

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	failures += int(not condition)


func _run() -> void:
	var selector := SELECTOR.instantiate()
	var slots := [0, 1, 2]
	if "petro-only" in OS.get_cmdline_user_args():
		slots = [1]
	for slot in slots:
		var profile = Roster.profile(slot)
		var portrait: Texture2D = selector._portrait(slot, profile)
		_check(portrait.resource_path.ends_with("/premium_portrait.png") and portrait.get_size() == Vector2(128,128), "%s: retrato del selector" % profile.title)
		Campaign.pending_resume = {"crew": [{"profile": slot}]}
		var stage := LEVEL.instantiate()
		add_child(stage)
		await get_tree().create_timer(0.32).timeout
		var hero = stage.player
		var frames: SpriteFrames = hero.sprite.sprite_frames
		_check(hero.profile_index == slot and frames.resource_path.ends_with("/PremiumFrames.tres") and hero.sprite.scale == Vector2.ONE,
			"%s: atlas de 80 px en El Congreso con escala física conservada" % profile.title)
		var valid := true
		for clip in CLIPS:
			valid = valid and frames.has_animation(clip) and frames.get_frame_count(clip) >= (1 if clip == &"land" else 2)
			for frame in frames.get_frame_count(clip):
				var sprite: AtlasTexture = frames.get_frame_texture(clip, frame)
				var image := sprite.atlas.get_image().get_region(Rect2i(sprite.region))
				var bounds := image.get_used_rect()
				valid = valid and image.get_size() == Vector2i(80, 80) and bounds.has_area() and Rect2i(2,2,76,76).encloses(bounds)
				if clip in [&"idle", &"shoot", &"death"]:
					valid = valid and bounds.end.y == 74
		_check(valid, "%s: márgenes transparentes de los fotogramas y suelo alineado" % profile.title)
		hero.velocity.x = 40.0
		hero._play_movement_animation()
		_check(hero.sprite.animation == &"walk", "%s: marcha a baja velocidad" % profile.title)
		hero.velocity.x = hero.move_speed
		hero._play_movement_animation()
		_check(hero.sprite.animation == &"run", "%s: carrera a velocidad normal" % profile.title)
		hero.velocity = Vector2(0, -100)
		hero._play_movement_animation()
		_check(hero.sprite.animation == &"jump", "%s: pose de salto" % profile.title)
		hero.velocity = Vector2.ZERO
		hero._shoot()
		hero._play_action(&"shoot")
		_check(hero.recoil_time > 0.0 and hero.sprite.animation == &"shoot", "%s: dispara y activa retroceso" % profile.title)
		if slot == 0:
			_check(hero.weapon_rig.visible and hero.muzzle_point.is_inside_tree(), "Abelardo dispara con el fusil articulado")
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				_check(get_viewport().get_texture().get_image().save_png("res://.prototype-verification/abelardo-premium-disparo.png") == OK,
					"Abelardo: captura del punto de disparo")
		await get_tree().create_timer(0.25).timeout
		hero.activate_ability()
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(hero.sprite.animation == &"special" and (hero.firmes_left > 0.0 if slot == 0 else hero.ability_left > 0.0),
			"%s: habilidad existente activa la nueva pose" % profile.title)
		if DisplayServer.get_name() != "headless":
			await get_tree().create_timer(0.12).timeout
			await RenderingServer.frame_post_draw
			var path := "res://.prototype-verification/%s-premium-partida.png" % String(profile.title).to_lower()
			_check(get_viewport().get_texture().get_image().save_png(path) == OK, "%s: captura de partida" % profile.title)
		await get_tree().create_timer(0.48).timeout
		hero.take_contact_damage()
		_check(hero.sprite.animation == &"hurt", "%s: recibe daño" % profile.title)
		if slot == 2:
			_check(hero.skill_adapter.effect.counter_flash > 0.0, "El impacto activa el destello del escudo de Uribe")
		hero.play_victory(false)
		_check(hero.sprite.animation == &"victory", "%s: pose de victoria" % profile.title)
		hero.health = 1
		hero.damage_cooldown = 0.0
		hero.shield_left = 0.0
		hero._lose_heart()
		_check(hero.sprite.animation == &"death", "%s: pose de derrota" % profile.title)
		stage.queue_free()
		await get_tree().process_frame
	selector.free()
	_check(ResourceLoader.exists("res://assets/characters/abelardo/ApprovedFrames.tres")
		and ResourceLoader.exists("res://assets/characters/petro/RedesignedFrames.tres")
		and ResourceLoader.exists("res://assets/characters/uribe/RedesignedFrames.tres"), "Los tres atlas anteriores se conservan")
	print("PROTAGONISTAS ", failures)
	get_tree().quit(int(failures > 0))
