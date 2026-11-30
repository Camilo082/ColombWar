extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func tap(member: Node, mask: int, aim: float = 0.0, hold: float = 0.04) -> void:
	member.controls.receive(0.0, aim, mask, mask)
	await wait(hold)
	member.controls.receive(0.0, 0.0, 0, 0)

func remaining(member: Node) -> float:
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
	var arena = current_scene
	var a = arena.crew[0]
	var b = arena.crew[1]
	a.controls.remote = true
	b.controls.remote = true
	a.global_position = Vector2(600, 420)
	b.global_position = Vector2(630, 420)
	a.facing = 1.0
	b.facing = -1.0
	await wait(0.12)
	check(a.is_on_floor() and b.is_on_floor(), "Combatientes en suelo")
	var shots: int = a.shots_fired
	var initial := remaining(b)
	await tap(a, 2)
	check(is_equal_approx(remaining(b), initial), "Preparación: sin daño instantáneo")
	await wait(0.12)
	check(remaining(b) < initial and a.duel_combo_display == 1, "Primer ligero confirmado")
	await wait(0.17)
	await tap(a, 2)
	await wait(0.12)
	check(a.duel_combo_display == 2 and is_equal_approx(remaining(b), initial - 1.0), "Segundo impacto encadenado")
	await wait(0.17)
	await tap(a, 2)
	await wait(0.15)
	check(a.duel_combo_display == 3 and is_equal_approx(remaining(b), initial - 2.0), "Remate de tres impactos con daño fraccionario")
	check(a.shots_fired == shots, "Cero proyectiles con los tres ataques")
	await wait(0.80)
	a.global_position = Vector2(600, 420)
	b.global_position = Vector2(760, 420)
	a.velocity = Vector2.ZERO
	b.velocity = Vector2.ZERO
	a.facing = 1.0
	await wait(0.12)
	var after_combo := remaining(b)
	await tap(a, 2, 0.0, 0.35)
	await wait(0.20)
	check(is_equal_approx(remaining(b), after_combo) and a.shots_fired == shots and a.combo_step == 0, "Fuera de alcance y botón sostenido no producen disparos ni combo")
	b.global_position = Vector2(630, 420)
	b.velocity = Vector2.ZERO
	b.facing = -1.0
	b.combat_energy = 1.0
	b.controls.receive(0.0, 0.0, 32, 32)
	await wait(0.20)
	await tap(a, 2)
	b.controls.receive(0.0, 0.0, 32, 0)
	await wait(0.15)
	check(is_equal_approx(remaining(b), after_combo) and a.combo_step == 0 and b.combat_energy < 1.0, "Guardia bloquea y consume energía")
	b.controls.receive(0.0, 0.0, 0, 0)
	await wait(0.45)
	b.health = b.max_health
	b.partial_damage_fifths = 0.0
	b.global_position = Vector2(630, 420)
	b.velocity = Vector2.ZERO
	a.global_position = Vector2(600, 420)
	a.velocity = Vector2.ZERO
	a.facing = 1.0
	await wait(0.12)
	var energy: float = a.combat_energy
	await tap(a, 16, -1.0)
	await wait(0.13)
	check(b.velocity.y < 0.0 and a.combat_energy < energy, "Arriba + fuerte lanza al rival y consume energía")
	print("COMBATE_R5_FAILS %d" % failures)
	quit(int(failures > 0))
