extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func wait_for(predicate: Callable) -> bool:
	for tick in 480:
		if predicate.call():
			return true
		await physics_frame
	return false


func run() -> void:
	var lan := root.get_node("LanSession")
	var role := OS.get_cmdline_user_args()[0]
	var host := role == "host"
	if host:
		lan.host(24767, "R21")
	else:
		lan.join("127.0.0.1", 24767, "R21")
	var local_player := func(): return lan.active() and lan.roster.has(lan.multiplayer.get_unique_id())
	if not await wait_for(local_player):
		fail("conexión y lista")
		return
	lan.register_tournament(role, -1, 4 if host else 5)
	if host:
		if not await wait_for(func(): return lan.roster.size() == 3 and lan.can_start_tournament()):
			fail("registro de tres participantes")
			return
		lan.start_tournament(2, 1, 30, [true, false, false])
	if not await wait_for(func(): return is_instance_valid(lan.stage) and lan.versus_playing):
		fail("inicio de arena")
		return
	if lan.slot_ids.size() != 2 or 1 in lan.slot_ids or not lan.stage.crew[0].tournament_guns_only or lan.stage.crew[0].duel_abilities_enabled:
		fail("espectador y reglas de armas")
		return
	if not host:
		Input.action_press(&"move_right")
	var initial: float = lan.stage.crew[0].position.x
	if not await wait_for(func(): return absf(lan.stage.crew[0].position.x - initial) > 12.0):
		fail("entrada remota en primer puesto %s estado=%s recv=%s origen=%s actual=%s input=%s" % [
			role, lan.stage.state, lan.received_seq, initial, lan.stage.crew[0].position.x, lan.source.move])
		return
	Input.action_release(&"move_right")
	if host:
		lan.stage._finish(0)
	if not await wait_for(func(): return is_instance_valid(lan.stage) and 1 in lan.slot_ids):
		fail("pase automático a la final")
		return
	if host:
		lan.stage._finish(0)
	if not await wait_for(func(): return lan.bracket_text.contains("CAMPEÓN · host") and not lan.playing):
		fail("cuadro final sincronizado")
		return
	print("R21_ENET OK ", role)
	await create_timer(0.6 if host else 0.15).timeout
	lan.disconnect_session()
	quit()


func fail(step: String) -> void:
	push_error("R21_ENET " + step)
	quit(1)
