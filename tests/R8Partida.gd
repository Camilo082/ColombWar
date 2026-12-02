extends SceneTree
var fails := 0
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func tap(actor: Node, mask: int, aim := 0.0) -> void:
	actor.controls.receive(0.0, aim, mask, mask)
	await create_timer(0.07).timeout
	actor.controls.receive(0.0, 0.0, 0, 0)

func run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.duel_loadout = 0
	var graphical := DisplayServer.get_name() != "headless"
	for id: int in [0,1,2,4,5]:
		var ids: Array[int] = [id, 5 if id != 5 else 4]
		campaign.duel_devices.assign([-1,-1])
		campaign.start_duel(ids,120)
		await scene_changed
		await create_timer(1.7).timeout
		var a = current_scene.crew[0]
		var b = current_scene.crew[1]
		a.controls.remote = true
		b.controls.remote = true
		a.position = Vector2(600,420)
		b.position = Vector2(730,420)
		a.facing = 1.0
		b.facing = -1.0
		await create_timer(0.25).timeout
		for mode in [1,2]:
			await tap(a,8)
			await create_timer(0.24).timeout
			check(a.hybrid.mode == mode, "%d cambia a %d" % [id,mode])
			var bridge = a.get_node("R8VisualBridge")
			check(bridge._was_active == true, "%d capas / respaldo %d" % [id,mode])
			if graphical:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://Evidencia_R8/%d-arma-%d.png" % [id,mode])
			var before: int = a.shots_fired
			await tap(a,2)
			check(a.shots_fired == before+1,"%d disparo con munición %d" % [id,mode])
			if mode == 2:
				check(bridge._was_active, "%d usa la pistola modular al disparar" % id)
				if graphical:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://Evidencia_R8/pistola-r7-revisada-%d.png" % id)
			await create_timer(0.55).timeout
		if id in [0,5]:
			await tap(a, 8, 1.0)
			await create_timer(0.08 if id == 0 else 0.22).timeout
			var reload_bridge = a.get_node("R8VisualBridge")
			reload_bridge.sync_pose()
			check(a.sprite.animation == &"p_reload" and reload_bridge._was_active, "%d recarga con capas R7" % id)
			if graphical:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://Evidencia_R8/recarga-r7-%d.png" % id)
			await create_timer(0.63).timeout
		await tap(a,8)
		await create_timer(0.2).timeout
		check(a.hybrid.mode == 3 and a.hybrid.status() == "CUCHILLO", "%d ranura blanca" % id)
		var prior_shots: int = a.shots_fired
		await tap(a,2)
		check(String(a.sprite.animation).begins_with("knife_") and a.shots_fired == prior_shots,"%d corte con cuchillo" % id)
		if graphical:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Evidencia_R8/%d-cuchillo.png" % id)
		await create_timer(0.7).timeout
		if id == 5:
			b.global_position = a.global_position + Vector2(142, 0)
			await tap(a,4)
			check(a.echo_left > 0 and a.echo_center != a.global_position, "Réplica de Cepeda prepara un impacto retardado")
			await create_timer(0.96).timeout
			check(a.echo_left == 0.0, "La réplica de Cepeda se resuelve una sola vez")
			a.ability_left = 0
		if id == 1:
			b.global_position = a.global_position + Vector2(88, 0)
			b.velocity = Vector2.ZERO
			var entry: float = b.global_position.x
			await tap(a, 4)
			check(b.duel_slow_left > 0.0 and b.global_position.x < entry, "El vórtice de Petro atrae al rival")
			await create_timer(0.65).timeout
			a.ability_left = 0
		a.controls.receive(0,-1,4,4)
		await create_timer(0.07).timeout
		a.controls.receive(0,0,0,0)
		check(a.ability_left > 0 and a.combat_energy < 0.8,"%d especial secundario" % id)
		if id == 2:
			check(a.energy_counter_left > 0.0, "Uribe prepara el contraataque")
			a.facing = 1.0
			b.global_position.x = a.global_position.x + 32
			var before: float = b.health * 5.0 - b.partial_damage_fifths
			b.damage_cooldown = 0
			check(not a.apply_rival_hit(b.player_slot, 1, true) and a.energy_counter_left == 0.0 and b.health * 5.0 - b.partial_damage_fifths < before, "El contraataque de Uribe consume su ventana y responde al golpe frontal")
		if id == 5:
			check(a.resonance_pulses > 0 and a.resonance_center != a.global_position, "Cepeda deja una zona de ralentización")
		await create_timer(1.0).timeout
		if id == 4:
			a.ability_left = 0
			await tap(a,4)
			check(a.shield_left > 0.9, "Duque activa un escudo propio")
			await create_timer(0.8).timeout
		a.ability_left = 0
		a.combat_energy = 1
		await tap(a,16 | 4)
		check(a.combat_energy < 0.1 and a.ability_left > 0,"%d definitiva" % id)
		if id == 4:
			check(a.bastion_center.distance_to(a.global_position) < 8 and a.shield_left > 0.0, "Bastión de Duque conserva el punto de activación")
		await create_timer(1.2).timeout
		print("Secuencia ",id," pulsos ",a.ultimate_pulses," estado ",current_scene.state," hp ",b.health)
		check(a.ultimate_pulses == 0,"%d termina la secuencia de impactos" % id)
	var four: Array[int] = [0, 1, 2, 4]
	campaign.duel_devices.assign([-1, -1, -1, -1])
	campaign.start_duel(four, 90)
	await scene_changed
	await create_timer(1.7).timeout
	check(current_scene.crew.size() == 4, "Cuatro jugadores en pantalla")
	for index in 4:
		current_scene.crew[index].hybrid.mode = index
	if graphical:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://Evidencia_R8/hud-cuatro-r8.png")
	if OS.has_environment("R8_RECIBO"):
		var receipt := FileAccess.open(OS.get_environment("R8_RECIBO"), FileAccess.WRITE)
		if receipt:
			receipt.store_line("R8_PARTIDA_FAILS %d" % fails)
	print("R8_PARTIDA_FAILS ",fails)
	quit(int(fails > 0))
