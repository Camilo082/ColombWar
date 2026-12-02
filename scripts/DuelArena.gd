extends Node2D

const DuelMasterArt := preload("res://scripts/DuelMasterArt.gd")

const CharacterSpecialAdapter = preload("res://scripts/CharacterSpecialAdapter.gd")
const ArcadeStyle := preload("res://scripts/ArcadeMenuStyle.gd")
const MENU_THEME := preload("res://assets/ui/arcade/ArcadeTheme.tres")
const PlayerControls = preload("res://scripts/PlayerControls.gd")
const WeaponCatalog = preload("res://scripts/WeaponCatalog.gd")
const RUN_MENU := preload("res://scenes/RunMenu.tscn")
const STAGES := preload("res://scripts/DuelStages.gd")
const Supply := preload("res://scripts/DuelSupply.gd")

static var _pending_round_textures: Dictionary = {}
var _round_textures: Dictionary
var crew: Array[Node] = []
var cpu_slots: Array[int] = []
var cpu_tick := 0
var cpu_jump_until := [0, 0, 0, 0]
var supply: Area2D
var supply_left := 0.0
var supply_count := 0
var stocks: Array[int] = []
var time_warning := false
enum State { READY, FIGHT, KNOCKOUT, RESULTS, LEAVING }

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const EXTRA_SPAWNS := [Vector2(568, 420), Vector2(872, 420)]
const DUEL_HEALTH := 4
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
	supply_left = Campaign.duel_supply_interval
	for wins in Campaign.duel_round_wins:
		supply_count += wins
	var local_rules := not LanSession.versus_playing and not Campaign.duel_training
	var team_loadout_slots := [0, 0]
	for slot in range(crew.size()):
		var member = crew[slot]
		var index: int = Campaign.duel_profiles[slot] if Campaign.duel_profiles.size() > slot else Roster.PROFILES.keys()[slot]
		member.set_profile(index, true)
		member.controls.competitive = true
		member.duel = true
		member.duel_team = Campaign.duel_teams[slot] if Campaign.duel_team_mode else slot
		member.duel_grenades_enabled = local_rules and Campaign.duel_grenades_enabled and Campaign.duel_loadout != 1
		member.duel_abilities_enabled = not local_rules or Campaign.duel_abilities_enabled
		member.hybrid.melee_only = local_rules and Campaign.duel_loadout == 1
		if not LanSession.tournament_rules.is_empty():
			var rules := LanSession.tournament_rules
			member.hybrid.melee_only = not rules[0]
			member.tournament_guns_only = rules[0] and not rules[1]
			member.tournament_melee_allowed = rules[1]
			member.duel_abilities_enabled = rules[2]
			if member.tournament_guns_only:
				member.hybrid.mode = 1
		stocks.append(Campaign.duel_lives if local_rules else 1)
		member.duel_lives_left = stocks[slot]
		DuelMasterArt.enable(member, _round_textures)
		if local_rules and Campaign.duel_loadout >= 2:
			var kit_slot := slot
			if Campaign.duel_team_mode:
				kit_slot = team_loadout_slots[member.duel_team]
				team_loadout_slots[member.duel_team] += 1
			var mixed := Campaign.DUEL_MIXED_PRIMARY
			var primary: int = Campaign.duel_random_primary[kit_slot] if Campaign.duel_loadout == 3 and Campaign.duel_random_primary.size() > kit_slot else mixed[kit_slot]
			var secondary: int = Campaign.duel_random_secondary[kit_slot] if Campaign.duel_loadout == 3 and Campaign.duel_random_secondary.size() > kit_slot else [7, 13][kit_slot % 2]
			member.hybrid.set_principal(primary)
			member.hybrid.set_secondary(secondary)
			member.hybrid.mode = 1
		if Campaign.duel_training and slot == 0:
			member.hybrid.set_principal(Campaign.equipped_primary_index())
			member.hybrid.set_secondary(Campaign.equipped_secondary_index())
			member.hybrid.set_blade(Campaign.equipped_blade)
			member.hybrid.mode = member.hybrid.slot_for_catalog(Campaign.equipped_primary_index())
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
		member.restore_grenades(int(member.duel_grenades_enabled))
		member._sync_weapon(member._weapon_art_index(), Vector2(member.facing, 0))
		CharacterSpecialAdapter.attach(member)
		member.health_changed.connect(_on_health_changed.bind(slot))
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
	if LanSession.tournament_rules.is_empty() or (multiplayer.get_unique_id() in LanSession.slot_ids and LanSession.local_device == -2):
		preload("res://scripts/MobileControls.gd").attach(self)
	if not LanSession.tournament_rules.is_empty():
		var bracket := Label.new()
		bracket.position = Vector2(20, 100)
		bracket.add_theme_font_size_override("font_size", 11)
		bracket.add_theme_constant_override("outline_size", 5)
		bracket.text = LanSession.bracket_text
		overlay.add_child(bracket)
		get_tree().create_timer(3.0).timeout.connect(bracket.queue_free)


func _add_player_marker(member: Node2D, slot: int) -> void:
	var marker := Label.new()
	marker.text = "J%d" % (slot + 1)
	marker.position = Vector2(-18.0 + (slot - 1.5) * 8.0, -56.0 - (slot % 2) * 11.0)
	marker.size.x = 36
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 7
	var colors := [Color("#80e4ff"), Color("#ffd294"), Color("#94e79a"), Color("#eeb0ff")]
	marker.add_theme_color_override("font_color", colors[slot])
	marker.add_theme_color_override("font_outline_color", Color("#211a29"))
	marker.add_theme_constant_override("outline_size", 6)
	member.add_child(marker)
	member.health_changed.connect(func(health: int) -> void: marker.visible = health > 0)


func _on_controller_changed(_device: int, _connected: bool) -> void:
	PlayerControls.reconcile_devices(crew)


func _intro() -> void:
	_lock_players(true)
	Sound.play(&"duel_ready")
	for number in [3, 2, 1]:
		_announce(str(number), 60)
		await get_tree().create_timer(0.25, false).timeout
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
	if state != State.FIGHT:
		return
	if accepts_supply() and not is_instance_valid(supply):
		supply_left -= _delta
		if supply_left <= 0.0:
			_drop_supply()
	cpu_tick += 1
	for slot in cpu_slots:
		cpu_input(slot)


func accepts_supply() -> bool:
	return state == State.FIGHT and not LanSession.versus_playing and not Campaign.duel_training and Campaign.duel_supply_interval > 0.0


func _drop_supply() -> void:
	supply_left = Campaign.duel_supply_interval
	var sites := [610.0, 720.0, 830.0, 675.0, 765.0]
	var kinds := [Supply.Kind.HEALTH, Supply.Kind.ENERGY]
	if Campaign.duel_loadout != 1:
		kinds = [Supply.Kind.AMMO, Supply.Kind.HEALTH, Supply.Kind.ENERGY, Supply.Kind.WEAPON]
	if Campaign.duel_grenades_enabled and Campaign.duel_loadout != 1:
		kinds.append(Supply.Kind.GRENADES)
	for step in sites.size():
		var x: float = sites[(supply_count + step) % sites.size()]
		var ray := PhysicsRayQueryParameters2D.create(Vector2(x, 394), Vector2(x, 459), 1)
		for actor in crew:
			ray.exclude = ray.exclude + [actor.get_rid()]
		var floor_hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit.normal.y > -0.7:
			continue
		var point: Vector2 = floor_hit.position - Vector2(0, 17)
		if crew.any(func(member): return member.health > 0 and member.global_position.distance_to(point) < 62.0):
			continue
		var drop := Supply.new()
		drop.kind = kinds[supply_count % kinds.size()]
		drop.position = to_local(point)
		add_child(drop)
		supply = drop
		supply_count += 1
		return
	supply_left = 0.9


func cpu_input(slot: int) -> void:
	var member = crew[slot]
	var nearest: Node2D
	var distance := INF
	var best_score := INF
	for rival in crew:
		if rival.health <= 0 or rival.duel_team == member.duel_team:
			continue
		var gap: float = member.position.distance_to(rival.position)
		var score := gap + (34.0 if absf(rival.position.y - member.position.y) > 70.0 else 0.0)
		if score < best_score:
			best_score = score
			distance = gap
			nearest = rival
	if nearest == null or member.health <= 0:
		member.controls.receive(0.0, 0.0, 0, 0)
		return
	var offset: Vector2 = nearest.position - member.position
	var target_side := signf(offset.x)
	var horizontal := target_side if absf(offset.x) > 35.0 or offset.x * member.facing < 0.0 else 0.0
	var buttons := 0
	var aim := 0.0
	var difficulty := Campaign.duel_cpu_level
	var tempo := 70 - 12 * difficulty
	var phase := (cpu_tick + slot * 13) % tempo
	var armed: bool = member.hybrid.armed()
	var weapon: Dictionary = member.hybrid.spec(member.hybrid.mode) if armed else {}
	var slot_index: int = member.hybrid.mode
	var has_rounds: bool = armed and member.hybrid.magazines[slot_index] > 0
	var reach := float(weapon.get("speed", 0.0)) * float(weapon.get("flight", 0.0))
	var preferred := clampf(reach * 0.53, 78.0, 220.0)
	var route_blocked: bool = (member.is_on_wall() and -signf(member.get_wall_normal().x) == target_side) or offset.y < -47.0
	var dodge_shot: bool = difficulty > 0 and _cpu_incoming_shot(member, nearest, offset)
	var close := absf(offset.x) <= 57.0 and absf(offset.y) < 41.0
	if has_rounds and absf(offset.y) < 47.0:
		if absf(offset.x) < preferred - 27.0:
			horizontal = -target_side if not member.is_on_wall() else 0.0
		elif absf(offset.x) < preferred + 19.0:
			horizontal = target_side if member.facing != target_side else 0.0
	var tries_high_ground: bool = difficulty > 0 and armed and absf(offset.x) > 90.0 and phase in [5, 32] and _cpu_raised_footing(member)
	if member.is_on_floor() and (tries_high_ground or route_blocked and phase % (16 - difficulty * 4) == 0):
		cpu_jump_until[slot] = cpu_tick + 13
	if member.is_on_floor() and offset.y > 58.0 and absf(offset.x) < preferred and phase % 12 == 6:
		buttons |= 1
		aim = 1.0
	elif cpu_tick < cpu_jump_until[slot]:
		buttons |= 1
		horizontal = target_side if route_blocked else horizontal
	elif dodge_shot and distance < 235.0 and phase % 7 == 2:
		buttons |= 128 if difficulty == 2 and member.dodge_left <= 0.0 else 32
		if buttons == 32:
			horizontal = target_side if member.facing != target_side else 0.0
			aim = 1.0 if member.grenades > 0 and member.duel_grenades_enabled else 0.0
			if aim > 0.0:
				buttons = 64
	elif close and (not has_rounds or phase in [2, 21]):
		if phase in [2, 21, 40]:
			buttons |= 16 if armed else 2
			horizontal = target_side if member.facing != target_side else 0.0
		elif phase == tempo - 9 and difficulty > 0:
			buttons |= 16
			aim = -1.0 if offset.y < -10.0 else 0.0
		elif phase == tempo - 13 and member.ability_left <= 0.0 and member.combat_energy >= 0.62 and difficulty == 2:
			buttons |= 4
		elif phase >= tempo - 4 and difficulty > 0:
			buttons |= 32
	elif difficulty == 2 and distance < 107.0 and phase == tempo - 13 and member.ability_left <= 0.0 and member.combat_energy >= 0.62:
		buttons |= 4
	elif armed:
		if member.hybrid.magazines[slot_index] <= (2 if difficulty > 0 and distance > preferred + 65.0 else 0):
			if phase % 9 == 2:
				buttons |= 8
				aim = 1.0 if member.hybrid.reserves[slot_index] > 0 else 0.0
		elif distance < reach * 0.89 and not nearest.get_node("Shield").visible:
			var shot_line := PhysicsRayQueryParameters2D.create(member.global_position - Vector2(0, 18), nearest.global_position - Vector2(0, 18), 1)
			var heading := Vector2.from_angle(snappedf(offset.angle(), PI / 4.0))
			for rival in crew:
				shot_line.exclude += [rival.get_rid()]
			if absf(heading.cross(offset)) < 32.0 and phase % (24 - difficulty * 5) == 3 and get_world_2d().direct_space_state.intersect_ray(shot_line).is_empty():
				aim = signf(heading.y) if absf(heading.y) > 0.5 else 0.0
				horizontal = 0.0 if absf(heading.x) < 0.5 else target_side
				buttons |= 2
	elif not member.hybrid.melee_only and distance > 78.0 and phase % 11 == 2:
		buttons |= 8
	if difficulty > 0 and distance > 105.0 and is_instance_valid(supply) and supply.useful_to(member) and member.global_position.distance_to(supply.global_position) < minf(distance, 230.0):
		var pickup_offset: Vector2 = supply.global_position - member.global_position
		horizontal = signf(pickup_offset.x)
		buttons = 1 if pickup_offset.y < -30.0 and member.is_on_floor() else 0
		aim = 0.0
	member.controls.receive(horizontal, aim, buttons, 0)


func _cpu_incoming_shot(member: Node2D, rival: Node2D, offset: Vector2) -> bool:
	return rival.hybrid_shot_left > 0.08 and rival.shot_direction.dot(-offset.normalized()) > 0.92 and member.maneuver_left <= 0.0


func _cpu_raised_footing(member: Node2D) -> bool:
	for platform in [$Street/Catwalk, $Street/SideWalk]:
		var shape: CollisionShape2D = platform.get_node("CollisionShape2D")
		var half_width: float = shape.shape.size.x * 0.5
		var height := member.global_position.y - shape.global_position.y
		if height > 26.0 and height < 124.0 and absf(member.global_position.x - shape.global_position.x) < half_width + 12.0:
			return true
	return false


func _process(delta: float) -> void:
	if state != State.FIGHT or Campaign.duel_training:
		return
	remaining = maxf(0.0, remaining - delta)
	if not time_warning and remaining > 0.0 and remaining <= 10.0:
		time_warning = true
		_fight_notice("10 SEGUNDOS")
	_refresh()
	if remaining <= 0.0:
		_begin_resolution()


func _fight_notice(caption: String) -> void:
	_announce(caption, 38)
	await get_tree().create_timer(0.72, false).timeout
	if state == State.FIGHT and announcement.text == caption:
		announcement.hide()


func _on_health_changed(health: int, slot := -1) -> void:
	if LanSession.versus_playing and not LanSession.is_host():
		return
	if health <= 0 and state == State.FIGHT:
		if Campaign.duel_training:
			_restore_training_players.call_deferred()
			return
		if slot >= 0:
			stocks[slot] = maxi(0, stocks[slot] - 1)
			crew[slot].duel_lives_left = stocks[slot]
			if stocks[slot] > 0:
				_respawn_stock.call_deferred(slot)
				return
		var sides: Dictionary = {}
		for member in crew:
			if member.health > 0 or stocks[member.player_slot] > 0 and Campaign.duel_lives > 1 and not LanSession.versus_playing:
				sides[member.duel_team] = true
		if sides.size() <= 1:
			_begin_resolution()


func _respawn_stock(slot: int) -> void:
	await get_tree().create_timer(0.65, false).timeout
	if state == State.FIGHT and crew[slot].health <= 0:
		var member = crew[slot]
		member.collision_layer = 3
		member.resume_at_checkpoint(member.max_health)
		member.duel_respawn_guard = 2.0
		if stocks[slot] == 1:
			_fight_notice("J%d · ÚLTIMA VIDA" % (slot + 1))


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
		totals[side] = totals.get(side, 0.0) + _health_fraction(member) + maxi(0, stocks[member.player_slot] - 1)
		sizes[side] = sizes.get(side, 0) + 1
		if member.health > 0:
			alive[side] = true
	if Campaign.duel_statistics.size() == crew.size():
		Campaign.duel_elapsed += maxf(0.0, Campaign.duel_time - remaining)
		for slot in crew.size():
			var member = crew[slot]
			var stats: Dictionary = Campaign.duel_statistics[slot]
			stats["kos"] = stats.get("kos", 0) + member.duel_eliminations
			stats["losses"] = stats.get("losses", 0) + (Campaign.duel_lives if accepts_local_rules() else 1) - stocks[slot]
			stats["out"] = stats.get("out", 0.0) + member.duel_damage_dealt
			stats["in"] = stats.get("in", 0.0) + member.duel_damage_received
			stats["powers"] = stats.get("powers", 0) + member.duel_powers_used
			stats["shots"] = stats.get("shots", 0) + member.shots_fired
			stats["hits"] = stats.get("hits", 0) + member.shots_hit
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
		if LanSession.versus_playing and winner < 0 and not LanSession.tournament_rules.is_empty():
			LanSession.tournament_round_finished(-1)
		elif LanSession.versus_playing:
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


func accepts_local_rules() -> bool:
	return not LanSession.versus_playing and not Campaign.duel_training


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
	frame.add_theme_stylebox_override("panel", ArcadeStyle.window_frame(Color("#321d26")))
	center.add_child(frame)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 294
	panel.add_theme_constant_override("separation", 8)
	frame.add_child(panel)
	var title := Label.new()
	title.theme_type_variation = &"GothicHeading"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#ffcb67"))
	title.text = "¡VICTORIA!"
	panel.add_child(title)
	var victor = crew[winner]
	var portrait := TextureRect.new()
	portrait.custom_minimum_size.y = 83 if accepts_local_rules() else 133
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
	if accepts_local_rules() and Campaign.duel_statistics.size() == crew.size():
		var statistics := Label.new()
		statistics.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		statistics.add_theme_font_size_override("font_size", 13)
		var lines := PackedStringArray(["%d s · KO / CAÍDAS · DAÑO +/− · HAB · PREC." % roundi(Campaign.duel_elapsed)])
		for slot in crew.size():
			var stats: Dictionary = Campaign.duel_statistics[slot]
			var shots: int = stats.get("shots", 0)
			var accuracy := "%d%%" % roundi(100.0 * stats.get("hits", 0) / shots) if shots > 0 else "—"
			lines.append("J%d · %d/%d · %.1f/%.1f · %d · %s" % [slot + 1, stats.get("kos", 0), stats.get("losses", 0), stats.get("out", 0.0), stats.get("in", 0.0), stats.get("powers", 0), accuracy])
		statistics.text = "\n".join(lines)
		panel.add_child(statistics)
	var retry: ArcadeButton
	if LanSession.versus_playing:
		if not LanSession.tournament_rules.is_empty():
			LanSession.tournament_round_finished(winner)
		elif LanSession.dedicated_server:
			LanSession.dedicated_match_finished()
		elif LanSession.is_host():
			retry = _result_button(panel, "REVANCHA", ArcadeButton.Symbol.RETRY, _restart)
	elif Campaign.tournament != null:
		var match_heading: String = Campaign.tournament.heading()
		Campaign.tournament.report(winner)
		title.text = Campaign.tournament.heading() if Campaign.tournament.champion >= 0 else match_heading
		var board := Label.new()
		board.text = Campaign.tournament.bracket.board()
		board.custom_minimum_size.x = 530
		board.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel.add_child(board)
		if Campaign.tournament.champion < 0:
			retry = _result_button(panel, "SIGUIENTE COMBATE", ArcadeButton.Symbol.PLAY, _next_tournament_match)
			get_tree().create_timer(5.0, false).timeout.connect(_next_tournament_match)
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
