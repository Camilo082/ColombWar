extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	Campaign.request_duel()
	await tree.scene_changed
	var selector = tree.current_scene
	selector.duel_players.value = 4
	selector.duel_mode.select(1)
	selector._duel_mode_changed(1)
	for slot in 4:
		selector._choose(slot)
	await tree.scene_changed
	assert(tree.current_scene.crew.size() == 4 and Campaign.duel_teams == [0, 1, 0, 1])
	Campaign.duel_team_mode = false
	print("PASS selector and independent teams")
	for count in [2, 3, 4]:
		var choices: Array[int] = [0, 1, 2, 4]
		choices.resize(count)
		Campaign.duel_lives = 1
		Campaign.start_duel(choices, 60)
		if Campaign.duel_profiles.size() != count:
			print("FAIL roster ", count)
			tree.quit(1)
			return
		await tree.scene_changed
		var arena = tree.current_scene
		if arena.crew.size() != count:
			print("FAIL arena ", count)
			tree.quit(1)
			return
		for slot in count:
			assert(arena.crew[slot].player_slot == slot)
		if count == 3:
			await tree.create_timer(1.35).timeout
			arena.crew[1].health = 0
			arena._on_health_changed(0)
			assert(arena.state == arena.State.FIGHT)
			arena.crew[2].health = 0
			arena._on_health_changed(0)
			await tree.process_frame
			assert(Campaign.duel_round_wins == [1, 0, 0])
		print("PASS roster and arena ", count)
	Campaign.duel_team_mode = true
	Campaign.duel_teams = [0, 1, 0, 1]
	Campaign.start_duel([0, 1, 2, 4], 60)
	await tree.scene_changed
	var match_arena = tree.current_scene
	await tree.create_timer(1.5).timeout
	var player = match_arena.crew[0]
	var rival = match_arena.crew[1]
	var partner = match_arena.crew[2]
	partner.apply_rival_hit(0, 2)
	assert(partner.health == 4)
	player.facing = 1.0
	player.guarding = true
	player.guard_left = 0.12
	player.apply_rival_hit(1, 1)
	assert(player.health == 4 and rival.health == 3)
	rival.damage_cooldown = 0.0
	rival.apply_rival_hit(0, 2)
	rival.damage_cooldown = 0.0
	rival.apply_rival_hit(0, 1)
	assert(rival.health == 0 and match_arena.state == match_arena.State.FIGHT)
	match_arena.crew[3].apply_rival_hit(0, 2)
	match_arena.crew[3].damage_cooldown = 0.0
	match_arena.crew[3].apply_rival_hit(0, 2)
	await tree.process_frame
	assert(Campaign.duel_round_wins == [1, 0])
	print("PASS guard, counter, teams and knockout")
	print("HITO_VERSUS 0")
	tree.quit()
