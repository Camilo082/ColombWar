extends SceneTree
const Loadout := preload("res://scripts/HybridLoadout.gd")
var fails := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	fails += int(not ok)
func wait(seconds: float) -> void:
	await create_timer(seconds).timeout
func tap(member: Node, mask: int, aim: float = 0.0) -> void:
	member.controls.receive(0.0, aim, mask, mask)
	await wait(0.06)
	member.controls.receive(0.0, 0.0, 0, 0)
func hp(member: Node) -> float:
	return float(member.health) - float(member.partial_damage_fifths) / 5.0
func run() -> void:
	var campaign = root.get_node("Campaign")
	campaign.duel_team_mode = false
	campaign.duel_training = false
	campaign.duel_devices.assign([-1, -1])
	campaign.duel_stage = 0
	campaign.duel_round_target = 2
	var fighters: Array[int] = [4, 5]
	campaign.start_duel(fighters, 120)
	await scene_changed
	await wait(1.6)
	var a = current_scene.crew[0]
	var b = current_scene.crew[1]
	a.controls.remote = true
	b.controls.remote = true
	a.global_position = Vector2(600, 420)
	b.global_position = Vector2(730, 420)
	a.facing = 1.0
	b.facing = -1.0
	await wait(0.2)
	check(a.is_on_floor(), "Suelo")
	var initial := hp(b)
	var shots: int = a.shots_fired
	await tap(a, 2)
	await wait(0.45)
	check(a.shots_fired == shots and is_equal_approx(hp(b), initial), "Puños no disparan")
	await tap(a, 8)
	check(a.hybrid.mode == Loadout.PRIMARY, "Ciclo a rifle")
	await tap(a, 2)
	check(a.shots_fired == shots + 1 and a.hybrid.magazines[1] == 5, "Disparo y consumo")
	await wait(0.55)
	check(hp(b) < initial, "Impacto a distancia")
	await tap(a, 8, 1.0)
	await tap(a, 8)
	check(a.hybrid.mode == Loadout.SECONDARY and a.hybrid.reload_left == 0.0 and a.hybrid.magazines[1] == 5 and a.hybrid.reserves[1] == 18, "Cambio táctico cancela recarga sin transferir munición")
	for step in 3:
		await tap(a, 8)
	await tap(a, 8, 1.0)
	await wait(1.0)
	check(a.hybrid.magazines[1] == 6 and a.hybrid.reserves[1] == 17, "Recarga y reserva")
	await tap(a, 8)
	check(a.hybrid.mode == Loadout.SECONDARY, "Ciclo a pistola")
	await tap(a, 2)
	await wait(0.5)
	check(a.hybrid.magazines[2] == 7 and a.shots_fired == shots + 2, "Pistola independiente")
	a.global_position = Vector2(600, 420)
	b.global_position = Vector2(630, 420)
	a.velocity = Vector2.ZERO
	b.velocity = Vector2.ZERO
	b.damage_cooldown = 0.0
	a.facing = 1.0
	await wait(0.15)
	await tap(a, 16)
	check(String(a.sprite.animation).begins_with("knife_"), "Cuchillo al estar armado")
	await wait(0.4)
	await tap(a, 8)
	check(a.hybrid.mode == Loadout.BLADE, "Ranura de cuchillo")
	await tap(a, 8)
	check(a.hybrid.mode == Loadout.HANDS, "Vuelve a combate de puños")
	print("HIBRIDO_R7_PARTIDA_FAILS ", fails)
	quit(int(fails > 0))
