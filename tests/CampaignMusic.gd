extends Node

var failures := 0

func _ready() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func active_player() -> AudioStreamPlayer:
	return Sound.music_players[0]

func run() -> void:
	Campaign.save_path = "res://.prototype-verification/music-test-%d.cfg" % Time.get_ticks_usec()
	Campaign.load_progress()
	Sound.set_music_level(0.58)
	var menu := preload("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(0.65).timeout
	var menu_stream := active_player().stream as AudioStreamMP3
	check(active_player().playing and menu_stream != null and menu_stream.resource_path == Sound.MENU_TRACK and menu_stream.loop, "Cumbia MP3 del menú en reproducción y bucle")
	check(is_equal_approx(db_to_linear(active_player().volume_db) * Sound.music_level, 0.348), "Ganancia inicial del menú cercana al 35 %")
	var menu_fade: Tween = Sound.fade
	Sound.play_stage(0)
	check(Sound.fade == menu_fade, "Volver a solicitar el menú no reinicia la pista")
	menu.queue_free()
	await get_tree().process_frame
	check(Sound.current_track == &"menu" and active_player().stream == menu_stream, "La música continúa al abrir submenús en otra escena")
	for index in range(1, Sound.STAGE_MUSIC.size()):
		Sound.play_stage(index)
		await get_tree().create_timer(0.65).timeout
		var track: AudioStreamWAV = active_player().stream
		check(track != null and track.resource_path.get_file().get_basename() == Sound.STAGE_MUSIC[index] and track.loop_mode == AudioStreamWAV.LOOP_FORWARD and track.get_length() > 0.0, "Bucle %s" % Sound.STAGE_MUSIC[index])
	Sound.play_music(&"duel")
	check(Sound.music_players.size() == 1, "Un único reproductor musical")
	await get_tree().create_timer(0.65).timeout
	check(active_player().stream.resource_path.ends_with("metal_4.wav"), "Pista del duelo conservada")
	Sound.play_stage(0)
	await get_tree().create_timer(0.65).timeout
	check(active_player().playing and active_player().stream == menu_stream and Sound.menu_playback_position > 0.0, "El menú recupera la cumbia desde su posición guardada")
	var effects_bus := AudioServer.get_bus_index(&"Efectos")
	var prior_effects := AudioServer.get_bus_volume_db(effects_bus)
	Sound.set_music_level(0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(Sound.MUSIC_BUS)) and is_equal_approx(prior_effects, AudioServer.get_bus_volume_db(effects_bus)), "Música y efectos independientes")
	Sound.set_music_level(0.58)

	var stage = preload("res://scenes/Main.tscn").instantiate()
	add_child(stage)
	check(Sound.current_track == &"metal_1", "Música del nivel desde la escena")
	stage.player.global_position = Vector2(7000, 420)
	await get_tree().create_timer(0.48).timeout
	check(Sound.current_track == &"metal_1" and active_player().stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "El recinto conserva la pista original del nivel")
	stage.level_goal.finish()
	await get_tree().create_timer(0.65).timeout
	check(Sound.current_track == &"victory" and active_player().stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Victoria sin bucle")
	stage.queue_free()
	await get_tree().process_frame
	stage = preload("res://scenes/Main.tscn").instantiate()
	add_child(stage)
	stage.lives = 1
	stage._on_player_defeated(stage.player)
	await get_tree().create_timer(0.65).timeout
	check(Sound.current_track == &"game_over" and active_player().stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Game Over sin bucle")
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	print("MUSICA ", failures)
	get_tree().quit(1 if failures else 0)
