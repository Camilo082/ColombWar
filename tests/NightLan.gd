extends Node

func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	var server := "host" in OS.get_cmdline_user_args()
	var port := int(OS.get_environment("R8_LAN_PORT")) if OS.has_environment("R8_LAN_PORT") else 24689
	var versus := "versus" in OS.get_cmdline_user_args()
	var action := "move_left" if versus else "move_right"
	var code := "Sala-ensayo-472" if "private" in OS.get_cmdline_user_args() else ""
	if server:
		LanSession.host(port, code)
		LanSession.set_choice(4, true)
		for tick in 540:
			if LanSession.can_start():
				break
			await tree.physics_frame
		if not LanSession.can_start():
			push_error("No llegó el cliente listo")
			tree.quit(1)
			return
		if versus:
			LanSession.start_versus(2)
		else:
			LanSession.start()
	else:
		var host_address := OS.get_environment("R22_LAN_ADDRESS").strip_edges()
		LanSession.join(host_address if not host_address.is_empty() else "127.0.0.1", port, code)
		for tick in 540:
			if LanSession.roster.has(multiplayer.get_unique_id()):
				break
			await tree.physics_frame
		LanSession.set_choice(5, true)
	for tick in 540:
		if is_instance_valid(LanSession.stage):
			break
		await tree.physics_frame
	var stage = LanSession.stage
	if not is_instance_valid(stage):
		push_error("Faltó sincronizar la escena")
		tree.quit(1)
		return
	assert(stage.crew[0].profile_index == 4 and stage.crew[1].profile_index == 5)
	if "r8" in OS.get_cmdline_user_args():
		var first = stage.crew[0]
		if server:
			if not versus:
				first.set_campaign_hybrid(true)
			first.hybrid.mode = 1
			first.hybrid.magazines[1] = 4
		var synced := false
		for tick in 120:
			await tree.physics_frame
			if not is_instance_valid(first):
				break
			if first.hybrid.mode == 1 and first.hybrid.magazines[1] == 4 and (versus or first.campaign_hybrid):
				synced = true
				break
		if not synced:
			push_error("La réplica no recibió el rifle y su cargador")
			tree.quit(1)
			return
		print("R8_LAN_EQUIPO_OK ", "host" if server else "client")
		if server and "arsenal" in OS.get_cmdline_user_args():
			# Leave the rifle state visible on the wire before changing all three slots.
			await tree.create_timer(0.85).timeout
	if "arsenal" in OS.get_cmdline_user_args():
		var first = stage.crew[0]
		if server:
			first.hybrid.set_principal(15)
			first.hybrid.set_secondary(13)
			first.hybrid.set_blade("sable")
			first.hybrid.mode = 3
			first.hybrid.magazines[1] = 2
		var synced_arsenal := false
		for tick in 150:
			await tree.physics_frame
			if not is_instance_valid(first):
				break
			if first.hybrid.principal == 15 and first.hybrid.secondary == 13 and first.hybrid.blade == "sable" and first.hybrid.mode == 3 and first.hybrid.magazines[1] == 2:
				synced_arsenal = true
				break
		if not synced_arsenal:
			push_error("Faltó sincronizar las tres ranuras de armas")
			tree.quit(1)
			return
		print("R8_LAN_ARSENAL_OK ", "host" if server else "client")
	if "aire" in OS.get_cmdline_user_args():
		var first = stage.crew[0]
		if server:
			await tree.create_timer(1.55).timeout
			first.position.y -= 92
			first.velocity = Vector2(0, -190)
			first.hybrid.set_secondary(7)
			first.hybrid.mode = 2
			Input.action_press(&"aim_up")
			Input.action_press(&"shoot")
			await tree.create_timer(0.14).timeout
			Input.action_release(&"shoot")
			Input.action_release(&"aim_up")
		var synced_air := false
		for tick in 180:
			await tree.physics_frame
			if not is_instance_valid(first):
				break
			if first.hybrid.mode == 2 and first.hybrid.magazines[2] == 7 and first.shot_direction.y < -0.9:
				synced_air = true
				break
		if not synced_air:
			push_error("Faltó sincronizar el disparo aéreo")
			tree.quit(1)
			return
		print("R8_LAN_AIRE_OK ", "host" if server else "client")
	var origin: float = stage.crew[1].position.x
	if not server:
		Input.action_press(action)
	var moved := false
	for tick in 160:
		await tree.physics_frame
		if not is_instance_valid(stage):
			break
		if absf(stage.crew[1].position.x - origin) > 8:
			moved = true
			break
	Input.action_release(action)
	if versus and moved:
		if server:
			await tree.create_timer(0.55).timeout
			Campaign.duel_round_wins[0] = 1
			LanSession.repeat_versus(false)
		for tick in 180:
			if is_instance_valid(LanSession.stage) and LanSession.stage != stage:
				break
			await tree.physics_frame
		moved = is_instance_valid(LanSession.stage) and LanSession.stage != stage and Campaign.duel_round_wins[0] == 1
	await tree.create_timer(7.0 if server else 0.1).timeout
	print("LAN_NOCTURNO ", 0 if moved else 1, " ", "host" if server else "client")
	tree.quit(int(not moved))
