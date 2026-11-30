extends SceneTree

var fails := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func tap(actor: Node, mask: int, aim := 0.0) -> void:
	actor.controls.receive(0, aim, mask, mask)
	await create_timer(0.07).timeout
	actor.controls.receive(0, 0, 0, 0)
	await create_timer(0.13).timeout

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.equipped_primary = &"pistol"
	campaign.start_training()
	await scene_changed
	await create_timer(1.4).timeout
	check(current_scene.crew[0].hybrid.mode == 2, "Entrenamiento respeta la pistola equipada en el mercado")
	campaign.duel_training = false
	change_scene_to_file("res://scenes/Main.tscn")
	await scene_changed
	await create_timer(1.4).timeout
	var actor = current_scene.player
	actor.controls.remote = true
	var old_frames = actor.sprite.sprite_frames
	var old_hp: int = actor.health
	var old_base: int = actor.base_weapon
	await tap(actor,8,-1)
	check(actor.campaign_hybrid and actor.sprite.sprite_frames != old_frames, "Activa atlas y controlador híbrido en campaña")
	await tap(actor,8)
	var shots: int = actor.shots_fired
	await tap(actor,2)
	check(actor.shots_fired > shots and actor.hybrid.magazines[1] == 5, "Rifle de campaña consume munición")
	check(actor.weapon_title().contains("5/18") and actor.weapon_texture() != null, "HUD de campaña presenta equipo y munición activos")
	await create_timer(0.6).timeout
	await tap(actor,8,-1)
	check(not actor.campaign_hybrid and actor.sprite.sprite_frames == old_frames and actor.base_weapon == old_base and actor.health == old_hp,"Recupera equipo y salud de campaña")
	print("R8_CAMPANA_FAILS ",fails)
	quit(int(fails>0))
