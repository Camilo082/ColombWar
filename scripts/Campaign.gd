extends Node

const CHARACTER_ROSTER := preload("res://scripts/Roster.gd")
const MENU := "res://scenes/MainMenu.tscn"
const LEVELS := ["res://scenes/Main.tscn", "res://scenes/Level2.tscn", "res://scenes/Level3.tscn", "res://scenes/Level4.tscn", "res://scenes/Level5.tscn", "res://scenes/Level6.tscn", "res://scenes/Level7.tscn"]
const FINAL_STORY_LEVEL := 10
const MAX_LIVES: int = 3
const WeaponCatalog := preload("res://scripts/WeaponCatalog.gd")
const SLOT_STORE := preload("res://scripts/CampaignSlotStore.gd")
const SLOT_COUNT := SLOT_STORE.COUNT
const SLOT_MENU := "res://scenes/NewGameSlots.tscn"
const DEFAULT_KEYS := {
	&"move_left": KEY_A, &"move_right": KEY_D, &"jump": KEY_SPACE,
	&"shoot": KEY_J, &"aim_up": KEY_W, &"aim_down": KEY_S,
	&"weapon_cycle": KEY_Q, &"ability": KEY_K, &"melee": KEY_L, &"grenade": KEY_G,
	&"slide": KEY_C, &"dodge": KEY_SHIFT,
}
const RESERVED_KEYS := [KEY_ESCAPE, KEY_ENTER, KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_P, KEY_F8, KEY_F11, KEY_U, KEY_I, KEY_O, KEY_Y, KEY_H, KEY_M, KEY_COMMA, KEY_PERIOD]

const POINTS_PER_CREDIT := 100
var total_points := 0
var spent := 0
var inventory: Dictionary = {}
var receipts: Dictionary = {}
var records: Dictionary = {}
var trophy_runs: Dictionary = {}
var circuit: Dictionary = {}
var achievements: Dictionary = {}
var difficulty := 0
var master_volume := 1.0
var interface_volume := 0.75
var market: CanvasLayer

var save_path: String = "user://campaign.cfg"
var active_slot := 0
var play_seconds := -1.0
var pending_slot := -1
var pending_overwrite := false
var history_return: StringName = &""
var picking_slot_to_load := false
var slot_read_error := false
var _other_slots: Dictionary = {}
var unlocked_level: int = 1
var best_score: int = 0
var active_level: int = 0
var entry: Dictionary = {}
var unlocked_entry: Dictionary = {}
var saved_run: Dictionary = {}
var pending_resume: Dictionary = {}
var starter_armory := false
var equipped_primary: StringName
var equipped_secondary: StringName
var equipped_blade := "cuchillo"
var level_entries: Dictionary = {}
var next_stage_unlocked: bool = false
var plaza_intro_seen := false
var campaign_cleared: bool = false
var requested_level: int = 1
var requested_crew: int = 1
var requested_profile: int = 0
var last_profile: int = -1
var duel_requested: bool = false
var viewing_roster := false
var roster_preview_focus := false
var duel_profiles: Array[int] = []
var duel_time: int = 120
var duel_round_wins: Array[int] = [0, 0]
var duel_stage := 0
var duel_count := 2
var duel_team_mode := false
var duel_teams: Array[int] = [0, 1, 0, 1]
var duel_round_target := 2
var duel_devices: Array[int] = []
var local_campaign_devices: Array[int] = []
var duel_training := false
var duel_quick_mode := false
var duel_cpu_level := 1
var duel_supply_interval := 0.0
var duel_grenades_enabled := false
var duel_abilities_enabled := true
var duel_lives := 3
var duel_loadout := 2
const DUEL_MIXED_PRIMARY := [8, 0, 1, 15]
var duel_random_primary: Array = []
var duel_random_secondary: Array = []
var duel_statistics: Array[Dictionary] = []
var duel_elapsed := 0.0
var tournament_setup := false
var tournament: RefCounted
var duel_roster_only := false
var duel_roster_return: StringName = &"Characters"
var duel_menu_focus: StringName = &""
var loading: bool = false
var music_volume: float = 0.58
var effects_volume: float = 0.75
var aim_assist: bool = true
var camera_shake := true
var bindings: Dictionary = {}


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	var loaded := SLOT_STORE.read(save_path)
	slot_read_error = loaded.get("unsupported", false) or (loaded.is_empty()
		and (FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")))
	var config := loaded.get("config", ConfigFile.new()) as ConfigFile
	active_slot = int(config.get_value("slots", "active", 0))
	_other_slots = config.get_value("slots", "others", {})
	_apply_slot(config)
	master_volume = clampf(float(config.get_value("audio","master",1.0)),0,1)
	interface_volume = clampf(float(config.get_value("audio","interface",0.75)),0,1)
	music_volume = clampf(float(config.get_value("audio", "music", 0.58)), 0.0, 1.0)
	effects_volume = clampf(float(config.get_value("audio", "effects", 0.75)), 0.0, 1.0)
	aim_assist = bool(config.get_value("options", "aim_assist", true))
	camera_shake = bool(config.get_value("options", "camera_shake", true))
	var stored: Variant = config.get_value("options", "bindings", {})
	bindings = stored if stored is Dictionary else {}
	_apply_bindings()
	if loaded.get("legacy", false) and not _save_progress():
		push_warning("No se pudo migrar el guardado. Se conservó el archivo anterior.")


func _process(delta: float) -> void:
	var current := get_tree().current_scene
	if active_level > 0 and current != null and current.scene_file_path == LEVELS[active_level - 1]:
		play_seconds = maxf(0.0, play_seconds) + delta


func _apply_slot(config: ConfigFile) -> void:
	starter_armory = bool(config.get_value("progress", "starter_armory", false))
	total_points = maxi(0, int(config.get_value("market","points",0)))
	spent = clampi(int(config.get_value("market","spent",0)), 0, floori(float(total_points) / POINTS_PER_CREDIT))
	inventory = _dict(config, "inventory")
	equipped_primary = StringName(str(config.get_value("market", "equipped_primary", "")))
	equipped_secondary = StringName(str(config.get_value("market", "equipped_secondary", "")))
	equipped_blade = str(config.get_value("market", "equipped_blade", "cuchillo"))
	receipts = _dict(config, "receipts")
	records = _dict(config, "records")
	circuit = _dict(config,"circuit")
	trophy_runs = _dict(config,"trophy_runs")
	achievements = _dict(config,"achievements")
	difficulty = clampi(int(config.get_value("options","difficulty",0)),0,2)
	var stored_profile := int(config.get_value("progress", "profile", -1))
	last_profile = CHARACTER_ROSTER.playable_id(stored_profile) if stored_profile >= 0 else -1
	unlocked_level = clampi(int(config.get_value("progress", "unlocked_level", 1)), 1, LEVELS.size())
	best_score = maxi(0, int(config.get_value("progress", "best_score", 0)))
	var saved_entry: Variant = config.get_value("progress", "unlocked_entry", {})
	unlocked_entry = saved_entry if saved_entry is Dictionary else {}
	var resume_data: Variant = config.get_value("progress", "saved_run", {})
	saved_run = resume_data if resume_data is Dictionary else {}
	var entries: Variant = config.get_value("progress", "level_entries", {})
	level_entries = entries if entries is Dictionary else {}
	if unlocked_level > 1 and not level_entries.has(unlocked_level):
		level_entries[unlocked_level] = unlocked_entry
	next_stage_unlocked = bool(config.get_value("progress", "next_stage_unlocked", false))
	plaza_intro_seen = bool(config.get_value("progress", "plaza_intro_seen", false))
	campaign_cleared = bool(config.get_value("progress", "campaign_cleared", false))
	if int(config.get_value("progress", "version", 0)) < 3 and campaign_cleared and unlocked_level == 4:
		unlocked_level = 5
		campaign_cleared = false
	if campaign_cleared and unlocked_level == 5 and LEVELS.size() >= 6:
		achievements["Megáfono Supremo"] = true
		level_entries[6] = unlocked_entry.duplicate(true)
		campaign_cleared = false
	if unlocked_level < LEVELS.size() and level_entries.has(unlocked_level + 1):
		unlocked_level += 1
		unlocked_entry = level_entries[unlocked_level]
	# Older saves recorded the level 4 unlock as a flag before the scene existed.
	if next_stage_unlocked and unlocked_level == 3:
		unlocked_level = 4
	play_seconds = float(config.get_value("progress", "play_seconds", -1.0))


func key_for(action: StringName) -> int:
	return int(bindings.get(action, DEFAULT_KEYS[action]))


func set_binding(action: StringName, code: int) -> bool:
	if not DEFAULT_KEYS.has(action) or code <= 0 or code in RESERVED_KEYS:
		return false
	for other in DEFAULT_KEYS:
		if other != action and key_for(other) == code:
			return false
	bindings[action] = code
	_apply_bindings()
	_save_progress()
	return true


func reset_bindings() -> void:
	bindings.clear()
	_apply_bindings()
	_save_progress()


func set_camera_shake(value: bool) -> void:
	camera_shake = value
	_save_progress()


func set_assist(value: bool) -> void:
	aim_assist = value
	_save_progress()


func _apply_bindings() -> void:
	for action in DEFAULT_KEYS:
		InputMap.action_erase_events(action)
		var input := InputEventKey.new()
		input.physical_keycode = key_for(action)
		InputMap.action_add_event(action, input)


func save_audio(music: float, effects: float) -> void:
	music_volume = music
	effects_volume = effects
	_save_progress()


func record_score(score: int) -> void:
	if score > best_score:
		best_score = score
		_save_progress()


func complete_level(level: int, score: int, snapshot: Dictionary) -> void:
	trophy_runs[level] = true
	achievements["Primera victoria"] = true
	if snapshot.get("flawless",false):
		achievements["Sin perder una vida"] = true
	if snapshot.get("boss",false):
		achievements["Primer jefe"] = true
		if level == 5:
			achievements["Megáfono Supremo"] = true
	records[level] = maxi(int(records.get(level, 0)), int(snapshot.get("level_score",score)))
	if level < FINAL_STORY_LEVEL:
		level_entries[level + 1] = snapshot.duplicate(true)
		if level < LEVELS.size() and level + 1 >= unlocked_level:
			unlocked_entry = snapshot.duplicate(true)
	else:
		campaign_cleared = true
	if level == 3:
		next_stage_unlocked = true
	if int(saved_run.get("level", 0)) <= level:
		saved_run.clear()
	unlocked_level = maxi(unlocked_level, mini(level + 1, LEVELS.size()))
	best_score = maxi(best_score, score)
	_save_progress()


func start_new() -> void:
	_load_level(1, {})


func start_network(level: int, roster: Array, state: Dictionary = {}) -> void:
	if level >= 1 and level <= LEVELS.size():
		var network_entry := state.duplicate(true)
		network_entry["crew"] = roster
		_load_level(level, network_entry)


func open_roster_gallery(focus_ability := false) -> void:
	viewing_roster = true
	roster_preview_focus = focus_ability
	requested_level = 1
	duel_requested = false
	requested_crew = 1
	requested_profile = 0
	_change_scene("res://scenes/CharacterSelect.tscn")


func request_map_selection(level: int) -> void:
	var saved_crew: Variant = saved_run.get("crew", [])
	var profile := maxi(last_profile, 0)
	if last_profile < 0 and saved_crew is Array and not saved_crew.is_empty() and saved_crew[0] is Dictionary:
		profile = int(saved_crew[0].get("profile", 0))
	request_selection(level, 1, profile)


func request_selection(level: int, count: int = 1, initial_profile: int = 0) -> void:
	if level >= 1 and level <= unlocked_level:
		viewing_roster = false
		duel_requested = false
		requested_level = level
		requested_crew = clampi(count, 1, 4)
		requested_profile = initial_profile
		_change_scene("res://scenes/CharacterSelect.tscn")


func request_duel(roster_only := false, return_focus: StringName = &"Characters") -> void:
	duel_roster_return = return_focus
	viewing_roster = false
	duel_requested = true
	duel_roster_only = roster_only
	requested_crew = duel_count
	_change_scene("res://scenes/CharacterSelect.tscn")


func play_duel() -> void:
	tournament = null
	tournament_setup = false
	if duel_quick_mode:
		duel_training = false
		duel_quick_mode = false
		duel_devices.clear()
		duel_profiles.clear()
		duel_round_target = 2
	if duel_profiles.size() == duel_count:
		restart_duel()
	else:
		request_duel()


func confirm_duel_roster(choices: Array[int], seconds: int) -> void:
	if duel_roster_only:
		duel_profiles.assign(choices.map(CHARACTER_ROSTER.playable_id))
		duel_time = clampi(seconds, 30, 300)
		open_duel_menu(duel_roster_return)
	else:
		start_duel(choices, seconds)


func start_training() -> void:
	tournament = null
	tournament_setup = false
	duel_training = true
	duel_quick_mode = true
	duel_team_mode = false
	duel_devices = [-1, -2]
	start_duel([4, 5], 300)


func start_fair() -> void:
	duel_quick_mode = true
	tournament = null
	tournament_setup = false
	duel_training = false
	duel_team_mode = false
	duel_stage = 2
	duel_round_target = 1
	duel_loadout = 2
	duel_supply_interval = 10.0
	duel_lives = 3
	duel_grenades_enabled = false
	duel_abilities_enabled = true
	duel_devices = [-1, -2]
	start_duel([4, 5], 90)


func request_tournament() -> void:
	tournament = null
	tournament_setup = true
	duel_training = false
	duel_team_mode = false
	duel_count = 4
	request_duel()


func begin_tournament(choices: Array[int], seconds: int, aliases: Array[String] = []) -> void:
	duel_quick_mode = true
	tournament_setup = false
	tournament = preload("res://scripts/LocalTournament.gd").new()
	tournament.configure(choices, duel_devices, aliases)
	duel_time = seconds
	next_tournament_match()


func next_tournament_match() -> void:
	var pair: Vector2i = tournament.pair()
	duel_devices = [tournament.devices[pair.x], tournament.devices[pair.y]]
	start_duel([tournament.profiles[pair.x], tournament.profiles[pair.y]], duel_time)


func open_duel_stage_select() -> void:
	_change_scene("res://scenes/DuelStageSelect.tscn")


func open_duel_menu(focus: StringName) -> void:
	duel_menu_focus = focus
	return_to_menu(0, {})


func start_duel(choices: Array[int], seconds: int, _legacy_limit: int = 0) -> void:
	if choices.size() in [2, 3, 4]:
		duel_profiles.assign(choices.map(CHARACTER_ROSTER.playable_id))
		duel_time = clampi(seconds, 30, 300)
		duel_count = choices.size()
		if duel_team_mode and (duel_teams.size() != duel_count or 0 not in duel_teams or 1 not in duel_teams):
			duel_teams = [0, 1, 0, 1]
			duel_teams.resize(duel_count)
		duel_round_wins.resize(2 if duel_team_mode else duel_count)
		duel_round_wins.fill(0)
		duel_statistics.clear()
		for slot in duel_count:
			duel_statistics.append({})
		duel_elapsed = 0.0
		if duel_loadout == 3:
			duel_random_primary = [0, 1, 2, 8, 15, 18]
			duel_random_primary.shuffle()
			duel_random_secondary = [7, 13, 7, 13]
			duel_random_secondary.shuffle()
		_change_scene("res://scenes/DuelArena.tscn")


func restart_duel() -> void:
	start_duel(duel_profiles, duel_time)


func next_duel_round() -> void:
	_change_scene("res://scenes/DuelArena.tscn")


func start_with_roster(level: int, choices: Array[int], devices: Array[int] = []) -> bool:
	if loading or level < 1 or level > unlocked_level or choices.is_empty() or choices.size() > 4:
		return false
	var crew: Array[Dictionary] = []
	for choice in choices:
		crew.append({"profile": CHARACTER_ROSTER.playable_id(choice)})
	if pending_slot >= 0:
		if not create_slot(pending_slot, pending_overwrite, crew):
			return false
		crew.assign(saved_run["crew"])
		pending_slot = -1
		pending_overwrite = false
	last_profile = CHARACTER_ROSTER.playable_id(choices[0])
	local_campaign_devices = devices.duplicate()
	_load_level(level, {"crew": crew})
	return true


func open_new_game_slots() -> void:
	pending_slot = -1
	pending_overwrite = false
	picking_slot_to_load = false
	_change_scene(SLOT_MENU)


func open_load_game_slots() -> void:
	picking_slot_to_load = true
	_change_scene(SLOT_MENU)


func request_new_slot(index: int, overwrite: bool) -> void:
	if index < 0 or index >= SLOT_COUNT or (slot_summary(index).occupied and not overwrite):
		return
	pending_slot = index
	pending_overwrite = overwrite
	request_selection(1)


func close_slot_picker() -> void:
	history_return = &"Load" if picking_slot_to_load else &"New"
	return_to_menu(0, {})


func slot_summary(index: int) -> Dictionary:
	var state: Dictionary = SLOT_STORE.snapshot(_slot_config()) if index == active_slot else _other_slots.get(index, {})
	var progress: Dictionary = state.get("progress", {})
	var funds: Dictionary = state.get("market", {})
	var raw_resume: Variant = progress.get("saved_run", {})
	var resume: Dictionary = raw_resume if raw_resume is Dictionary else {}
	var unlocked := int(progress.get("unlocked_level", 1))
	var profile := int(progress.get("profile", -1))
	var crew: Variant = resume.get("crew", [])
	if crew is Array and not crew.is_empty() and crew[0] is Dictionary:
		profile = int(crew[0].get("profile", profile))
	var cleared := bool(progress.get("campaign_cleared", false))
	if cleared and unlocked == 5 and LEVELS.size() >= 6:
		unlocked = 6
		cleared = false
	var points := int(funds.get("points", 0))
	var balance := maxi(0, floori(float(points) / POINTS_PER_CREDIT) - int(funds.get("spent", 0)))
	var goods: Variant = funds.get("inventory", {})
	var occupied: bool = not resume.is_empty() or unlocked > 1 or cleared or profile >= 0 \
		or int(progress.get("best_score", 0)) > 0 or points > 0 or (goods is Dictionary and not goods.is_empty())
	var stored_entries: Variant = progress.get("level_entries", {})
	if unlocked < LEVELS.size() and stored_entries is Dictionary and stored_entries.has(unlocked + 1):
		unlocked += 1
	var saved_level := _resume_level(resume, unlocked)
	var levels_completed := unlocked if cleared or (stored_entries is Dictionary and stored_entries.has(unlocked + 1)) else unlocked - 1
	return {"occupied": occupied, "profile": CHARACTER_ROSTER.playable_id(profile) if profile >= 0 else -1, "credits": balance, "unlocked": unlocked,
		"cleared": cleared, "levels_completed": levels_completed, "difficulty": int(state.get("difficulty", 0)),
		"seconds": float(progress.get("play_seconds", -1.0)), "resume_level": saved_level,
		"checkpoint": saved_level > 0 and str(resume.get("checkpoint", "SpawnPoint")) != "SpawnPoint"}


func create_slot(index: int, overwrite: bool, crew: Array[Dictionary]) -> bool:
	if index < 0 or index >= SLOT_COUNT or crew.is_empty() or (slot_summary(index).occupied and not overwrite):
		return false
	var fresh_crew := crew.duplicate(true)
	for member: Dictionary in fresh_crew:
		member["base_weapon"] = WeaponCatalog.PISTOL
		member["starter_loadout"] = true
		member["ammo"] = 0
		member["weapon"] = 0
		member["special_selected"] = false
	var fresh := ConfigFile.new()
	fresh.set_value("progress", "version", 3)
	fresh.set_value("progress", "starter_armory", true)
	fresh.set_value("progress", "unlocked_level", 1)
	fresh.set_value("progress", "profile", int(crew[0].get("profile", 0)))
	fresh.set_value("progress", "saved_run", {"level": 1, "crew": fresh_crew})
	fresh.set_value("progress", "play_seconds", 0.0)
	fresh.set_value("options", "difficulty", difficulty)
	return _activate_slot(index, fresh)


func _activate_slot(index: int, config: ConfigFile) -> bool:
	var others := _other_slots.duplicate(true)
	if slot_summary(active_slot).occupied:
		others[active_slot] = SLOT_STORE.snapshot(_slot_config())
	others.erase(index)
	if not _write_slots(config, index, others):
		return false
	_other_slots = others
	active_slot = index
	_apply_slot(config)
	return true


func has_slots() -> bool:
	if not slot_read_error:
		for index in SLOT_COUNT:
			if slot_summary(index).occupied:
				return true
	return false


func can_continue() -> bool:
	return not slot_read_error and slot_summary(active_slot).occupied


func load_slot(index: int) -> bool:
	if loading or slot_read_error or index < 0 or index >= SLOT_COUNT or not slot_summary(index).occupied:
		return false
	if index != active_slot and not _activate_slot(index, SLOT_STORE.from_snapshot(_other_slots[index])):
		return false
	return continue_campaign()


func _resume_level(resume: Dictionary, unlocked: int) -> int:
	var level: Variant = resume.get("level", 0)
	return level if level is int and level >= 1 and level <= mini(unlocked, LEVELS.size()) else 0


func has_saved_run() -> bool:
	return _resume_level(saved_run, unlocked_level) > 0


func continue_campaign() -> bool:
	if loading or not can_continue():
		return false
	var level := _resume_level(saved_run, unlocked_level)
	if level == 0 and (campaign_cleared or level_entries.has(LEVELS.size() + 1)):
		requested_level = unlocked_level
		history_return = &"Select"
		return _change_scene(MENU)
	var resume := saved_run.duplicate(true) if level > 0 else {}
	if level == 0:
		level = unlocked_level
	var next_entry: Dictionary = level_entries.get(level, {}).duplicate(true)
	# Older checkpoints can carry health and weapons without a crew or profile.
	if last_profile >= 0:
		var player_state := resume if not resume.is_empty() else next_entry
		if not player_state.has("crew") and not player_state.has("profile"):
			player_state["profile"] = last_profile
	_load_level(level, next_entry, resume)
	return true


func advance(level: int) -> void:
	if level < LEVELS.size() and unlocked_level > level:
		_load_level(level + 1, level_entries.get(level + 1, {}))


func select_level(level: int) -> void:
	if level >= 1 and level <= unlocked_level:
		_load_level(level, {})


func entry_for(level: int) -> Dictionary:
	return entry if active_level == level else {}


func restart_level(level: int) -> void:
	var restart_entry := entry_for(level).duplicate()
	restart_entry["lives"] = MAX_LIVES
	discard_resume(level)
	_load_level(level, restart_entry)


func discard_resume(level: int) -> void:
	if int(saved_run.get("level", 0)) == level:
		saved_run.clear()
		_save_progress()


func take_resume() -> Dictionary:
	var resume := pending_resume
	pending_resume = {}
	return resume


func return_to_menu(level: int, snapshot: Dictionary) -> void:
	if level >= 1 and level <= unlocked_level and not snapshot.is_empty():
		saved_run = snapshot.duplicate(true)
		saved_run["level"] = level
		_save_progress()
	_change_scene(MENU)


func _load_level(level: int, snapshot: Dictionary, resume: Dictionary = {}) -> void:
	if loading:
		return
	loading = true
	var next_entry := snapshot.duplicate()
	var target: String = LEVELS[level - 1]
	var tree := get_tree()
	var was_paused := tree.paused
	tree.paused = true
	var overlay = _loading_overlay(level, not resume.is_empty())
	await tree.process_frame
	await tree.process_frame
	var status := tree.change_scene_to_file(target)
	if status == OK:
		if resume.is_empty() and trophy_runs.get(level,false) and not LanSession.playing:
			circuit[level] = int(circuit.get(level,0)) + 1
			trophy_runs.erase(level)
			_save_progress()
		active_level = level
		entry = next_entry
		pending_resume = resume.duplicate(true)
		tree.paused = false
	else:
		push_error("No se pudo cargar %s: %s" % [target, error_string(status)])
		tree.paused = was_paused
	overlay.dismiss(status != OK or DisplayPreferences.values.skip_cinematics)
	loading = false


func _loading_overlay(level: int, resuming := false) -> CanvasLayer:
	var overlay := preload("res://scripts/r9_extensos/MissionEntry.gd").new()
	add_child(overlay)
	overlay.present(level, resuming)
	return overlay


func _change_scene(path: String) -> bool:
	var tree := get_tree()
	var result := tree.change_scene_to_file(path)
	if result != OK:
		push_error("No se pudo cargar %s: %s" % [path, error_string(result)])
		return false

	tree.paused = false
	return true


func _save_progress() -> bool:
	return _write_slots(_slot_config(), active_slot, _other_slots)


func _slot_config() -> ConfigFile:
	var config := ConfigFile.new()
	config.set_value("progress", "unlocked_level", unlocked_level)
	config.set_value("progress", "best_score", best_score)
	config.set_value("progress", "unlocked_entry", unlocked_entry)
	config.set_value("progress", "saved_run", saved_run)
	config.set_value("progress", "level_entries", level_entries)
	config.set_value("progress", "next_stage_unlocked", next_stage_unlocked)
	config.set_value("progress", "campaign_cleared", campaign_cleared)
	config.set_value("progress", "plaza_intro_seen", plaza_intro_seen)
	config.set_value("progress", "play_seconds", play_seconds)
	config.set_value("progress", "version", 3)
	config.set_value("progress", "starter_armory", starter_armory)
	config.set_value("market", "equipped_primary", str(equipped_primary))
	config.set_value("market", "equipped_secondary", str(equipped_secondary))
	config.set_value("market", "equipped_blade", equipped_blade)
	config.set_value("progress", "profile", last_profile)
	config.set_value("options", "difficulty", difficulty)
	for pair in [["points",total_points],["spent",spent],["inventory",inventory],["records",records],["circuit",circuit],["trophy_runs",trophy_runs],["achievements",achievements],["receipts",receipts]]:
		config.set_value("market",pair[0],pair[1])
	return config


func _write_slots(config: ConfigFile, index: int, others: Dictionary) -> bool:
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "effects", effects_volume)
	config.set_value("options", "aim_assist", aim_assist)
	config.set_value("options", "camera_shake", camera_shake)
	config.set_value("options", "bindings", bindings)
	config.set_value("audio","master",master_volume)
	config.set_value("audio","interface",interface_volume)
	config.set_value("slots", "version", SLOT_STORE.VERSION)
	config.set_value("slots", "active", index)
	config.set_value("slots", "others", others)
	return SLOT_STORE.write(save_path, config)

func _dict(config: ConfigFile, key: String) -> Dictionary:
	var value = config.get_value("market", key, {})
	return value if value is Dictionary else {}

func set_difficulty(value: int) -> bool:
	var previous := difficulty
	difficulty = clampi(value, 0, 2)
	if difficulty == previous or _save_progress():
		return true
	difficulty = previous
	return false

func credits() -> int:
	return floori(float(total_points) / POINTS_PER_CREDIT) - spent

func rank(item: String) -> int:
	return maxi(0, int(inventory.get(item,0)))

func price(item: String) -> int:
	var goods: Dictionary = load("res://scripts/economy/Market.gd").GOODS
	if not goods.has(item):
		return 0
	var factor := pow(1.5,rank(item)) if item in ["health","speed"] else 1.0
	return ceili(float(goods[item][1]) * factor)

func purchase(item: String) -> bool:
	var goods: Dictionary = load("res://scripts/economy/Market.gd").GOODS
	var cost := price(item)
	if cost <= 0 or credits() < cost or rank(item) >= int(goods[item][2]):
		return false
	var previous := rank(item)
	inventory[item] = previous + 1
	spent += cost
	if _save_progress():
		return true
	inventory[item] = previous
	spent -= cost
	return false

func owns_primary(index: int) -> bool:
	if not starter_armory and last_profile >= 0 and index >= 0 and index < WeaponCatalog.BASE_COUNT:
		return true
	return index == WeaponCatalog.PISTOL or (index in WeaponCatalog.MARKET_PRIMARY
		and rank("arma/" + str(WeaponCatalog.ENTRIES[index].id)) > 0)


func owns_secondary(index: int) -> bool:
	return index in WeaponCatalog.MARKET_SECONDARY and rank("arma/" + str(WeaponCatalog.ENTRIES[index].id)) > 0


func buy_primary(index: int) -> bool:
	return index in WeaponCatalog.MARKET_PRIMARY and _buy_weapon(index, owns_primary(index))


func buy_secondary(index: int) -> bool:
	return index in WeaponCatalog.MARKET_SECONDARY and _buy_weapon(index, owns_secondary(index))


func weapon_available(index: int) -> bool:
	if index == WeaponCatalog.ENERGY:
		return campaign_cleared or bool(achievements.get("Megáfono Supremo", false))
	return unlocked_level >= int(WeaponCatalog.REQUIRED_LEVEL.get(index, 1))


func _buy_weapon(index: int, owned: bool) -> bool:
	var cost: int = WeaponCatalog.PRICES.get(index, 0)
	if cost <= 0 or owned or credits() < cost or LanSession.playing \
			or not weapon_available(index):
		return false
	var item := "arma/" + str(WeaponCatalog.ENTRIES[index].id)
	inventory[item] = 1
	spent += cost
	if _save_progress():
		return true
	inventory.erase(item)
	spent -= cost
	return false


func equip_primary(index: int) -> bool:
	if not owns_primary(index) or LanSession.playing:
		return false
	var previous := equipped_primary
	equipped_primary = WeaponCatalog.ENTRIES[index].id
	if _save_progress():
		return true
	equipped_primary = previous
	return false


func equipped_primary_index() -> int:
	var index := WeaponCatalog.primary_index(equipped_primary)
	return index if owns_primary(index) else -1


func equip_secondary(index: int) -> bool:
	if not owns_secondary(index) or LanSession.playing:
		return false
	var previous := equipped_secondary
	equipped_secondary = WeaponCatalog.ENTRIES[index].id
	if _save_progress():
		return true
	equipped_secondary = previous
	return false


func equipped_secondary_index() -> int:
	var index := WeaponCatalog.secondary_index(equipped_secondary)
	return index if owns_secondary(index) else -1


func owns_blade(id: String) -> bool:
	return id == "cuchillo" or rank("arma/" + id) > 0

func purchase_blade(id: String) -> bool:
	var blades := preload("res://scripts/HybridLoadout.gd").BLADES
	if not blades.has(id) or owns_blade(id) or LanSession.playing:
		return false
	var cost: int = blades[id][4]
	if credits() < cost:
		return false
	var key := "arma/" + id
	inventory[key] = 1
	spent += cost
	if _save_progress():
		return true
	inventory.erase(key)
	spent -= cost
	return false

func equip_blade(id: String) -> bool:
	if not preload("res://scripts/HybridLoadout.gd").BLADES.has(id) or not owns_blade(id) or LanSession.playing:
		return false
	var previous := equipped_blade
	equipped_blade = id
	if _save_progress():
		return true
	equipped_blade = previous
	return false


func consume(item: String) -> bool:
	var count := rank(item)
	if count == 0:
		return false
	inventory[item] = count - 1
	if _save_progress():
		return true
	inventory[item] = count
	return false

func award(level: int, key: String, points: int) -> void:
	var receipt := "%d/%d/%s" % [level,int(circuit.get(level,0)),key]
	if points <= 0 or receipts.has(receipt):
		return
	receipts[receipt] = points
	total_points += points
	if not _save_progress():
		receipts.erase(receipt)
		total_points -= points

func open_market(host: Node, tab := "Mercado") -> void:
	if is_instance_valid(market):
		return
	market = load("res://scripts/economy/Market.gd").new()
	market.set("page",tab)
	host.add_child(market)
