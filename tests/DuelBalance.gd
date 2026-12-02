extends Node

const WeaponCatalog = preload("res://scripts/WeaponCatalog.gd")

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> void:
	print(("PASS " if condition else "FAIL ") + caption)
	failures += int(not condition)


func _run() -> void:
	var tree := get_tree()
	Campaign.duel_lives = 1
	Campaign.duel_loadout = 0
	get_window().size = Vector2i(960, 540)
	Campaign.duel_profiles = [1, 2]
	Campaign.duel_stage = 0
	Campaign.duel_time = 120
	Campaign.duel_round_wins[0] = 0
	Campaign.duel_round_wins[1] = 0
	tree.current_scene = null
	tree.change_scene_to_file("res://scenes/DuelArena.tscn")
	await tree.scene_changed
	var arena = tree.current_scene
	await tree.create_timer(1.45).timeout

	var petro = arena.crew[0]
	var uribe = arena.crew[1]
	_check(petro.profile.title == "Petro" and uribe.profile.title == "Uribe", "Reparto Petro contra Uribe")
	_check(petro.max_health == 4 and uribe.max_health == 4 and petro.health == 4 and uribe.health == 4,
		"Salud competitiva nivelada a cuatro corazones")
	_check(petro.base_weapon == WeaponCatalog.PISTOL and uribe.base_weapon == WeaponCatalog.PISTOL,
		"Carga competitiva fija con pistola")
	_check(petro.special_ammo == 0 and uribe.special_ammo == 0 and petro.grenades == 0 and uribe.grenades == 0,
		"Sin munición especial ni granadas de campaña")
	_check(petro.controls != uribe.controls and petro.controls.competitive and uribe.controls.competitive,
		"Controles independientes con reparto competitivo")
	_check(is_equal_approx(petro._bounded_direction(1.0), 1.0) and is_equal_approx(uribe._bounded_direction(-1.0), -1.0),
		"El avance no se frena por proximidad entre combatientes")
	var weapon: int = petro.base_weapon
	petro._cycle_weapon()
	_check(petro.base_weapon == weapon, "El cambio de arma no entrega armas de campaña")

	petro.controls.remote = true
	var before_shots: int = petro.shots_fired
	petro.controls.receive(1.0, 0.0, 2, 2, false)
	await tree.create_timer(0.045).timeout
	_check(petro.shots_fired == before_shots and petro.duel_attack_kind == 1,
		"El botón de disparo se convierte en golpe ligero en versus")
	petro.controls.receive(0.0, 0.0, 0, 0, false)
	await tree.create_timer(0.50).timeout
	petro.controls.receive(0.0, 0.0, 1, 1, false)
	await tree.create_timer(0.12).timeout
	_check(petro.velocity.y < 0.0, "El salto responde en el duelo")
	petro.controls.receive(0.0, 0.0, 3, 2, false)
	await tree.create_timer(0.04).timeout
	_check(not petro.is_on_floor() and petro.duel_attack_kind == 3 and petro.shots_fired == before_shots,
		"El ataque aéreo no genera proyectiles")
	petro.controls.receive(0.0, 0.0, 0, 0, false)
	await tree.create_timer(0.90).timeout
	petro.global_position = Vector2(600, 420)
	uribe.global_position = Vector2(800, 420)
	petro.facing = 1.0
	var rival_health: int = uribe.health
	await tree.create_timer(0.10).timeout
	petro.controls.receive(0.0, 0.0, 2, 2, false)
	await tree.create_timer(0.45).timeout
	_check(uribe.health == rival_health and uribe.partial_damage_fifths == 0.0 and petro.shots_fired == before_shots,
		"Fuera de alcance, el golpe no hace daño ni dispara")
	petro.controls.receive(0.0, 0.0, 0, 0, false)
	uribe.health = 3
	uribe.partial_damage_fifths = 0.0
	uribe.damage_cooldown = 0.0

	petro.global_position = Vector2(600, 420)
	uribe.global_position = Vector2(680, 420)
	petro.duel_slow_left = 0.0
	uribe.duel_slow_left = 0.0
	await tree.create_timer(0.10).timeout
	petro.activate_ability()
	await tree.create_timer(0.12).timeout
	_check(uribe.duel_slow_left > 0.0, "La onda de Petro ralentiza al rival")

	uribe.activate_ability()
	await tree.create_timer(0.12).timeout
	_check(uribe.skill_adapter.active_left > 0.0 and uribe.skill_adapter.active_left <= 3.01,
		"El escudo de Uribe dura tres segundos en el duelo")
	petro.health = 3
	petro.partial_damage_fifths = 0.0
	petro.damage_cooldown = 0.0
	uribe.health = 3
	uribe.partial_damage_fifths = 0.0
	uribe.damage_cooldown = 0.0
	uribe.apply_rival_hit(0, 1)
	await tree.create_timer(0.12).timeout
	_check(uribe.health == 3 and uribe.partial_damage_fifths > 0.0,
		"El escudo reduce el daño recibido")
	_check(petro.health == 2, "La contra de Uribe devuelve un solo corazón")

	Campaign.duel_round_wins[0] = 0
	Campaign.duel_round_wins[1] = 0
	uribe.health = 0
	arena._on_health_changed(0)
	await tree.create_timer(0.20).timeout
	_check(Campaign.duel_round_wins == [1, 0], "El K.O. concede la ronda al rival sano")
	await tree.scene_changed
	arena = tree.current_scene
	await tree.create_timer(1.45).timeout
	_check(Campaign.duel_round_wins == [1, 0], "La ronda siguiente conserva el marcador")

	arena.crew[0].health = 0
	arena.crew[1].health = 0
	arena._on_health_changed(0)
	await tree.create_timer(0.20).timeout
	_check(Campaign.duel_round_wins == [1, 0], "Dos K.O. simultáneos no reparten la ronda")
	await tree.scene_changed
	arena = tree.current_scene
	await tree.create_timer(1.45).timeout

	arena.crew[0].health = 2
	arena.crew[1].health = 1
	arena.remaining = 0.0
	arena._process(0.016)
	await tree.create_timer(1.75).timeout
	_check(Campaign.duel_round_wins == [2, 0] and arena.state == 3,
		"El tiempo agota la ronda y dos victorias cierran el combate")

	arena._restart()
	await tree.scene_changed
	arena = tree.current_scene
	await tree.create_timer(1.45).timeout
	_check(Campaign.duel_round_wins == [0, 0] and arena.crew[0].max_health == 4,
		"La revancha reinicia el marcador y la salud")

	Campaign.duel_profiles = [0, 2]
	Campaign.restart_duel()
	await tree.scene_changed
	arena = tree.current_scene
	await tree.create_timer(1.45).timeout
	_check(arena.crew[0].profile.title == "Abelardo" and arena.crew[1].profile.title == "Uribe",
		"Abelardo contra Uribe carga con la misma base competitiva")
	arena.crew[0].activate_ability()
	await tree.create_timer(0.12).timeout
	_check(arena.crew[0].firmes_left > 0.0, "La habilidad de Abelardo sigue activa en el duelo")

	Campaign.duel_profiles = [0, 1]
	Campaign.restart_duel()
	await tree.scene_changed
	arena = tree.current_scene
	await tree.create_timer(1.45).timeout
	_check(arena.crew[0].profile.title == "Abelardo" and arena.crew[1].profile.title == "Petro"
		and arena.crew[0].max_health == 4 and arena.crew[1].max_health == 4,
		"Abelardo contra Petro cierra las tres combinaciones")

	tree.current_scene.queue_free()
	if Sound.fade and Sound.fade.is_valid():
		Sound.fade.kill()
	for player in Sound.music_players:
		player.stop()
		player.stream = null
	await tree.create_timer(0.25).timeout
	print("DUELO_BALANCE ", failures)
	tree.quit(int(failures > 0))
