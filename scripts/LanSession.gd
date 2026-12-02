extends Node

signal lobby_changed

const CHARACTER_ROSTER := preload("res://scripts/Roster.gd")
const LOBBY := "res://scenes/LanLobby.tscn"
const PlayerControls = preload("res://scripts/PlayerControls.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")
const MAX_PEERS: int = 4
const TOURNAMENT_LIMIT := 8
const BRACKET := preload("res://scripts/OnlineBracket.gd")
const Discovery := preload("res://scripts/LanDiscovery.gd")
const DYNAMIC_SCENES := [
	"res://scenes/Projectile.tscn", "res://scenes/EnemyProjectile.tscn",
	"res://scenes/Grenade.tscn", "res://scenes/Pickup.tscn", "res://scenes/AmmoBox.tscn",
]

var roster: Dictionary = {}
var room_key := PackedByteArray()
var challenges: Dictionary[int, PackedByteArray] = {}
var room_crypto := Crypto.new()
var status: String = "Aloja una partida o introduce la dirección del anfitrión."
var playing: bool = false
var versus_playing := false
var starting_level: int = 1
var stage: Node
var slot_ids: Array[int] = []
var input_seq: int = 0
var received_seq: Dictionary = {}
var last_input_ms: Dictionary = {}
var pending_input: Dictionary = {}
var source := PlayerControls.new()
var accumulated_edges: int = 0
var net_wait: float = 0.0
var snapshots: int = 0
var outgoing_snapshot: int = 0
var incoming_snapshot: int = -1
var incoming_parts: Dictionary = {}
var nonce: int = 0
var static_actors: Dictionary = {}
var replicas: Dictionary = {}
var positions: Dictionary = {}
var effects: Array = []
var sound_cues: Array[StringName] = []
var notice: Label
var join_timeout: float = 0.0
var join_target := ""
var online_bracket
var bracket_text := ""
var tournament_rules: Array = []
var tournament_pair := Vector2i.ZERO
var tournament_arena := 0
var tournament_rounds := 1
var tournament_seconds := 90
var local_device := -1
var tournament_ties := 0
var connection_mode := "lan"
var hosting_port := 0
var host_endpoint := ""
var announcement := Discovery.new()

# Dedicated-room mode is deliberately separate from the existing LAN host.
var dedicated_server := false
var dedicated_client := false
var room_organizer := 0
var network_menu: CanvasLayer
var network_menu_open := false
var pause_was_pressed := false
const DEDICATED_IDLE := "res://scenes/DedicatedRoom.tscn"


func _ready() -> void:
	var api := multiplayer as SceneMultiplayer
	api.peer_authenticating.connect(_room_challenge)
	api.peer_authentication_failed.connect(_room_auth_failed)
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_connected)
	multiplayer.peer_disconnected.connect(_on_disconnected)
	multiplayer.connected_to_server.connect(_on_joined)
	multiplayer.connection_failed.connect(_on_join_failed)
	multiplayer.server_disconnected.connect(_on_server_lost)
	if "--colombwar-server" in OS.get_cmdline_user_args():
		_boot_dedicated.call_deferred()

 
func _boot_dedicated() -> void:
	if DisplayServer.get_name() != "headless":
		push_error("R23: inicia el servidor con --headless.")
		get_tree().quit(2)
		return
	var raw_port := OS.get_environment("COLOMBWAR_PORT")
	var port := 24680
	if not raw_port.is_empty():
		if not raw_port.is_valid_int():
			push_error("R23: COLOMBWAR_PORT no es válido.")
			get_tree().quit(2)
			return
		port = raw_port.to_int()
	var code := OS.get_environment("COLOMBWAR_ROOM_CODE")
	if code.length() < 16 or code.length() > 64:
		push_error("R23: configura COLOMBWAR_ROOM_CODE (16–64 caracteres aleatorios).")
		get_tree().quit(2)
		return
	dedicated_server = true
	connection_mode = "internet"
	host(port, code)
	if not active():
		push_error("R23: no se pudo iniciar el servidor: " + status)
		get_tree().quit(2)
		return
	_back_to_lobby()
	print("R23_ROOM_READY UDP ", port, " capacity=", TOURNAMENT_LIMIT)


func active() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


func latency_ms() -> int:
	if not active() or is_host() or not roster.has(multiplayer.get_unique_id()):
		return -1
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return -1
	var remote := enet.get_peer(1)
	if remote == null or not remote.is_active():
		return -1
	return roundi(remote.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


func is_host() -> bool:
	return active() and multiplayer.is_server()


func open_lobby(mode := "lan") -> void:
	connection_mode = mode
	get_tree().change_scene_to_file(LOBBY)


func host(port: int, code := "") -> void:
	disconnect_session()
	if port < 1024 or port > 65535:
		_status("El puerto UDP debe estar entre 1024 y 65535.")
		return
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip("0.0.0.0")
	var result := peer.create_server(port, TOURNAMENT_LIMIT if dedicated_server else TOURNAMENT_LIMIT - 1)
	if result != OK:
		_status("No se pudo alojar: %s" % error_string(result))
		return
	_configure_room(code)
	multiplayer.multiplayer_peer = peer
	if not dedicated_server:
		roster[1] = [0, false]
	var addresses: Array[String] = []
	var overlay_addresses: Array[String] = []
	for address in IP.get_local_addresses():
		if address.contains(".") and not address.begins_with("127.") and not address.begins_with("169.254."):
			var octets := address.split(".")
			if octets[0] == "100" and int(octets[1]) in range(64, 128):
				overlay_addresses.append(address)
			else:
				addresses.append(address)
	hosting_port = port
	host_endpoint = "UDP %d · %s" % [port, ", ".join(addresses) if not addresses.is_empty() else "Sin IPv4 local detectada"]
	if not overlay_addresses.is_empty():
		host_endpoint += "\nRed privada 100.64/10 · " + ", ".join(overlay_addresses)
	var discovery_ok := dedicated_server or connection_mode == "internet" or announcement.listen() == OK
	_status("Sala creada." if discovery_ok else "Sala creada. Búsqueda LAN no disponible; comparte la IP y el puerto.")


func join(address: String, port: int, code := "") -> void:
	disconnect_session()
	var target := address.strip_edges()
	if target.is_empty():
		_status("Escribe la IP del anfitrión. En el mismo equipo puedes usar 127.0.0.1.")
		return
	if port < 1024 or port > 65535:
		_status("El puerto UDP debe estar entre 1024 y 65535.")
		return
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(target, port)
	if result != OK:
		_status("No se pudo iniciar la conexión con %s:%d: %s" % [target, port, error_string(result)])
		return
	_configure_room(code)
	multiplayer.multiplayer_peer = peer
	join_target = "%s:%d" % [target, port]
	join_timeout = 12.0
	host_endpoint = join_target
	_status("Conectando a %s por UDP…" % join_target)


func disconnect_session() -> void:
	close_network_menu()
	announcement.socket.close()
	hosting_port = 0
	host_endpoint = ""
	dedicated_client = false
	room_organizer = 0
	source = PlayerControls.new()
	online_bracket = null
	bracket_text = ""
	tournament_rules.clear()
	tournament_pair = Vector2i.ZERO
	join_timeout = 0.0
	join_target = ""
	playing = false
	versus_playing = false
	stage = null
	if active():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_configure_room("")
	roster.clear()
	slot_ids.clear()
	_clear_replicas()


func _configure_room(code: String) -> void:
	room_key = code.to_utf8_buffer()
	challenges.clear()
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _room_authenticate if not room_key.is_empty() else Callable()
	api.auth_timeout = 6.0


func _room_challenge(peer_id: int) -> void:
	if not is_host() or room_key.is_empty():
		return
	var token := room_crypto.generate_random_bytes(32)
	challenges[peer_id] = token
	(multiplayer as SceneMultiplayer).send_auth(peer_id, token)


func _room_authenticate(peer_id: int, data: PackedByteArray) -> void:
	var api := multiplayer as SceneMultiplayer
	if data.size() != 32:
		api.disconnect_peer(peer_id)
		return
	if is_host():
		if not challenges.has(peer_id):
			api.disconnect_peer(peer_id)
			return
		var expected := room_crypto.hmac_digest(HashingContext.HASH_SHA256, room_key, challenges[peer_id])
		challenges.erase(peer_id)
		if not room_crypto.constant_time_compare(data, expected):
			api.disconnect_peer(peer_id)
			return
	elif peer_id == 1:
		api.send_auth(peer_id, room_crypto.hmac_digest(HashingContext.HASH_SHA256, room_key, data))
	else:
		return
	api.complete_auth(peer_id)


func _room_auth_failed(peer_id: int) -> void:
	challenges.erase(peer_id)
	if not is_host():
		_status("No se pudo autenticar la sala. Comprueba el código.")


func leave() -> void:
	disconnect_session()
	get_tree().paused = false
	Campaign.duel_menu_focus = &"LAN"
	get_tree().change_scene_to_file(Campaign.MENU)


func set_choice(profile: int, ready: bool) -> void:
	if not active() or playing:
		return
	if is_host():
		_accept_choice(1, profile, ready)
	else:
		_submit_choice.rpc_id(1, profile, ready)


func can_start() -> bool:
	return is_host() and not dedicated_server and not playing and online_bracket == null and roster.size() in range(2, MAX_PEERS + 1) and roster.values().all(func(row: Array) -> bool: return row[1])


func _can_manage_dedicated_room() -> bool:
	return (dedicated_server and is_host()) or (dedicated_client and active() and room_organizer != 0 and multiplayer.get_unique_id() == room_organizer)


func can_start_versus() -> bool:
	if not dedicated_server and not dedicated_client:
		return can_start()
	return _can_manage_dedicated_room() and not playing and online_bracket == null and roster.size() in range(2, MAX_PEERS + 1) and roster.values().all(func(row: Array) -> bool: return row.size() >= 4 and row[1])


func register_tournament(alias: String, device: int, profile: int) -> void:
	local_device = device
	if is_host():
		_register_player(1, alias, _device_label(device), profile)
	elif active():
		_register_remote.rpc_id(1, alias, _device_label(device), profile)


func _device_label(device: int) -> String:
	if device >= 0:
		return "Mando %d" % device
	return "Táctil" if device == -2 else "Teclado"


@rpc("any_peer", "call_remote", "reliable")
func _register_remote(alias: String, device: String, profile: int) -> void:
	if is_host():
		_register_player(multiplayer.get_remote_sender_id(), alias, device, profile)


func _register_player(id: int, alias: String, device: String, profile: int) -> void:
	var cleaned := alias.strip_edges().replace("\n", " ").replace("\r", " ").left(22)
	if not roster.has(id) or playing or online_bracket != null or cleaned.is_empty():
		return
	if roster.keys().any(func(other): return other != id and roster[other].size() >= 4 and str(roster[other][2]).nocasecmp_to(cleaned) == 0):
		var message := "El alias %s ya está registrado. Elige otro." % cleaned
		if id == 1:
			_status(message)
		else:
			_registration_error.rpc_id(id, message)
		return
	if not CHARACTER_ROSTER.PROFILES.has(profile):
		return
	roster[id] = [profile, true, cleaned, device.strip_edges().left(16)]
	_publish()


@rpc("authority", "call_remote", "reliable")
func _registration_error(message: String) -> void:
	_status(message)


func can_start_tournament() -> bool:
	return (is_host() or _can_manage_dedicated_room()) and not playing and online_bracket == null and roster.size() in range(2, TOURNAMENT_LIMIT + 1) and roster.values().all(
		func(row: Array) -> bool: return row.size() >= 4 and row[1])


func start_tournament(arena: int, rounds: int, seconds: int, rules: Array) -> void:
	if not is_host():
		if dedicated_client and can_start_tournament():
			_request_dedicated_tournament.rpc_id(1, arena, rounds, seconds, rules)
		return
	if not can_start_tournament() or rules.size() != 3 or not rules.all(func(flag): return flag is bool) or not (rules[0] or rules[1]):
		return
	online_bracket = BRACKET.new()
	online_bracket.configure(roster)
	tournament_arena = clampi(arena, 0, 2)
	tournament_rounds = clampi(rounds, 1, 5)
	tournament_seconds = clampi(seconds, 30, 300)
	tournament_rules = rules.duplicate()
	_next_tournament_pair()


@rpc("any_peer", "call_remote", "reliable")
func _request_dedicated_tournament(arena: int, rounds: int, seconds: int, rules: Array) -> void:
	if dedicated_server and is_host() and room_organizer != 0 and multiplayer.get_remote_sender_id() == room_organizer:
		start_tournament(arena, rounds, seconds, rules)


@rpc("any_peer", "call_remote", "reliable")
func _request_dedicated_versus(arena: int) -> void:
	if dedicated_server and is_host() and room_organizer != 0 and multiplayer.get_remote_sender_id() == room_organizer:
		start_versus(arena)


func _next_tournament_pair() -> void:
	tournament_pair = online_bracket.next_pair()
	tournament_ties = 0
	_sync_bracket.rpc(online_bracket.board())
	if tournament_pair == Vector2i.ZERO:
		online_bracket = null
		for id in roster:
			roster[id][1] = false
		_finish_tournament.rpc()
		_publish()
		return
	_launch_tournament_round([0, 0])


@rpc("authority", "call_local", "reliable")
func _sync_bracket(board: String) -> void:
	bracket_text = board
	lobby_changed.emit()


@rpc("authority", "call_local", "reliable")
func _finish_tournament() -> void:
	source = PlayerControls.new()
	playing = false
	versus_playing = false
	stage = null
	tournament_rules.clear()
	_clear_replicas()
	if is_host():
		multiplayer.multiplayer_peer.refuse_new_connections = false
	_status("Torneo finalizado.")
	_back_to_lobby()


func _launch_tournament_round(scores: Array[int]) -> void:
	var ids: Array[int] = [tournament_pair.x, tournament_pair.y]
	var profiles: Array[int] = [roster[ids[0]][0], roster[ids[1]][0]]
	_start_versus.rpc(tournament_arena, ids, profiles, scores, nonce + 1,
		tournament_seconds, tournament_rounds, tournament_rules)


func tournament_round_finished(winner: int) -> void:
	if not is_host() or online_bracket == null:
		return
	var generation := nonce
	var duel := stage
	await get_tree().create_timer(2.5 if winner >= 0 else 1.0).timeout
	if online_bracket == null or nonce != generation or stage != duel:
		return
	if online_bracket.absent.has(tournament_pair.x) or online_bracket.absent.has(tournament_pair.y):
		return
	if winner == -1:
		tournament_ties += 1
		if tournament_ties < 3:
			_launch_tournament_round(Campaign.duel_round_wins.duplicate())
			return
		var damage_a: float = Campaign.duel_statistics[0].get("out", 0.0)
		var damage_b: float = Campaign.duel_statistics[1].get("out", 0.0)
		winner = 0 if damage_a >= damage_b else 1
	online_bracket.report(tournament_pair, slot_ids[winner])
	_next_tournament_pair()


func start(level: int = 1) -> void:
	if can_start():
		_begin_host(clampi(level, 1, Campaign.unlocked_level), {})


func start_versus(arena_id: int) -> void:
	if not is_host():
		if dedicated_client and can_start_versus():
			_request_dedicated_versus.rpc_id(1, arena_id)
		return
	if not can_start_versus():
		return
	var ids: Array[int] = []
	ids.assign(roster.keys())
	ids.sort()
	var fighters: Array[int] = []
	var scores: Array[int] = []
	for id in ids:
		fighters.append(int(roster[id][0]))
		scores.append(0)
	_start_versus.rpc(clampi(arena_id, 0, 2), ids, fighters, scores, nonce + 1)


# A dedicated server cannot press the results-screen buttons.
func dedicated_match_finished() -> void:
	if not dedicated_server or not is_host() or online_bracket != null or not versus_playing:
		return
	var generation := nonce
	await get_tree().create_timer(3.0).timeout
	if not dedicated_server or not is_host() or not versus_playing or generation != nonce or online_bracket != null:
		return
	_abort_match.rpc()
	_status("Combate finalizado. Sala lista para otra partida.")
	_publish()


func repeat_versus(rematch: bool) -> void:
	if not is_host() or not versus_playing:
		return
	if online_bracket != null:
		_launch_tournament_round(Campaign.duel_round_wins.duplicate())
		return
	var scores := Campaign.duel_round_wins.duplicate()
	if rematch:
		scores.fill(0)
	_start_versus.rpc(Campaign.duel_stage, slot_ids, Campaign.duel_profiles, scores, nonce + 1)


@rpc("authority", "call_local", "reliable")
func _start_versus(arena_id: int, ids: Array[int], choices: Array[int], scores: Array[int], generation: int, seconds := 90, rounds := 2, rules: Array = []) -> void:
	close_network_menu()
	playing = true
	versus_playing = true
	nonce = generation
	slot_ids = ids.duplicate()
	tournament_rules = rules.duplicate()
	stage = null
	_clear_replicas()
	if is_host():
		multiplayer.multiplayer_peer.refuse_new_connections = true
	Campaign.tournament = null
	Campaign.tournament_setup = false
	Campaign.duel_team_mode = false
	Campaign.duel_training = false
	Campaign.duel_quick_mode = true
	Campaign.duel_stage = arena_id
	Campaign.duel_devices.clear()
	Campaign.duel_round_target = rounds
	Campaign.start_duel(choices, seconds)
	Campaign.duel_round_wins = scores.duplicate()


func attach_versus(arena: Node) -> void:
	stage = arena
	if is_host():
		for index in arena.crew.size():
			arena.crew[index].controls.remote = slot_ids[index] != 1
			if slot_ids[index] == 1:
				_configure_assigned_input(arena.crew[index].controls)
	else:
		arena.set_physics_process(false)
		arena.set_process(false)
		_configure_assigned_input(source)


func _configure_assigned_input(controls: RefCounted) -> void:
	var local: Array = roster.get(multiplayer.get_unique_id(), [])
	if local.size() < 4:
		return
	controls.slot = 0
	controls.locked_slot = true
	controls.fixed_device = true
	controls.assigned_joypad = maxi(-1, local_device)
	controls.device_only = local_device >= 0
	controls.competitive = true


func leave_versus() -> void:
	if is_host():
		_abort_match.rpc()
	else:
		leave()


func restart() -> void:
	if is_host() and is_instance_valid(stage):
		_begin_host(stage.level_number, {})


func advance() -> void:
	if is_host() and is_instance_valid(stage) and stage.completed and stage.level_number < Campaign.LEVELS.size():
		_begin_host(stage.level_number + 1, stage._run_stats())


func _begin_host(level: int, existing: Dictionary) -> void:
	var ids: Array[int] = []
	ids.assign(roster.keys())
	ids.sort()
	var choices: Array = existing.get("crew", []).duplicate(true)
	if choices.size() != ids.size():
		choices.clear()
		for id in ids:
			choices.append({"profile": roster[id][0]})
	nonce += 1
	_start_level.rpc(level, ids, choices, existing, nonce)


@rpc("authority", "call_local", "reliable")
func _start_level(level: int, ids: Array[int], choices: Array, existing: Dictionary, generation: int) -> void:
	close_network_menu()
	playing = true
	versus_playing = false
	nonce = generation
	slot_ids = ids.duplicate()
	stage = null
	_clear_replicas()
	if is_host():
		multiplayer.multiplayer_peer.refuse_new_connections = true
	Campaign.start_network(level, choices, existing)


func attach(level: Node) -> void:
	stage = level
	static_actors.clear()
	for child in level.get_children():
		if child is Node2D and (child.has_method("take_projectile_hit") or child.has_signal("collected") or child.has_signal("ammo_collected") or child.has_method("activate") or child.scene_file_path.ends_with("/MovingPlatform.tscn")):
			static_actors[str(level.get_path_to(child))] = child
	for body in level.find_children("*", "AnimatableBody2D", true, false):
		if body.scene_file_path.ends_with("/MovingPlatform.tscn"):
			static_actors[str(level.get_path_to(body))] = body
	var menu = level.get_node("StageHUD/RunMenu")
	menu.set_process_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 4
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	level.add_child(layer)
	notice = Label.new()
	notice.position = Vector2(24, 148)
	notice.add_theme_color_override("font_outline_color", Color(0.06, 0.10, 0.16))
	notice.add_theme_constant_override("outline_size", 5)
	notice.text = "Red · %s · START / Esc / F8: menú" % ("Anfitrión" if is_host() else "Invitado")
	layer.add_child(notice)
	if is_host():
		for index in range(level.crew.size()):
			var member = level.crew[index]
			member.controls.remote = slot_ids[index] != 1
			member.controls.solo = true
			if slot_ids[index] == 1:
				_configure_assigned_input(member.controls)
		return
	_configure_assigned_input(source)
	level.process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("LevelCamera").process_mode = Node.PROCESS_MODE_ALWAYS
	level.get_node("CrewStatus").process_mode = Node.PROCESS_MODE_ALWAYS
	for art_path in ["CampaignArt", "CongressPresentation"]:
		var presentation := level.get_node_or_null(art_path)
		if presentation != null:
			presentation.process_mode = Node.PROCESS_MODE_ALWAYS
	for node in static_actors.values():
		if node is Area2D:
			node.set_deferred("monitoring", false)
	level.get_node("LevelGoal").set_deferred("monitoring", false)


func _process(_delta: float) -> void:
	# Poll physical controls even if a scene consumes its input event.
	var pressed := Input.is_physical_key_pressed(KEY_F8) or Input.is_physical_key_pressed(KEY_ESCAPE) or Input.is_action_pressed(&"pause")
	for device in Input.get_connected_joypads():
		if local_device < 0 or device == local_device:
			pressed = pressed or Input.is_joy_button_pressed(device, JOY_BUTTON_START)
	if playing and not dedicated_server and pressed and not pause_was_pressed:
		toggle_network_menu()
	pause_was_pressed = pressed
	if network_menu_open and not playing:
		close_network_menu()


func toggle_network_menu() -> void:
	if not playing or dedicated_server:
		return
	if network_menu_open:
		close_network_menu()
		return
	network_menu_open = true
	network_menu = load("res://scripts/ui/NetworkPause.gd").new()
	add_child(network_menu)
	accumulated_edges = 0


func close_network_menu() -> void:
	network_menu_open = false
	if is_instance_valid(network_menu):
		network_menu.queue_free()
	network_menu = null


func return_network_room() -> void:
	if not is_host() or dedicated_server or online_bracket != null:
		return
	close_network_menu()
	_abort_match.rpc()
	_status("Partida finalizada por el anfitrión. Sala disponible.")
	_publish()


func _physics_process(delta: float) -> void:
	if hosting_port > 0 and not playing and announcement.socket.is_bound():
		announcement.reply(hosting_port, not room_key.is_empty())
	if join_timeout > 0.0:
		var peer := multiplayer.multiplayer_peer
		if peer is ENetMultiplayerPeer and not roster.has(multiplayer.get_unique_id()):
			join_timeout -= delta
			if join_timeout <= 0.0:
				var target := join_target
				disconnect_session()
				_status("No hubo respuesta de %s. Verifica la IP, el puerto UDP, el firewall y que la red permita conexiones entre dispositivos." % target)
	if not playing or not active() or not is_instance_valid(stage):
		return
	if not is_host():
		if tournament_rules.is_empty() or multiplayer.get_unique_id() in slot_ids:
			source.sample()
			accumulated_edges |= source.mask(source.edges)
		_interpolate(delta)
	net_wait -= delta
	if net_wait > 0.0:
		return
	net_wait = 0.05 if is_host() else 0.033
	if is_host():
		_send_snapshot()
		effects.clear()
		sound_cues.clear()
	elif tournament_rules.is_empty() or multiplayer.get_unique_id() in slot_ids:
		input_seq += 1
		var flag := PlayerControls.ASSIST_FLAG if source.using_pad and Campaign.aim_assist else 0
		_submit_input.rpc_id(1, nonce, input_seq, source.move, source.aim, source.mask(source.held) | flag, accumulated_edges)
		accumulated_edges = 0


func _send_snapshot() -> void:
	var raw := var_to_bytes(_snapshot())
	var compressed := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	outgoing_snapshot += 1
	var chunks := ceili(compressed.size() / 1100.0)
	for index in range(chunks):
		_snapshot_chunk.rpc(nonce, outgoing_snapshot, index, chunks, raw.size(), compressed.slice(index * 1100, (index + 1) * 1100))


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _submit_input(generation: int, sequence: int, x: float, y: float, held: int, edges: int) -> void:
	if not is_host() or not playing or generation != nonce or not is_instance_valid(stage):
		return
	var sender := multiplayer.get_remote_sender_id()
	var slot := slot_ids.find(sender)
	if slot < 0 or slot >= stage.crew.size() or sequence <= int(received_seq.get(sender, -1)):
		return
	var now := Time.get_ticks_msec()
	if now - int(last_input_ms.get(sender, -100)) < 10 or not is_finite(x) or not is_finite(y):
		return
	received_seq[sender] = sequence
	last_input_ms[sender] = now
	stage.crew[slot].controls.receive(clampf(x,-1,1), clampf(y,-1,1), held & PlayerControls.ACTION_MASK, edges & PlayerControls.ACTION_MASK, (held & PlayerControls.ASSIST_FLAG) != 0)


func capture_effect(at: Vector2, ink: Color, count: int, radius: float, spark := false) -> void:
	if playing and is_host() and effects.size() < 24:
		effects.append([at, ink, count, radius, spark])


func capture_sound(cue: StringName) -> void:
	if playing and is_host() and sound_cues.size() < 12 and not sound_cues.has(cue):
		sound_cues.append(cue)


func _snapshot() -> Array:
	var players: Array = []
	for member in stage.crew:
		players.append([member.position, member.facing, member.sprite.animation, member.sprite.frame,
			member.health, member.special_ammo, member.special_weapon, member.base_weapon,
			member.special_selected, member.ability_left, member.grenades, member.shield_left, member.muzzle.visible, member.velocity,
			member.shots_fired, member.shots_hit, member.boost_left, member.muzzle.position, member.muzzle.rotation,
			member.shot_art, member.firmes_left, member.partial_damage_fifths,
			member.skill_adapter.active_left if is_instance_valid(member.skill_adapter) else 0.0, member.combat_energy,
			member.guarding, member.duel_combo_display, member.duel_combo_display_left, member.duel_attack_kind, member.duel_attack_left, member.duel_stun_left, member.hybrid.snapshot(), member.campaign_hybrid, member.alternate_power, member.shot_direction])
	var actors: Dictionary = {}
	for path in static_actors:
		var actor = static_actors[path]
		if is_instance_valid(actor) and not actor.is_queued_for_deletion():
			var sprite := actor.get_node_or_null("Sprite") as Sprite2D
			var animated := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			var bar := actor.get_node_or_null("HealthBar") as Node2D
			var warn := actor.get_node_or_null("Warning") as Polygon2D
			var text_cue := actor.get_node_or_null("Warning") as Label
			var rupture := actor.get_node_or_null("RuptureMark") as Polygon2D
			actors[path] = [actor.position, sprite.flip_h if sprite else false, sprite.self_modulate if sprite else Color.WHITE,
				bar.visible if bar else false, bar.get_node("Fill").scale.x if bar else 1.0,
				warn.visible if warn else false, warn.position if warn else Vector2.ZERO,
				rupture.visible if rupture else false, rupture.position if rupture else Vector2.ZERO,
				bar.get_node("Fill").color if bar else Color.WHITE,
				actor.boss_label.text if bar and actor.get("boss_label") else "",
				warn.color if warn else Color.WHITE,
				actor.shot_guide.points if bar and actor.get("shot_guide") and actor.shot_guide.visible else PackedVector2Array(),
				animated.animation if animated else &"", animated.frame if animated else 0,
				animated.flip_h if animated else false, text_cue.text if text_cue and text_cue.visible else "",
				animated.modulate if animated else Color.WHITE,
				actor.warning_snapshot() if actor.has_method(&"warning_snapshot") else [],
				actor.get_node("RegionalEnemyVisual").network_visual() if actor.has_node("RegionalEnemyVisual") else [],
				actor.network_sprite_pose() if actor.has_method("network_sprite_pose") else []]
	var transients: Dictionary = {}
	for node in stage.get_children():
		var kind := DYNAMIC_SCENES.find(node.scene_file_path)
		if kind >= 0 and not static_actors.has(str(stage.get_path_to(node))) and not node.is_queued_for_deletion():
			var variant := int(node.get("kind")) if kind == 3 else 0
			transients[node.get_instance_id()] = [kind, node.position, node.rotation, node.scale, node.modulate, variant, bool(node.get("hostile")) if kind == 2 else false]
	if versus_playing:
		return [players, actors, transients, stage.network_round_state(), effects.duplicate(), sound_cues.duplicate()]
	var checkpoint: Node = stage.crew[0].respawn_point
	var path := str(stage.get_path_to(checkpoint)) if is_instance_valid(checkpoint) else "SpawnPoint"
	return [players, actors, transients, stage.score, stage.enemies_defeated, stage.lives,
		stage.completed, stage.lives == 0, path, effects.duplicate(), stage.mission_time, stage.secondary_medals, sound_cues.duplicate(), stage.side_mission.progress, stage.boss_reward, stage.medals_collected]


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _snapshot_chunk(generation: int, sequence: int, index: int, chunks: int, raw_size: int, payload: PackedByteArray) -> void:
	if is_host() or not playing or generation != nonce or not is_instance_valid(stage) or sequence < incoming_snapshot:
		return
	if chunks < 1 or chunks > 24 or index < 0 or index >= chunks or raw_size < 1 or raw_size > 180000 or payload.size() > 1100:
		return
	if sequence != incoming_snapshot:
		incoming_snapshot = sequence
		incoming_parts.clear()
	incoming_parts[index] = payload
	if incoming_parts.size() == chunks:
		var data := PackedByteArray()
		for part in range(chunks):
			data.append_array(incoming_parts[part])
		incoming_parts.clear()
		var snapshot: Variant = bytes_to_var(data.decompress(raw_size, FileAccess.COMPRESSION_DEFLATE))
		if snapshot is Array:
			if versus_playing and snapshot.size() == 6:
				_receive_versus_snapshot(snapshot)
			elif not versus_playing and snapshot.size() in [13, 15, 16]:
				_receive_snapshot(snapshot)


func _apply_player_states(states: Array) -> void:
	for index in range(mini(stage.crew.size(), states.size())):
		var state: Array = states[index]
		var member = stage.crew[index]
		_position(member, state[0])
		if state.size() > 33:
			member.shot_direction = state[33]
		if state.size() > 32:
			member.alternate_power = state[32]
		if state.size() > 31 and not member.duel:
			member.set_campaign_hybrid(state[31])
		member.facing = state[1]
		member.sprite.flip_h = member.facing < 0.0
		if member.sprite.sprite_frames.has_animation(state[2]):
			member.sprite.animation = state[2]
			member.sprite.frame = clampi(int(state[3]), 0, member.sprite.sprite_frames.get_frame_count(state[2]) - 1)
		member.health = state[4]
		member.special_ammo = state[5]
		member.special_weapon = state[6]
		member.base_weapon = state[7]
		member.special_selected = state[8]
		member.ability_left = state[9]
		member.grenades = state[10]
		member.get_node("Shield").visible = state[11] > 0.0
		member.muzzle.visible = state[12]
		member.muzzle.position = state[17]
		member.muzzle.rotation = state[18]
		member.velocity = state[13]
		member.shots_fired = state[14]
		member.shots_hit = state[15]
		member.boost_left = state[16]
		if state.size() >= 22:
			member.partial_damage_fifths = state[21]
			member.sync_remote_weapon(state[19], state[20])
		if state.size() >= 23 and is_instance_valid(member.skill_adapter):
			member.skill_adapter.sync_remote(state[22])
		if state.size() >= 24:
			member.combat_energy = state[23]
		if state.size() >= 30:
			member.guarding = state[24]
			member.get_node("Shield").visible = state[11] > 0.0 or (member.duel and member.guarding)
			member.duel_combo_display = state[25]
			member.duel_combo_display_left = state[26]
			member.duel_attack_kind = state[27]
			member.duel_attack_left = state[28]
			member.duel_stun_left = state[29]
		if state.size() >= 31 and state[30] is Array:
			member.hybrid.restore(state[30])
		member.health_changed.emit(member.health)
		member.special_ammo_changed.emit(member.special_ammo, member.special_weapon)
		member.grenades_changed.emit(member.grenades)
func _receive_versus_snapshot(packet: Array) -> void:
	snapshots += 1
	_apply_player_states(packet[0])
	_apply_actors(packet[1], packet[2])
	stage.apply_network_round(packet[3])
	for visual in packet[4]:
		CombatEffect.burst(stage, visual[0], visual[1], visual[2], visual[3], visual.size() > 4 and visual[4])
	for cue in packet[5]:
		Sound.play(cue)


func _receive_snapshot(packet: Array) -> void:
	snapshots += 1
	_apply_player_states(packet[0])
	_apply_actors(packet[1], packet[2])
	stage.score = packet[3]
	stage.enemies_defeated = packet[4]
	stage.lives = packet[5]
	stage.mission_time = packet[10]
	stage.secondary_medals = packet[11]
	if packet.size() >= 15:
		stage.side_mission.progress = packet[13]
		stage.boss_reward = packet[14]
	stage.medals_collected = packet[15] if packet.size() >= 16 else stage.secondary_medals
	stage.update_secondary()
	stage._update_score()
	stage._update_lives()
	var marker := stage.get_node_or_null(NodePath(packet[8])) as Marker2D
	if marker != null and marker != stage.crew[0].respawn_point:
		if marker.get_parent().has_method("activate"):
			marker.get_parent().activate(stage.crew[0])
	for visual in packet[9]:
		CombatEffect.burst(stage, visual[0], visual[1], visual[2], visual[3], visual.size() > 4 and visual[4])
	for cue in packet[12]:
		Sound.play(cue)
	if packet[6] and not stage.completed:
		stage.get_node("LevelGoal").finish()
		stage.get_node("LevelGoal/Overlay/NextButton").disabled = true
		stage.get_node("LevelGoal/Overlay/RestartButton").disabled = true
	elif packet[7] and not stage.completed and not get_tree().paused:
		stage.get_node("StageHUD/RunMenu").show_defeat()
		stage.get_node("StageHUD/RunMenu").primary_button.disabled = true
		notice.text = "LAN · Espera al anfitrión · F8: salir"


func _apply_actors(actors: Dictionary, transients: Dictionary) -> void:
	for path in static_actors.keys():
		var actor = static_actors[path]
		if not is_instance_valid(actor):
			continue
		if not actors.has(path):
			actor.queue_free()
			continue
		var state: Array = actors[path]
		_position(actor, state[0])
		var sprite := actor.get_node_or_null("Sprite") as Sprite2D
		if sprite:
			sprite.flip_h = state[1]
			sprite.self_modulate = state[2]
		var animated := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if animated and state.size() >= 16 and animated.sprite_frames.has_animation(state[13]):
			animated.animation = state[13]
			animated.frame = state[14]
			animated.flip_h = state[15]
			if state.size() >= 18:
				var text_cue := actor.get_node_or_null("Warning") as Label
				if text_cue:
					text_cue.text = state[16]
					text_cue.visible = not text_cue.text.is_empty()
				animated.modulate = state[17]
		if state.size() >= 19 and actor.has_method(&"apply_warning_snapshot") and not state[18].is_empty():
			actor.apply_warning_snapshot(state[18])
		var bar := actor.get_node_or_null("HealthBar") as Node2D
		if bar:
			bar.visible = state[3]
			bar.get_node("Fill").scale.x = state[4]
			bar.get_node("Fill").color = state[9]
			if state.size() > 10 and actor.get("boss_label"):
				actor.boss_label.text = state[10]
		var warn := actor.get_node_or_null("Warning") as Polygon2D
		if warn:
			warn.visible = state[5]
			warn.position = state[6]
			if state.size() > 11:
				warn.color = state[11]
			if state.size() > 12 and actor.get("shot_guide"):
				actor.shot_guide.points = state[12]
				actor.shot_guide.visible = not state[12].is_empty()
				actor.shot_guide.default_color = Color(warn.color, 0.34)
		if state.size() > 19 and actor.has_node("RegionalEnemyVisual"):
			actor.get_node("RegionalEnemyVisual").apply_network_visual(state[19])
		if state.size() > 20 and actor.has_method("apply_network_sprite_pose"):
			actor.apply_network_sprite_pose(state[20])
		var rupture := actor.get_node_or_null("RuptureMark") as Polygon2D
		if rupture:
			rupture.visible = state[7]
			rupture.position = state[8]
	for id in replicas.keys():
		if not transients.has(id):
			replicas[id].queue_free()
			replicas.erase(id)
	for id in transients:
		var state: Array = transients[id]
		var node = replicas.get(id)
		if node == null:
			var packed := load(DYNAMIC_SCENES[state[0]]) as PackedScene
			node = packed.instantiate()
			node.process_mode = Node.PROCESS_MODE_DISABLED
			if state[0] == 3:
				node.kind = state[5]
			node.position = state[1]
			stage.add_child(node)
			if state[0] == 2 and state[6]:
				node.get_node("Shell").color = Color(1.0, 0.49, 0.30)
			replicas[id] = node
		_position(node, state[1])
		node.rotation = state[2]
		node.scale = state[3]
		node.modulate = state[4]


func _position(node: Node2D, desired: Vector2) -> void:
	if node.position.distance_to(desired) > 160.0:
		node.position = desired
	positions[node] = desired


func _interpolate(delta: float) -> void:
	var weight := 1.0 - exp(-20.0 * delta)
	for node in positions.keys():
		if is_instance_valid(node):
			node.position = node.position.lerp(positions[node], weight)
		else:
			positions.erase(node)


func _clear_replicas() -> void:
	accumulated_edges = 0
	static_actors.clear()
	replicas.clear()
	positions.clear()
	received_seq.clear()
	last_input_ms.clear()
	effects.clear()
	sound_cues.clear()
	net_wait = 0.0
	snapshots = 0
	incoming_snapshot = -1
	incoming_parts.clear()


func _on_connected(id: int) -> void:
	if is_host() and not playing:
		roster[id] = [0, false]
		_publish()


func _on_joined() -> void:
	if not is_host():
		_status("Conectado · Elige personaje y confirma")


func _on_join_failed() -> void:
	var target := join_target
	join_timeout = 0.0
	disconnect_session()
	var hint := "Verifica el servidor público, el código y el puerto UDP." if connection_mode == "internet" else "Comprueba la misma LAN y el firewall del anfitrión."
	_status("No se pudo conectar con %s. %s" % [target, hint])


func _on_server_lost() -> void:
	var was_playing := playing
	disconnect_session()
	_status("El anfitrión se desconectó.")
	if was_playing:
		_back_to_lobby()


func _on_disconnected(id: int) -> void:
	if not is_host():
		return
	roster.erase(id)
	if online_bracket != null:
		online_bracket.absent[id] = true
		_sync_bracket.rpc(online_bracket.board())
		_status("Participante desconectado. Se aplica el pase correspondiente.")
		_publish()
		if id in slot_ids:
			_resolve_forfeit.call_deferred(nonce)
		return
	if playing:
		_abort_match.rpc()
	_status("Jugador %d desconectado." % id)
	_publish()


func _resolve_forfeit(generation: int) -> void:
	if online_bracket == null or nonce != generation:
		return
	var winner := 0
	if roster.has(tournament_pair.x):
		winner = tournament_pair.x
	elif roster.has(tournament_pair.y):
		winner = tournament_pair.y
	online_bracket.report(tournament_pair, winner)
	_next_tournament_pair()


@rpc("authority", "call_local", "reliable")
func _abort_match() -> void:
	playing = false
	versus_playing = false
	stage = null
	_clear_replicas()
	if is_host():
		multiplayer.multiplayer_peer.refuse_new_connections = false
		for id in roster:
			roster[id][1] = false
	else:
		_status("La partida terminó por una desconexión.")
	_back_to_lobby()


func _back_to_lobby() -> void:
	close_network_menu()
	get_tree().paused = false
	get_tree().change_scene_to_file(DEDICATED_IDLE if dedicated_server else LOBBY)


@rpc("any_peer", "call_remote", "reliable")
func _submit_choice(profile: int, ready: bool) -> void:
	if is_host():
		_accept_choice(multiplayer.get_remote_sender_id(), profile, ready)


func _accept_choice(id: int, profile: int, ready: bool) -> void:
	if roster.has(id) and not playing and CHARACTER_ROSTER.PROFILES.has(profile):
		roster[id][0] = profile
		roster[id][1] = ready
		_publish()


func _publish() -> void:
	if dedicated_server:
		if not roster.has(room_organizer):
			room_organizer = 0
			for id in roster:
				room_organizer = int(id)
				break
	for peer_id in multiplayer.get_peers():
		if roster.has(peer_id):
			_receive_lobby.rpc_id(peer_id, roster)
			if dedicated_server:
				_receive_dedicated_room.rpc_id(peer_id, room_organizer)
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_dedicated_room(organizer: int) -> void:
	if is_host():
		return
	dedicated_client = true
	room_organizer = organizer
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_lobby(players: Dictionary) -> void:
	roster = players.duplicate(true)
	if roster.has(multiplayer.get_unique_id()):
		join_timeout = 0.0
	lobby_changed.emit()


func _status(message: String) -> void:
	status = message
	lobby_changed.emit()
