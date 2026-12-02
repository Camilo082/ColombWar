extends Node2D

const CampaignHUDPresentation = preload("res://scripts/CampaignHUDPresentation.gd")
const WeaponCatalog := preload("res://scripts/WeaponCatalog.gd")
const Enemy = preload("res://scripts/Enemy.gd")
const Pickup = preload("res://scripts/Pickup.gd")
const AmmoBox = preload("res://scripts/AmmoBox.gd")
const Breakable = preload("res://scripts/Breakable.gd")
const CharacterSpecialAdapter = preload("res://scripts/CharacterSpecialAdapter.gd")
const CrewHUD = preload("res://scripts/CrewHUD.gd")
const PlayerControls = preload("res://scripts/PlayerControls.gd")
const SideMission = preload("res://scripts/SideMission.gd")
const ENEMY_POINTS: int = 100
const PICKUP_POINTS: int = 50
const COMBO_WINDOW: float = 4.0
const MAX_MULTIPLIER: int = 5

@export var level_number: int = 1
@export var finish_enemy_path: NodePath
@export var boss_reward_points := 0
@export var exit_guards: PackedStringArray
@export var mission_text: String = "Alcanza la bandera"
@export var arena_entry_x: float = -1.0
@export var arena_objective: String = "Derrota al guardián de la plaza"
@export var checkpoint_layout: String = ""
@export var legacy_checkpoints: Dictionary[String, String] = {}

var entry_score := 0
var score: int = 0
var enemies_defeated: int = 0
var completed: bool = false
var lives: int = Campaign.MAX_LIVES
var level_life_lost := false
var boss_reward := 0
var removed_objects: Array[String] = []
var combo: int = 0
var combo_time: float = 0.0
var arena_reached: bool = false
var crew: Array[Node] = []
var mission_time: float = 0.0
var secondary_medals: int = 0
var medals_collected: int = 0
var side_mission: SideMission

@onready var player = $Player
@onready var score_label: Label = $StageHUD/ScoreStatus/Points
@onready var lives_label: Label = $StageHUD/ScoreStatus/Lives
@onready var combo_label: Label = $StageHUD/ScoreStatus/Combo
@onready var mission_label: Label = $StageHUD/MissionStatus/Message
@onready var grenade_label: Label = $StageHUD/AmmoStatus/Grenades
@onready var secondary_label: Label = $StageHUD/MissionStatus/Secondary
@onready var ammo_indicator = $StageHUD/AmmoStatus/Counter
@onready var run_menu = $StageHUD/RunMenu
@onready var level_goal = $LevelGoal
@onready var finish_enemy: Node = get_node_or_null(finish_enemy_path) if not finish_enemy_path.is_empty() else null


func _ready() -> void:
	preload("res://scripts/MobileControls.gd").attach(self)
	Sound.play_stage(level_number)
	var entry := Campaign.entry_for(level_number)
	var resume := Campaign.take_resume()
	if not resume.is_empty() and not checkpoint_layout.is_empty() and resume.get("checkpoint_layout", "") != checkpoint_layout:
		# Preserve the crew and campaign progress when the route itself is replaced.
		for key in ["removed", "boss_hp", "secondary_medals", "medals_collected", "side_mission_progress"]:
			resume.erase(key)
		resume["checkpoint"] = legacy_checkpoints.get(str(resume.get("checkpoint", "")), "SpawnPoint")
	var state := resume if not resume.is_empty() else entry
	score = int(state.get("score", 0))
	entry_score = int(state.get("entry_score", score))
	enemies_defeated = int(state.get("enemies", 0))
	lives = clampi(int(state.get("lives", Campaign.MAX_LIVES)), 1, Campaign.MAX_LIVES)
	_setup_crew(state, not resume.is_empty())
	var presentation := CampaignHUDPresentation.new()
	presentation.name = "CampaignHUDPresentation"
	$StageHUD.add_child(presentation)
	mission_time = float(resume.get("mission_time", 0.0))
	level_life_lost = bool(resume.get("level_life_lost", not resume.is_empty() and lives < Campaign.MAX_LIVES))
	secondary_medals = int(resume.get("secondary_medals", 0))
	medals_collected = int(resume.get("medals_collected", secondary_medals))
	side_mission = SideMission.new(level_number, int(resume.get("side_mission_progress", 0)), level_life_lost)
	if not resume.has("side_mission_progress"):
		_restore_legacy_mission(resume.get("removed", []))
	update_secondary()
	if finish_enemy != null and finish_enemy.has_method(&"balance_for_party"):
		finish_enemy.call(&"balance_for_party", crew.size())
	run_menu.restart_requested.connect(_restart_level)
	run_menu.menu_requested.connect(_return_to_menu)
	level_goal.restart_requested.connect(_restart_level)
	level_goal.menu_requested.connect(_return_to_menu)
	level_goal.next_requested.connect(_on_next_level)
	level_goal.completed.connect(_on_level_completed)
	if finish_enemy != null:
		level_goal.monitoring = false
	mission_label.text = mission_text
	if finish_enemy != null and arena_entry_x < 0.0:
		mission_label.text = arena_objective
	_update_score()
	_update_lives()

	if not resume.is_empty():
		_restore_checkpoint(resume)

	for child in get_children():
		if str(child.name) in removed_objects:
			if child is Breakable:
				child.restore_drop()
			child.queue_free()
			continue
		if child is Enemy:
			if not LanSession.playing:
				child.apply_campaign_difficulty(level_number, Campaign.difficulty)
			child.defeated.connect(_on_enemy_defeated.bind(child))
		elif child is Breakable:
			child.broken.connect(_on_prop_broken.bind(child))
		else:
			register_pickup(child)
	if not exit_guards.is_empty():
		_update_exit_access()
	if LanSession.playing:
		LanSession.attach(self)


func _restore_legacy_mission(removed: Array) -> void:
	for child in get_children():
		if str(child.name) not in removed:
			continue
		if child is Enemy:
			side_mission.record(SideMission.Event.ENEMY)
		elif child is Breakable:
			side_mission.record(SideMission.Event.PROP)


func _setup_crew(state: Dictionary, resumed: bool) -> void:
	var profiles: Array = state.get("crew", [state])
	if profiles.is_empty():
		profiles = [state]
	player.special_ammo_changed.connect(ammo_indicator.set_rounds)
	player.health_changed.connect($StageHUD/HealthHUD.set_health)
	player.grenades_changed.connect(_update_grenades)
	var camera = $LevelCamera
	var player_scene: PackedScene
	if profiles.size() > 1:
		player_scene = load("res://scenes/Player.tscn") as PackedScene
	for index in range(mini(profiles.size(), 4)):
		var member = player
		if index > 0:
			member = player_scene.instantiate()
			member.name = "Player%d" % (index + 1)
			member.player_slot = index
			member.respawn_point = player.respawn_point
			member.position = player.position + Vector2(index * 37.0, 0.0)
			add_child(member)
			camera.track(member)
		for peer in crew:
			peer.add_collision_exception_with(member)
			member.add_collision_exception_with(peer)
		crew.append(member)
		var saved: Dictionary = profiles[index]
		member.set_profile(int(saved.get("profile", 0)), profiles.size() > 1)
		if not LanSession.playing:
			member.max_health += Campaign.rank("health")
			member.health = member.max_health
			member.move_speed *= 1.0 + 0.04 * Campaign.rank("speed")
			member.health_changed.emit(member.health)
		CharacterSpecialAdapter.attach(member)
		if not LanSession.playing:
			var secondary := Campaign.equipped_secondary_index()
			if secondary >= 0:
				member.equipped_special = WeaponCatalog.MARKET_SECONDARY.find(secondary) + 1
		member.restore_loadout(int(saved.get("ammo", 0)), int(saved.get("weapon", 0)))
		if index == 0 and not resumed and not LanSession.playing and member.special_ammo == 0 and Campaign.consume("ammo"):
			member.grant_special_ammo(12)
		member.restore_grenades(int(saved.get("grenades", 0)))
		var default_weapon: int = WeaponCatalog.PISTOL if Campaign.starter_armory and not LanSession.playing else member.base_weapon
		member.base_weapon = WeaponCatalog.restore_primary(int(saved.get("base_weapon", default_weapon)), default_weapon)
		member.starter_loadout = bool(saved.get("starter_loadout", member.base_weapon == WeaponCatalog.PISTOL))
		member.special_selected = member.special_ammo > 0 and bool(saved.get("special_selected", true))
		if not LanSession.playing:
			var selected_primary := Campaign.equipped_primary_index()
			if selected_primary >= 0:
				member.base_weapon = selected_primary
				member.starter_loadout = true
		member.set_campaign_hybrid(true)
		member.hybrid.set_principal(member.base_weapon)
		if not LanSession.playing:
			member.hybrid.set_secondary(Campaign.equipped_secondary_index())
			member.hybrid.set_blade(Campaign.equipped_blade)
		member.hybrid.mode = member.hybrid.slot_for_catalog(member.base_weapon)
		var saved_hybrid = saved.get("hybrid", [])
		if saved_hybrid is Array:
			member.hybrid.restore(saved_hybrid)
			if not LanSession.playing and Campaign.equipped_primary_index() >= 0:
				member.hybrid.set_principal(Campaign.equipped_primary_index())
			if not LanSession.playing and Campaign.equipped_secondary_index() >= 0:
				member.hybrid.set_secondary(Campaign.equipped_secondary_index())
		if not LanSession.playing:
			member.hybrid.set_blade(Campaign.equipped_blade)
		if saved.has("health"):
			member.health = clampi(int(saved.get("health", member.max_health)), 1, member.max_health)
			member.health_changed.emit(member.health)
		if resumed:
			member.shots_fired = int(saved.get("shots_fired", 0))
			member.shots_hit = int(saved.get("shots_hit", 0))
		member.defeated.connect(_on_player_defeated.bind(member))
	var hud := CrewHUD.new()
	hud.name = "CrewStatus"
	add_child(hud)
	hud.configure(crew)
	if crew.size() > 1 and not LanSession.playing:
		_sync_campaign_devices()
		Input.joy_connection_changed.connect(_on_controller_changed)


func _on_controller_changed(_device: int, _connected: bool) -> void:
	_sync_campaign_devices()


func _sync_campaign_devices() -> void:
	var bindings := PlayerControls.campaign_assignments(crew.size(), Input.get_connected_joypads(), Campaign.local_campaign_devices)
	Campaign.local_campaign_devices = bindings
	for index in crew.size():
		crew[index].controls.locked_slot = true
		crew[index].controls.assigned_joypad = bindings[index]


func _process(delta: float) -> void:
	if not completed:
		mission_time += delta
	if combo > 0:
		combo_time -= delta
		if combo_time <= 0.0:
			_reset_combo()
	if not completed and not arena_reached and arena_entry_x >= 0.0:
		for member in crew:
			if member.position.x >= arena_entry_x:
				arena_reached = true
				mission_label.text = arena_objective
				if not exit_guards.is_empty():
					_update_exit_access()
				break


func register_pickup(child: Node) -> void:
	if child is Pickup:
		child.collected.connect(_on_pickup_collected.bind(child))
	elif child is AmmoBox:
		child.ammo_collected.connect(ammo_indicator.show_pickup)
		child.ammo_collected.connect(_on_ammo_collected.bind(child))


func _on_prop_broken(prop: Node) -> void:
	if completed or str(prop.name) in removed_objects:
		return
	removed_objects.append(str(prop.name))
	side_mission.record(SideMission.Event.PROP)
	update_secondary()


func _on_enemy_defeated(enemy: Node) -> void:
	if completed or str(enemy.name) in removed_objects:
		return

	enemies_defeated += 1
	side_mission.record(SideMission.Event.ENEMY)
	update_secondary()
	removed_objects.append(str(enemy.name))
	combo = mini(combo + 1, MAX_MULTIPLIER)
	combo_time = COMBO_WINDOW
	combo_label.text = "Combo ×%d" % combo
	combo_label.show()
	_reward(str(enemy.name), ENEMY_POINTS * combo)
	if str(enemy.name) in exit_guards:
		_update_exit_access()
	if enemy == finish_enemy:
		boss_reward = 15000 if level_goal.final_stage and not level_goal.next_stage_available else 7500
		if level_number == 2:
			boss_reward = 2500
		if boss_reward_points > 0:
			boss_reward = boss_reward_points
		_reward("boss",boss_reward)
		level_goal.finish()


func _update_exit_access() -> void:
	for guard_name in exit_guards:
		if guard_name not in removed_objects:
			level_goal.set_deferred("monitoring", false)
			level_goal.get_node("Flag").modulate = Color("#827f81")
			return
	level_goal.set_deferred("monitoring", true)
	level_goal.get_node("Flag").modulate = Color.WHITE
	if arena_reached:
		mission_label.text = "Alcanza la salida del recinto"


func _on_pickup_collected(pickup: Node) -> void:
	if not completed and str(pickup.name) not in removed_objects:
		removed_objects.append(str(pickup.name))
		_reward(str(pickup.name),PICKUP_POINTS)
		if pickup is Pickup and pickup.kind == Pickup.Kind.MEDAL:
			medals_collected += 1
			if secondary_medals < 3:
				secondary_medals += 1
				update_secondary()
				if secondary_medals == 3:
					_reward("medals",200)
					for member in crew:
						member.boost_left = 12.0


func update_secondary() -> void:
	secondary_label.text = "Medallas %d/3%s" % [secondary_medals, " · +200" if secondary_medals == 3 else ""]

	secondary_label.text += "\n" + side_mission.status()


func _on_ammo_collected(_rounds: int, pickup: Node) -> void:
	_on_pickup_collected(pickup)


func _reward(key: String, points: int) -> void:
	if not LanSession.playing:
		Campaign.award(level_number,key,points)
	_add_score(points)

func _add_score(points: int) -> void:
	score += points
	_update_score()
	if not LanSession.playing:
		Campaign.record_score(score)


func _update_score() -> void:
	score_label.text = "%d puntos" % score


func _update_lives() -> void:
	lives_label.text = "%d vidas" % lives


func _update_grenades(count: int) -> void:
	grenade_label.text = "%d granadas" % count


func _reset_combo() -> void:
	combo = 0
	combo_label.hide()


func _on_player_defeated(member: Node) -> void:
	_reset_combo()
	level_life_lost = true
	side_mission.record(SideMission.Event.LIFE_LOST)
	update_secondary()
	lives = maxi(0, lives - 1)
	if lives == 0 and not LanSession.playing and Campaign.consume("life"):
		lives = 1
	_update_lives()
	if lives > 0:
		member.retry_from_checkpoint()
		for peer in crew:
			if peer != member and peer.health > 0 and absf(peer.position.x - member.position.x) > 720.0:
				peer.resume_at_checkpoint(peer.health)
	else:
		if not LanSession.playing:
			Campaign.discard_resume(level_number)
		run_menu.show_defeat()


func _on_level_completed() -> void:
	if completed:
		return
	completed = true
	Sound.play_music(&"victory")
	var challenge_reward := side_mission.reward if side_mission.achieved() else 0
	if challenge_reward > 0 and (not LanSession.playing or LanSession.is_host()):
		_reward("objective",challenge_reward)
	_reward("finish",3000)
	if not level_life_lost:
		_reward("flawless",2000)
	if not LanSession.playing:
		Campaign.complete_level(level_number, score, _run_stats())
	mission_label.text = "Ruta asegurada"
	_reset_combo()
	$StageHUD/AmmoStatus.hide()
	level_goal.show_results(level_number, score, enemies_defeated)
	var fired := 0
	var hits := 0
	for member in crew:
		fired += member.shots_fired
		hits += member.shots_hit
	level_goal.show_statistics(mission_time, fired, hits, secondary_medals == 3)
	level_goal.show_objectives(medals_collected, side_mission, boss_reward, challenge_reward)
	if side_mission.achieved() and side_mission.event == SideMission.Event.LIFE_LOST:
		secondary_label.text = "Medallas %d/3\nSin perder vidas ✓" % secondary_medals
	for member in crew:
		if member.health > 0:
			member.play_victory(level_goal.final_stage)
	if level_goal.final_stage:
		run_menu.set_process_input(false)
		if not LanSession.playing or LanSession.is_host():
			get_tree().paused = true


func _restart_level() -> void:
	if LanSession.playing:
		LanSession.restart()
	else:
		Campaign.restart_level(level_number)


func _on_next_level() -> void:
	if LanSession.playing:
		LanSession.advance()
	else:
		Campaign.advance(level_number)


func _run_stats() -> Dictionary:
	var members: Array[Dictionary] = []
	for member in crew:
		members.append({
			"profile": member.profile_index,
			"health": member.health,
			"ammo": member.special_ammo,
			"weapon": member.special_weapon,
			"grenades": member.grenades,
			"base_weapon": member.base_weapon,
			"hybrid": member.hybrid.snapshot(),
			"starter_loadout": member.starter_loadout,
			"special_selected": member.special_selected,
			"shots_fired": member.shots_fired,
			"shots_hit": member.shots_hit,
		})
	return {
		"score": score,
		"level_score": score - entry_score,
		"flawless": not level_life_lost,
		"boss": boss_reward > 0,
		"enemies": enemies_defeated,
		"lives": lives,
		"ammo": player.special_ammo,
		"weapon": player.special_weapon,
		"grenades": player.grenades,
		"crew": members,
	}


func _return_to_menu() -> void:
	if LanSession.playing:
		LanSession.leave()
		return
	Campaign.return_to_menu(level_number, _checkpoint_data() if not completed and lives > 0 else {})

func save_checkpoint() -> void:
	if not LanSession.playing and not completed and lives > 0 and is_node_ready():
		Campaign.saved_run = _checkpoint_data()
		Campaign.saved_run["level"] = level_number
		Campaign._save_progress()

func _checkpoint_data() -> Dictionary:
	var resume := _run_stats()
	resume["entry_score"] = entry_score
	resume["removed"] = removed_objects
	resume["health"] = player.health
	resume["mission_time"] = mission_time
	resume["level_life_lost"] = level_life_lost
	resume["secondary_medals"] = secondary_medals
	resume["medals_collected"] = medals_collected
	resume["side_mission_progress"] = side_mission.progress
	resume["checkpoint"] = str(get_path_to(player.respawn_point))
	if not checkpoint_layout.is_empty():
		resume["checkpoint_layout"] = checkpoint_layout
	if is_instance_valid(finish_enemy):
		resume["boss_hp"] = maxi(finish_enemy.hit_points, 1)
	return resume

func _restore_checkpoint(resume: Dictionary) -> void:
	removed_objects.assign(resume.get("removed", []))
	var marker := get_node_or_null(NodePath(resume.get("checkpoint", "SpawnPoint"))) as Marker2D
	if marker != null and marker.get_parent().has_method(&"activate"):
		marker.get_parent().call(&"activate", player)
	elif marker != null:
		for member in crew:
			member.respawn_point = marker
	if not resume.has("crew"):
		player.health = clampi(int(resume.get("health", player.max_health)), 1, player.max_health)
	for member in crew:
		member.resume_at_checkpoint(member.health)
	if is_instance_valid(finish_enemy):
		finish_enemy.call(&"restore_health", maxi(1, int(resume.get("boss_hp", finish_enemy.hit_points))))

