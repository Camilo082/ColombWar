extends SceneTree

# Run three independent Godot processes (server, organizer, guest).
const PORT := 24768
const CODE := "R23-local-test-only-2026"


func _initialize() -> void:
	run.call_deferred()


func wait_for(predicate: Callable) -> bool:
	for tick in 1200:
		if predicate.call():
			return true
		await physics_frame
	return false


func fail(reason: String) -> void:
	push_error("R23_DEDICATED FAIL: " + reason)
	quit(1)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["server", "organizer", "guest"]:
		fail("role missing")
		return
	var role := args[0]
	var lan := root.get_node("LanSession")
	if role == "server":
		lan.dedicated_server = true
		lan.connection_mode = "internet"
		lan.host(PORT, CODE)
		if not lan.active() or lan.roster.has(1):
			fail("server must not occupy a player slot")
			return
	else:
		lan.connection_mode = "internet"
		lan.join("127.0.0.1", PORT, CODE)
		if not await wait_for(func(): return lan.dedicated_client and lan.roster.has(lan.multiplayer.get_unique_id())):
			fail("connection/metadata")
			return
		var organizer: bool = lan.room_organizer == lan.multiplayer.get_unique_id()
		if organizer != (role == "organizer"):
			fail("organizer ordering; start organizer before guest")
			return
		lan.register_tournament(role, -1, 4 if organizer else 5)
		if role == "guest":
			# Non-organizer may never initiate a tournament.
			if lan.can_start_tournament():
				fail("guest can start tournament")
				return
			lan._request_dedicated_tournament.rpc_id(1, 2, 1, 30, [true, false, false])
		else:
			if not await wait_for(func(): return lan.roster.size() == 2 and lan.can_start_tournament()):
				fail("registration")
				return
			await create_timer(0.5).timeout
			lan.start_tournament(2, 1, 30, [true, false, false])
	if not await wait_for(func(): return is_instance_valid(lan.stage) and lan.versus_playing):
		fail("arena")
		return
	if lan.slot_ids.size() != 2 or 1 in lan.slot_ids or not lan.stage.crew[0].tournament_guns_only:
		fail("remote slots/rules")
		return
	var slot: int = lan.slot_ids.find(lan.room_organizer)
	if not await wait_for(func(): return is_instance_valid(lan.stage) and lan.stage.state == lan.stage.State.FIGHT):
		fail("arena fight state")
		return
	var initial: float = lan.stage.crew[slot].position.x
	var direction := &"move_right" if slot == 0 else &"move_left"
	if role == "organizer":
		Input.action_press(direction)
	if not await wait_for(func(): return is_instance_valid(lan.stage) and absf(lan.stage.crew[slot].position.x - initial) > 12.0):
		fail("remote movement role=%s slot=%d seq=%s" % [role, slot, lan.received_seq])
		return
	Input.action_release(direction)
	if role == "server":
		lan.stage._finish(lan.slot_ids.find(lan.room_organizer))
	if not await wait_for(func(): return lan.bracket_text.contains("CAMPEÓN · organizer") and not lan.playing):
		fail("bracket result")
		return
	print("R23_DEDICATED OK ", role)
	await create_timer(0.6 if role == "server" else 0.15).timeout
	lan.disconnect_session()
	quit()
