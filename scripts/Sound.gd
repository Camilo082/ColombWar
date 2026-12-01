extends Node

const CUES := [&"shot", &"shotgun", &"machine", &"launcher", &"explosion", &"impact", &"jump", &"hurt", &"medal", &"health", &"supplies", &"ability", &"melee", &"step", &"land"]

const VARIANTS := {
	&"echo_cepeda": [&"ability", 1.73, -5.0],
	&"rifle_precision": [&"shot", 0.79, -1.0],
	&"rifle_energia": [&"ability", 1.05, -4.0],
	&"subfusil_rojo": [&"machine", 1.52, -3.0],
	&"lanzador_verde": [&"launcher", 0.81, -2.5],
	&"blade_cut": [&"melee", 1.25, -1.5],
	&"blade_impact": [&"impact", 0.72, -2.0],
	&"rifle": [&"shot", 1.18, -1.5],
	&"plasma": [&"ability", 0.58, -2.0],
	&"plasma_impact": [&"explosion", 1.47, -10.0],
	&"tricolor": [&"shotgun", 1.38, -4.0],
	&"arc": [&"impact", 1.75, -2.0],
	&"cryo": [&"ability", 0.74, -5.0],
	&"energy": [&"ability", 1.48, -5.0],
	&"heavy": [&"machine", 0.74, 0.0],
	&"smg": [&"machine", 1.27, -4.0],
	&"menu": [&"step", 1.45, -9.0],
	&"ui_button_select": [&"step", 1.7, -17.0],
	&"ui_button_confirm": [&"supplies", 1.28, -16.0],
	&"ui_market_coin": [&"medal", 1.35, -13.0],
	&"petro": [&"ability", 1.27, -5.0],
	&"uribe": [&"ability", 0.78, -4.0],
	&"firmes": [&"medal", 0.82, -3.5],
	&"duque": [&"impact", 0.92, -3.0],
	&"cepeda": [&"ability", 1.53, -4.0],
	&"guard": [&"impact", 1.46, -5.0],
	&"parry": [&"impact", 1.88, -2.0],
	&"heavy_melee": [&"melee", 0.76, -1.5],
	&"melee_contact": [&"impact", 1.03, -1.5],
	&"heavy_contact": [&"impact", 0.77, -2.0],
	&"ultimate_duque": [&"ability", 0.66, -2.0],
	&"ultimate_cepeda": [&"ability", 1.61, -2.0],
	&"defeat": [&"explosion", 0.75, -8.0],
	&"victory": [&"ability", 1.12, -5.0],
	&"duel_ready": [&"melee", 0.74, -9.0],
	&"duel_start": [&"ability", 1.38, -5.0],
	&"duel_ko": [&"impact", 0.57, -3.0],
	&"duel_select": [&"step", 1.25, -10.0],
	&"duel_rematch": [&"supplies", 1.16, -5.0],
}

var voices: Array[AudioStreamPlayer] = []
var cue_streams: Dictionary = {}
var last_play: Dictionary = {}
const STAGE_MUSIC := [&"menu", &"metal_1", &"metal_2", &"metal_3", &"metal_4", &"metal_4", &"andina", &"joropo"]
const MENU_TRACK := "res://assets/audio/cumbia menu.mp3"
const MUSIC_BUS := &"Música"
const MUSIC_VOLUME_DB := -5.0
const SILENCE_DB := -60.0

var music_players: Array[AudioStreamPlayer] = []
var current_track: StringName
var menu_playback_position := 0.0
var fade: Tween
var music_level: float = 0.58
var effects_level: float = 0.75
var master_level := 1.0
var ui_level := 0.75
var audible: bool = true
var quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	tree.auto_accept_quit = false
	tree.quit_on_go_back = false
	tree.root.close_requested.connect(request_quit)
	tree.root.go_back_requested.connect(request_quit)
	audible = DisplayServer.get_name() != "headless"
	master_level = Campaign.master_volume
	ui_level = Campaign.interface_volume
	_set_bus(&"Master",master_level)
	_prepare_bus(&"Interfaz",ui_level)
	music_level = Campaign.music_volume
	effects_level = Campaign.effects_volume
	_prepare_bus(&"Música", music_level)
	_prepare_bus(&"Efectos", effects_level)
	var player := AudioStreamPlayer.new()
	player.bus = MUSIC_BUS
	add_child(player)
	music_players.append(player)
	for cue in CUES:
		cue_streams[cue] = load("res://assets/audio/%s.wav" % cue)
	for index in range(8):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Efectos"
		voices.append(voice)
		add_child(voice)


func _prepare_bus(bus: StringName, volume: float) -> void:
	if AudioServer.get_bus_index(bus) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_set_bus(bus, volume)


func _set_bus(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, volume <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))


func set_music_level(value: float) -> void:
	music_level = value
	_set_bus(&"Música", value)


func set_effects_level(value: float) -> void:
	effects_level = value
	_set_bus(&"Efectos", value)


func play(cue: StringName) -> void:
	if quitting:
		return
	var local_ui := cue in [&"ui_button_select", &"ui_button_confirm", &"ui_market_coin"]
	if not local_ui:
		var session := get_tree().root.get_node_or_null("LanSession")
		if session != null:
			session.capture_sound(cue)
	var variant: Array = VARIANTS.get(cue, [cue, 1.0, 0.0])
	var now := Time.get_ticks_msec()
	if not audible or not cue_streams.has(variant[0]) or now - int(last_play.get(cue, -100)) < 42:
		return
	for voice in voices:
		if not voice.playing:
			voice.bus = &"Interfaz" if local_ui or cue in [&"duel_select",&"menu"] else &"Efectos"
			voice.stream = cue_streams[variant[0]]
			voice.pitch_scale = variant[1]
			voice.volume_db = variant[2]
			voice.play()
			last_play[cue] = now
			return


func play_stage(index: int) -> void:
	if index >= 0 and index < STAGE_MUSIC.size():
		play_music(STAGE_MUSIC[index])

func play_music(track: StringName) -> void:
	if quitting or track == current_track:
		return
	var path := "res://assets/audio/campana/%s.wav" % track
	if track == &"menu":
		path = MENU_TRACK
		if not ResourceLoader.exists(path):
			transition_music(&"menu", null)
			return
	elif track == &"duel":
		path = "res://assets/audio/metal_4.wav"
	elif String(track).begins_with("metal_"):
		path = "res://assets/audio/%s.wav" % track
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_DISABLED if track in [&"victory", &"game_over"] else AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	transition_music(track, stream)

func transition_music(track: StringName, stream: AudioStream) -> void:
	if fade != null and fade.is_valid():
		fade.kill()
	var player := music_players[0]
	if player.playing and player.stream.resource_path == MENU_TRACK:
		menu_playback_position = player.get_playback_position()
	current_track = track
	fade = create_tween()
	if player.playing:
		fade.tween_method(_set_track_gain.bind(player), db_to_linear(player.volume_db), 0.0, 0.24)
	fade.tween_callback(player.stop)
	if stream != null:
		fade.tween_callback(_start_track.bind(player,track,stream))
		var target_gain := 0.60 if track == &"menu" else db_to_linear(MUSIC_VOLUME_DB)
		fade.tween_method(_set_track_gain.bind(player), 0.0,target_gain,0.35)

func _start_track(player: AudioStreamPlayer, track: StringName, stream: AudioStream) -> void:
	player.stream = stream
	player.pitch_scale = 0.82 if track == &"joropo" else 1.0
	player.volume_db = SILENCE_DB
	player.play(fposmod(menu_playback_position, stream.get_length()) if track == &"menu" else 0.0)

func _set_track_gain(gain: float, player: AudioStreamPlayer) -> void:
	player.volume_db = linear_to_db(maxf(gain, db_to_linear(SILENCE_DB)))

func request_quit() -> void:
	if quitting:
		return
	quitting = true
	_stop_audio()
	var tree := get_tree()
	# Godot libera los playbacks detenidos tras el siguiente ciclo de mezcla.
	var drain_time := maxf(0.1, AudioServer.get_output_latency() * 2.0)
	await tree.create_timer(drain_time, true, false, true).timeout
	tree.quit()


func _exit_tree() -> void:
	_stop_audio()


func _stop_audio() -> void:
	if fade != null and fade.is_valid():
		fade.kill()
	for player in music_players + voices:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	cue_streams.clear()

func set_master_level(value: float) -> void:
	master_level = value
	Campaign.master_volume = value
	_set_bus(&"Master",value)
	Campaign._save_progress()

func set_ui_level(value: float) -> void:
	ui_level = value
	Campaign.interface_volume = value
	_set_bus(&"Interfaz",value)
	play(&"menu")
	Campaign._save_progress()
