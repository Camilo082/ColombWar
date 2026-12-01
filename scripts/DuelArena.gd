extends Node2D

const DuelMasterArt := preload("res://scripts/DuelMasterArt.gd")

const CharacterSpecialAdapter = preload("res://scripts/CharacterSpecialAdapter.gd")
const ArcadeStyle := preload("res://scripts/ArcadeMenuStyle.gd")
const MENU_THEME := preload("res://assets/ui/arcade/ArcadeTheme.tres")
const PlayerControls = preload("res://scripts/PlayerControls.gd")
const WeaponCatalog = preload("res://scripts/WeaponCatalog.gd")
const RUN_MENU := preload("res://scenes/RunMenu.tscn")
const STAGES := preload("res://scripts/DuelStages.gd")

static var _pending_round_textures: Dictionary = {}
var _round_textures: Dictionary
var crew: Array[Node] = []
var cpu_slots: Array[int] = []
var cpu_tick := 0
enum State { READY, FIGHT, KNOCKOUT, RESULTS, LEAVING }

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const EXTRA_SPAWNS := [Vector2(568, 420), Vector2(872, 420)]
const DUEL_HEALTH := 3
const Effects := preload("res://scripts/CombatEffect.gd")
const Roster := preload("res://scripts/Roster.gd")
var state := State.READY
var result_slot := -1
var announcement: Label
var flash: ColorRect
var remaining: float = 0.0
var scoreboard: Label
var versus_hud: Control
var overlay: CanvasLayer
var pause_menu: CanvasLayer


func _enter_tree() -> void:
	$PlazaArt.stage_index = Campaign.duel_stage


func _ready() -> void:
	_round_textures = _pending_round_textures
	_pending_round_textures = {}
	STAGES.configure($Street, Campaign.duel_stage)
	Sound.play_music(&"duel")
	crew = [$Player, $Player2]
	for slot in range(2, clampi(Campaign.duel_profiles.size(), 2, 4)):
		var spawn := Marker2D.new()
		spawn.position = EXTRA_SPAWNS[slot - 2]
		add_child(spawn)
		var extra := PLAYER_SCENE.instantiate()
		extra.player_slot = slot
		extra.position = spawn.position
		extra.respawn_point = spawn
		add_child(extra)
		crew.append(extra)
	for slot in range(1, crew.size()):
		$Camera.track(crew[slot])
	$Camera.duel_framing = true
	$Camera.coffee_framing = true # encuadre competitivo común en las tres arenas
	remaining = Campaign.duel_time
	for slot in range(crew.size()):
		var member = crew[slot]
		var index: int = Campaign.duel_profiles[slot] if Campaign.duel_profiles.size() > slot else Roster.PROFILES.keys()[slot]
		member.set_profile(index, true)
		member.controls.competitive = true
		member.duel = true
		DuelMasterArt.enable(member, _round_textures)
		if Campaign.duel_training and slot == 0:
			member.hybrid.set_principal(Campaign.equipped_primary_index())
			member.hybrid.set_secondary(Campaign.equipped_secondary_index())
			member.hybrid.set_blade(Campaign.equipped_blade)
			member.hybrid.mode = member.hybrid.slot_for_catalog(Campaign.equipped_primary_index())
		member.duel_team = Campaign.duel_teams[slot] if Campaign.duel_team_mode else slot
		member.collision_layer = 3
		member.max_health = DUEL_HEALTH
		member.health = DUEL_HEALTH
		member.partial_damage_fifths = 0.0
		member.damage_cooldown = 0.0
		# Carga competitiva fija: sin armas ni mejoras de la campaña.
		member.base_weapon = WeaponCatalog.PISTOL
		member.starter_loadout = true
		member.special_ammo = 0
		member.special_weapon = 0
		member.equipped_special = 0
		member.special_selected = false
		member.restore_grenades(0)
		member._sync_weapon(member._weapon_art_index(), Vector2(member.facing, 0))
		CharacterSpecialAdapter.attach(member)
		member.health_changed.connect(_on_health_changed)
		_add_player_marker(member, slot)
	for member in crew:
		for other in crew:
			if other != member:
				member.add_collision_exception_with(other)
		member.facing = 1.0 if member.position.x < 720.0 else -1.0
		member.sprite.flip_h = member.facing < 0.0
	for slot in mini(crew.size(), Campaign.duel_devices.size()):
		if Campaign.duel_devices[slot] == -2:
			cpu_slots.append(slot)
			crew[slot].controls.remote = true
		else:
			crew[slot].controls.assigned_joypad = Campaign.duel_devices[slot]
	PlayerControls.reconcile_devices(crew)
	Input.joy_connection_changed.connect(_on_controller_changed)
	if Campaign.duel_stage == 2:
		$PlazaArt.set_coffee_fighters(crew)
	pause_menu = RUN_MENU.instantiate()
	add_child(pause_menu)
	pause_menu.set_process_input(false)
	pause_menu.restart_requested.connect(_restart)
	pause_menu.menu_requested.connect(_to_menu)
	overlay = CanvasLayer.new()
	overlay.layer = 5
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	scoreboard = Label.new()
	scoreboard.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	scoreboard.position.y = 8.0
	scoreboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scoreboard.add_theme_constant_override("outline_size", 6)
	overlay.add_child(scoreboard)
	# Un solo HUD para las tres arenas, también en entrenamiento y LAN.
	scoreboard.hide()
	versus_hud = preload("res://scripts/CafeteroHUD.gd").new()
	overlay.add_child(versus_hud)
	versus_hud.configure(crew)
	announcement = Label.new()
	announcement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	announcement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announcement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if Campaign.duel_stage == 2:
		announcement.anchor_bottom = 0.0
		announcement.offset_top = 104
		announcement.offset_bottom = 184
	announcement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	announcement.add_theme_color_override("font_color", Color("#ffd478"))
	announcement.add_theme_color_override("font_outline_color", Color("#3b222d"))
	announcement.add_theme_constant_override("outline_size", 12)
	overlay.add_child(announcement)
	var lineup := HBoxContainer.new()
	overlay.add_child(lineup)
	lineup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lineup.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lineup.offset_top = -100
	lineup.add_theme_constant_override("separation", 12)
	for member in crew:
		lineup.add_child(Roster.portrait_view(member.profile_index, 60))
	get_tree().create_timer(0.75, false).timeout.connect(lineup.queue_free)
	flash = ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1.0, 0.78, 0.43, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(flash)
	_refresh()
	if LanSession.versus_playing:
		LanSession.attach_versus(self)
	if not LanSession.versus_playing or LanSession.is_host():
		_intro()
	else:
		_lock_players(true)
		_announce("CONECTANDO", 48)
	preload("res://scripts/MobileControls.gd").attach(self)


func _add_player_marker(member: Node2D, slot: int) -> void:
	var marker := Label.new()
	marker.text = "J%d" % (slot + 1)
	marker.position = Vector2(-18.0 + (slot - 1.5) * 8.0, -56.0 - (slot % 2) * 11.0)
	marker.size.x = 36
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 7
	var colors := [Color("#80e4ff"), Color("#ffd294"), Color("#94e79a"), Color("#eeb0ff")]
	marker.add_theme_color_override("font_color", colors[member.duel_team])
	marker.add_theme_color_override("font_outline_color", Color("#211a29"))
	marker.add_theme_constant_override("outline_size", 6)
	member.add_child(marker)
	member.health_changed.connect(func(health: int) -> void: marker.visible = health > 0)


func _on_controller_changed(_device: int, _connected: bool) -> void:
	PlayerControls.reconcile_devices(crew)


func _intro() -> void:
	_lock_players(true)
	_announce("¡PREPARADOS!", 54)
	Sound.play(&"duel_ready")
	await get_tree().create_timer(0.75, false).timeout
	_announce("¡A LUCHAR!", 60)
	Sound.play(&"duel_start")
	await get_tree().create_timer(0.45, false).timeout
	announcement.hide()
	state = State.FIGHT
	_lock_players(false)
	pause_menu.set_process_input(not LanSession.versus_playing)


func _lock_players(locked: bool) -> void:
	for member in crew:
		member.set_physics_process(not locked)
		member.duel_damage_locked = locked
		if locked:
			member.ultimate_pulses = 0
			member.resonance_pulses = 0
			member.echo_left = 0.0
			member.energy_counter_left = 0.0
			member.muzzle.hide()
			member.get_node("EquippedWeapon").hide()
		else:
			member.damage_cooldown = 0.0
			member.duel_slow_left = 0.0
			member.impact_push = 0.0
			member.maneuver_left = 0.0


func _announce(text: String, size_px: int) -> void:
	announcement.text = text
	announcement.add_theme_font_size_override("font_size", size_px)
	announcement.modulate.a = 0.0
	announcement.show()
	announcement.create_tween().tween_property(announcement, "modulate:a", 1.0, 0.14)


func _physics_process(_delta: float) -> void:
	if state != State.FIGHT or cpu_slots.is_empty():
		return
	cpu_tick += 1
	for slot in cpu_slots:
		cpu_input(slot)


func cpu_input(slot: int) -> void:
	var member = crew[slot]
	var nearest: Node2D
	var distance := INF
	for rival in crew:
		if rival.health <= 0 or rival.duel_team == member.duel_team:
			continue
		var gap: float = member.position.distance_to(rival.position)
		if gap < distance:
			distance = gap
			nearest = rival
	if nearest == null or member.health <= 0:
		member.controls.receive(0.0, 0.0, 0, 0)
		return
	var offset: Vector2 = nearest.position - member.position
	var horizontal := signf(offset.x) if absf(offset.x) > 35.0 or offset.x * member.facing < 0.0 else 0.0
	var buttons := 0
	var aim := 0.0
	var tempo := 72 - 8 * Campaign.duel_cpu_level
	var phase := (cpu_tick + slot * 11) % tempo
	if member.is_on_floor() and (member.is_on_wall() or offset.y < -35) and phase == 0:
		buttons |= 1
	elif (absf(offset.x) > 86.0 or absf(offset.y) > 60.0) and absf(offset.y) < 130.0:
		var shot_line := PhysicsRayQueryParameters2D.create(member.global_position, nearest.global_position, 1, [member.get_rid(), nearest.get_rid()])
		var visible_target := get_world_2d().direct_space_state.intersect_ray(shot_line).is_empty()
		var range_limit := 250.0
		if member.hybrid.armed():
			var weapon: Dictionary = member.hybrid.spec(member.hybrid.mode)
			range_limit = float(weapon.get("speed", 650.0)) * float(weapon.get("flight", 0.47))

		if phase == 2 and not member.hybrid.armed():
			buttons |= 8
		elif member.hybrid.armed():
			if member.hybrid.magazines[member.hybrid.mode] == 0 and phase == 2:
				buttons |= 8
				aim = 1.0 if member.hybrid.reserves[member.hybrid.mode] > 0 else 0.0
			elif phase in [8, 34] and visible_target and distance < range_limit:
				aim = signf(offset.y) if absf(offset.y) > 26.0 else 0.0
				if absf(offset.x) < 24.0:
					horizontal = 0.0
				buttons |= 2
	elif absf(offset.x) <= 58 and absf(offset.y) < 45:
		# Tres pulsaciones separadas; la misma entrada que usa un jugador.
		if phase in [2, 21, 40]:
			buttons |= 16 if member.hybrid.armed() else 2
		elif phase == tempo - 9 and Campaign.duel_cpu_level > 0:
			buttons |= 16
			aim = -1.0 if offset.y < -10.0 else 0.0
		elif phase == tempo - 13 and member.ability_left <= 0.0 and Campaign.duel_cpu_level > 1:
			buttons |= 4
		elif phase >= tempo - 4 and Campaign.duel_cpu_level > 0:
			buttons |= 32
	elif not member.is_on_floor() and absf(offset.x) < 62 and absf(offset.y) < 55 and phase == 2:
		buttons |= 2
	member.controls.receive(horizontal, aim, buttons, 0)


func _process(delta: float) -> void:
	if state != State.FIGHT or Campaign.duel_training:
		return
	remaining = maxf(0.0, remaining - delta)
	_refresh()
	if remaining <= 0.0:
		_begin_resolution()


func _on_health_changed(health: int) -> void:
	if LanSession.versus_playing and not LanSession.is_host():
		return
	if health <= 0 and state == State.FIGHT:
		if Campaign.duel_training:
			_restore_training_players.call_deferred()
			return
		var sides: Dictionary = {}
		for member in crew:
			if member.health > 0:
				sides[member.duel_team] = true
		if sides.size() <= 1:
			_begin_resolution()


func _restore_training_players() -> void:
	for member in crew:
		if member.health <= 0:
			member.collision_layer = 3
			member._respawn(member.max_health)


func _begin_resolution() -> void:
	state = State.KNOCKOUT
	pause_menu.set_process_input(false)
	for member in crew:
		member.set_physics_process(false)
	_resolve_round.call_deferred()


func _resolve_round() -> void:
	_lock_players(true)
	for node in get_children():
		if node.scene_file_path in ["res://scenes/Projectile.tscn", "res://scenes/Grenade.tscn"]:
			node.queue_free()
	var totals: Dictionary = {}
	var sizes: Dictionary = {}
	var alive: Dictionary = {}
	for member in crew:
		var side: int = member.duel_team
		totals[side] = totals.get(side, 0.0) + _health_fraction(member)
		sizes[side] = sizes.get(side, 0) + 1
		if member.health > 0:
			alive[side] = true
	var knocked_out := alive.size() <= 1 and (remaining > 0.0 or alive.is_empty())
	var best := 0.0
	var winning_side := -1
	for side in totals:
		var value: float = totals[side] / sizes[side]
		if is_equal_approx(value, best):
			winning_side = -1
		elif value > best:
			best = value
			winning_side = side
	var winner := -1
	if winning_side >= 0:
		Campaign.duel_round_wins[winning_side] += 1
		for slot in crew.size():
			if crew[slot].duel_team == winning_side and crew[slot].health > 0:
				winner = slot
				break
	_refresh()
	var verdict := "K.O." if knocked_out else "TIEMPO"
	_announce(verdict if winner >= 0 else verdict + " · EMPATE", 82 if winner >= 0 else 56)
	flash.color.a = 0.22
	flash.create_tween().tween_property(flash, "color:a", 0.0, 0.20)
	Sound.play(&"duel_ko" if knocked_out else &"duel_ready")
	var hold := 0.75
	for member in crew:
		if member.health <= 0:
			hold = maxf(hold, _death_duration(member))
	await get_tree().create_timer(hold, false).timeout
	if winner >= 0:
		var victor = crew[winner]
		if victor.sprite.sprite_frames.has_animation(&"victory"):
			victor.play_victory(false)
		else:
			victor._play_action(&"idle")
		Effects.burst(self, victor.global_position, Color("#ffd574"), 8, 26.0, true)
		await get_tree().create_timer(0.64, false).timeout
	if winner >= 0 and Campaign.duel_round_wins[winning_side] >= Campaign.duel_round_target:
		_finish(winner)
	else:
		state = State.LEAVING
		if LanSession.versus_playing:
			LanSession.repeat_versus(false)
		else:
			_reload_local_round(Campaign.next_duel_round)


func _reload_local_round(reload_round: Callable) -> void:
	# Conservar solo los atlas usados mientras se reemplaza la escena del mismo duelo.
	_pending_round_textures = _round_textures
	reload_round.call()
	if is_inside_tree():
		_pending_round_textures = {}


func _health_fraction(member: Node) -> float:
	return maxf(0.0, member.health - float(member.partial_damage_fifths) / 5.0) / maxf(1.0, member.max_health)


func _death_duration(member: Node) -> float:
	var frames: SpriteFrames = member.sprite.sprite_frames
	if not frames.has_animation(&"death"):
		return 0.0
	var duration := 0.0
	for index in range(frames.get_frame_count(&"death")):
		duration += frames.get_frame_duration(&"death", index)
	return duration / maxf(0.1, frames.get_animation_speed(&"death"))


func _refresh() -> void:
	if Campaign.duel_training:
		scoreboard.text = "ENTRENAMIENTO"
	else:
		var seconds := ceili(remaining)
		scoreboard.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	if versus_hud:
		versus_hud.clock = scoreboard.text


func _finish(winner: int) -> void:
	result_slot = winner
	state = State.RESULTS
	announcement.hide()
	Sound.play(&"victory")
	var shade := ColorRect.new()
	shade.color = Color(0.055, 0.09, 0.14, 0.89)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.theme = MENU_THEME
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ArcadeStyle.plaque(Color("#321d26"), Color("#e5aa54")))
	center.add_child(frame)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 294
	panel.add_theme_constant_override("separation", 8)
	frame.add_child(panel)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#ffcb67"))
	title.text = "¡VICTORIA!"
	panel.add_child(title)
	var victor = crew[winner]
	var portrait := TextureRect.new()
	portrait.custom_minimum_size.y = 133
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = Roster.portrait(victor.profile_index)
	panel.add_child(portrait)
	var results := Label.new()
	results.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scores := PackedStringArray()
	for side in Campaign.duel_round_wins.size():
		scores.append("%s%d: %d" % ["E" if Campaign.duel_team_mode else "J", side + 1, Campaign.duel_round_wins[side]])
	results.text = "%s\n%s" % [
		"EQUIPO %d" % (victor.duel_team + 1) if Campaign.duel_team_mode else "%s · J%d" % [victor.profile.title.to_upper(), winner + 1],
		"   ·   ".join(scores)]
	panel.add_child(results)
	var retry: ArcadeButton
	if LanSession.versus_playing:
		if LanSession.is_host():
			retry = _result_button(panel, "REVANCHA", ArcadeButton.Symbol.RETRY, _restart)
	elif Campaign.tournament != null:
		var match_heading: String = Campaign.tournament.heading()
		Campaign.tournament.report(winner)
		title.text = Campaign.tournament.heading() if Campaign.tournament.champion >= 0 else match_heading
		if Campaign.tournament.champion < 0:
			retry = _result_button(panel, "SIGUIENTE COMBATE", ArcadeButton.Symbol.PLAY, _next_tournament_match)
	else:
		retry = _result_button(panel, "REVANCHA", ArcadeButton.Symbol.RETRY, _restart)
		_result_button(panel, "PERSONAJES", ArcadeButton.Symbol.CHARACTERS, _characters)
		_result_button(panel, "ARENAS", ArcadeButton.Symbol.MAP, _arenas)
	var menu := _result_button(panel, "SALIR DE LA ARENA" if LanSession.versus_playing else "MENÚ PRINCIPAL", ArcadeButton.Symbol.BACK, _to_menu)
	frame.modulate.a = 0.0
	frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.18)
	(retry if retry else menu).grab_focus()


func network_round_state() -> Array:
	return [remaining, Campaign.duel_round_wins.duplicate(), int(state), result_slot, announcement.visible, announcement.text]


func apply_network_round(packet: Array) -> void:
	remaining = packet[0]
	Campaign.duel_round_wins.assign(packet[1])
	var next_state: int = packet[2]
	var winner: int = packet[3]
	if next_state == State.RESULTS and state != State.RESULTS and winner in range(crew.size()):
		_finish(winner)
	elif next_state != State.RESULTS:
		state = next_state as State
		announcement.visible = packet[4]
		announcement.text = packet[5]
		announcement.modulate.a = 1.0
	_refresh()


func _result_button(panel: Control, caption: String, symbol: ArcadeButton.Symbol, action: Callable) -> ArcadeButton:
	var button := ArcadeButton.new()
	button.text = caption
	button.symbol = symbol
	button.custom_minimum_size.y = 42
	button.confirmation_sound = false
	button.pressed.connect(action)
	panel.add_child(button)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if state == State.RESULTS and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		var button := get_viewport().gui_get_focus_owner() as Button
		if button != null:
			get_viewport().set_input_as_handled()
			button.pressed.emit()


func _next_tournament_match() -> void:
	if state == State.RESULTS:
		state = State.LEAVING
		Campaign.next_tournament_match()


func _restart() -> void:
	if state == State.LEAVING:
		return
	state = State.LEAVING
	get_tree().paused = false
	Sound.play(&"duel_rematch")
	if LanSession.versus_playing:
		LanSession.repeat_versus(true)
	else:
		_reload_local_round(Campaign.restart_duel)


func _characters() -> void:
	if state != State.RESULTS:
		return
	state = State.LEAVING
	Sound.play(&"duel_select")
	Campaign.request_duel()


func _arenas() -> void:
	if state != State.RESULTS:
		return
	state = State.LEAVING
	Sound.play(&"duel_select")
	Campaign.open_duel_stage_select()


func _to_menu() -> void:
	if state == State.LEAVING:
		return
	state = State.LEAVING
	Sound.play(&"duel_select")
	if LanSession.versus_playing:
		LanSession.leave_versus()
	else:
		Campaign.tournament = null
		Campaign.return_to_menu(0, {})
