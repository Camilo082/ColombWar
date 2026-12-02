extends CharacterBody2D

const DuelMasterArt := preload("res://scripts/DuelMasterArt.gd")
const HybridLoadout := preload("res://scripts/HybridLoadout.gd")
var hybrid := HybridLoadout.new()
var hybrid_shot_left := 0.0

signal health_changed(current_health: int)
signal special_ammo_changed(rounds: int, weapon: int)
signal grenades_changed(count: int)
signal defeated
signal damaged
signal repositioned

enum Weapon { NORMAL, POWER, TRIPLE, RAPID, ENERGY, ARC, CRYO, PLASMA, TRICOLOR }

const Projectile = preload("res://scripts/Projectile.gd")
const Roster = preload("res://scripts/Roster.gd")
const PlayerControls = preload("res://scripts/PlayerControls.gd")
const CombatArea = preload("res://scripts/CombatArea.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")
const ABILITY_CUES := {0: &"firmes", 1: &"petro", 2: &"uribe", 4: &"duque", 5: &"cepeda"}
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/Projectile.tscn")
const GRENADE_SCENE: PackedScene = preload("res://scenes/Grenade.tscn")
const MAX_GRENADES: int = 6
const SHOT_OFFSET := Vector2(24.0, -12.0)
# Barrel tips in the six 80 × 80 cells of Petro's run_shoot clip.
const PETRO_RUN_BARRELS := [
	Vector2(63, 53), Vector2(64, 53), Vector2(65, 53),
	Vector2(63, 50), Vector2(61, 53), Vector2(61, 53),
]
# Front hand centers, ordered like the cells of manos_agarre.png.
const ABELARDO_HANDS := [
	[Vector2(52,46), Vector2(53,44), Vector2(52,44), Vector2(52,46), Vector2(52,46), Vector2(52,45)],
	[Vector2(57,46), Vector2(58,47), Vector2(59,46), Vector2(53,48), Vector2(55,47), Vector2(53,48)],
	[Vector2(54,54), Vector2(53,40), Vector2(52,43), Vector2(53,44), Vector2(53,39), Vector2(54,53)],
	[Vector2(57,43), Vector2(56,41), Vector2(57,43), Vector2(57,43)],
]
const ABELARDO_GRIP_CLIPS := {
	&"idle": [0, [0,1,2,3,4,5]],
	&"run": [1, [0,1,2,3,4,5]],
	&"run_shoot": [1, [0,1,2,3,4,5]],
	&"jump": [2, [0,1,2,3]],
	&"fall": [2, [2,4,1]],
	&"land": [2, [5,0,-1]],
	&"shoot": [3, [0,1,2,3]],
}
const FOREGRIP := Vector2(18, 2)
const EMBEDDED_BARRELS := {
	&"petro": {
		&"jump": [Vector2(58,59), Vector2(63,46), Vector2(63,42), Vector2(65,41)],
		&"fall": [Vector2(65,41), Vector2(60,46)],
		&"run_shoot": PETRO_RUN_BARRELS,
		&"shoot": [Vector2(68,46), Vector2(71,40), Vector2(69,44), Vector2(65,46)],
	},
	&"uribe": {
		&"jump": [Vector2(59,64), Vector2(59,49), Vector2(61,49), Vector2(60,46)],
		&"fall": [Vector2(60,46), Vector2(59,48)],
		&"run_shoot": [Vector2(62,55), Vector2(59,56), Vector2(61,57), Vector2(57,54), Vector2(60,55), Vector2(60,51)],
		&"shoot": [Vector2(69,44), Vector2(71,36), Vector2(67,45), Vector2(68,45)],
	},
}
const FALL_MARGIN: float = 64.0
const MAX_HEALTH: int = 3
const CONTACT_INVULNERABILITY: float = 0.9
const SPECIAL_DAMAGE: int = 2
const MAX_SPECIAL_AMMO: int = 20

@export var respawn_point: Marker2D
@export_range(0, 5) var profile_index: int = 0
@export_range(0, 3) var player_slot: int = 0

@export_group("Movimiento")
@export var move_speed: float = 260.0
@export var ground_acceleration: float = 4320.0
@export var ground_friction: float = 4760.0
@export var ground_turn_acceleration: float = 6900.0
@export var air_acceleration: float = 2520.0
@export var air_turn_acceleration: float = 3720.0
@export var air_deceleration: float = 2250.0

@export_group("Salto")
@export var jump_speed: float = 470.0
@export var rise_gravity: float = 980.0
@export var fall_gravity: float = 1150.0
@export var max_fall_speed: float = 850.0
@export var release_speed: float = 210.0
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.12
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.12

@export_group("Maniobras")
@export var slide_speed: float = 390.0
@export var slide_duration: float = 0.32
@export var dodge_speed: float = 510.0
@export var dodge_duration: float = 0.15
@export var dodge_cooldown: float = 0.85
@export_range(0.0, 0.15, 0.01) var dodge_guard: float = 0.09
@export_range(0.0, 0.25, 0.01) var melee_buffer_time: float = 0.12
@export var direction_snap: bool = true
@export_range(0.05, 0.5, 0.01) var footstep_interval: float = 0.18
@export var landing_feedback_speed: float = 175.0
@export_range(0.0, 180.0, 5.0) var impact_push_speed := 105.0

var health: int = MAX_HEALTH
var duel_damage_locked := false
var damage_flash: Tween
var damage_cooldown: float = 0.0
var facing: float = 1.0
var special_ammo: int = 0
var special_weapon: int = Weapon.NORMAL
var rapid_cooldown: float = 0.0
var fire_buffer_left: float = 0.0
var melee_buffer_left := 0.0
var impact_push := 0.0
var grenades: int = 0
var coyote_left: float = 0.0
var jump_buffer_left: float = 0.0
var variable_jump: bool = false
var recoil_time: float = 0.0
var recoil_strength: float = 2.0
var max_health: int = MAX_HEALTH
var controls := PlayerControls.new()
var profile = Roster.profile(0)
var base_weapon: int = 0
var starter_loadout := false
var equipped_special: int = Weapon.NORMAL
var special_selected: bool = true
var ability_left: float = 0.0
var shield_left: float = 0.0
var melee_left: float = 0.0
var burst_left: int = 0
var smg_rounds := 0
var smg_delay := 0.0
var burst_delay: float = 0.0
var stomp_pending: bool = false
var coop: bool = false
const CharacterSpecialAdapterScript := preload("res://scripts/CharacterSpecialAdapter.gd")
var tournament_melee_allowed := true
var tournament_guns_only := false
var echo_left := 0.0
var echo_center := Vector2.ZERO
var energy_counter_left := 0.0
var resonance_pulses := 0
var resonance_delay := 0.0
var resonance_center := Vector2.ZERO
var bastion_center := Vector2.ZERO
var ultimate_pulses := 0
var ultimate_delay := 0.0
var alternate_power := false
var campaign_hybrid := false
var campaign_visuals := {}

func hybrid_combat() -> bool:
	return duel or campaign_hybrid

func set_campaign_hybrid(enabled: bool) -> void:
	if duel or campaign_hybrid == enabled:
		return
	campaign_hybrid = enabled
	hybrid.set_campaign(enabled)
	if enabled:
		campaign_visuals = {"frames": sprite.sprite_frames, "scale": sprite.scale, "offset": sprite.offset, "material": sprite.material, "shadow": $Shadow.visible}
		DuelMasterArt.enable(self)
	else:
		sprite.sprite_frames = campaign_visuals.frames
		sprite.scale = campaign_visuals.scale
		sprite.offset = campaign_visuals.offset
		sprite.material = campaign_visuals.material
		$Shadow.visible = campaign_visuals.shadow
		sprite.speed_scale = 1
		sprite.play(&"idle")
		guarding = false
		_reset_duel_combo()
		_cancel_duel_attack()
		hybrid.cancel_reload()

var duel: bool = false
var duel_team := -1
var duel_grenades_enabled := false
var duel_abilities_enabled := true
var duel_weapon_time := 0.0
var duel_previous_weapon: Array[int] = []
var duel_damage_dealt := 0.0
var duel_damage_received := 0.0
var duel_eliminations := 0
var duel_powers_used := 0
var duel_lives_left := 1
var duel_respawn_guard := 0.0
var guard_left := 0.0
var guarding := false
var combat_energy := 1.0
var combo_step := 0
var air_jump_ready := true
var ignored_drop_floor: PhysicsBody2D
var drop_floor_left := 0.0
var duel_hit_pause := 0.0
var combo_left := 0.0
# Versus: estados de ataque separados de las armas de campaña.
var duel_attack_left := 0.0
var duel_strike_left := 0.0
var duel_attack_kind := 0 # 1 ligero, 2 fuerte, 3 aéreo, 4 lanzador
var duel_attack_step := 0
var duel_attack_facing := 1.0
var duel_attack_aim := 0.0
var duel_buffer_kind := 0
var duel_buffer_left := 0.0
var duel_stun_left := 0.0
var duel_combo_target := -1
var duel_combo_display := 0
var duel_combo_display_left := 0.0
var duel_slow_left: float = 0.0
var last_attacker: int = -1
var shots_fired: int = 0
var shots_hit: int = 0
var boost_left: float = 0.0
var maneuver_left: float = 0.0
var maneuver_speed: float = 0.0
var maneuver_direction: float = 1.0
var dodge_left: float = 0.0
var dodge_guard_left: float = 0.0
var sliding: bool = false
var step_time: float = 0.0
const FIRMES_DURATION: float = 6.0
const FIRMES_RATE: float = 1.25
const FIRMES_DAMAGE: float = 1.25
const WEAPON_LENGTHS := [18, 19, 16, 21, 20, 18, 14, 12, 18]
const FLASH_LENGTHS := [12, 17, 8, 21, 16, 14, 9, 8, 10, 16, 19, 15, 13, 18, 15]
const FLASH_WIDTHS := [4, 8, 3, 10, 7, 8, 4, 3, 4, 6, 8, 4, 8, 9, 6]
const PISTOL_GRIP := preload("res://scripts/PistolGrip.gdshader")
var pistol_grip: ShaderMaterial
const WeaponCatalog := preload("res://scripts/WeaponCatalog.gd")
const BARREL_ART := {
	&"petro": preload("res://assets/player/weapons/hd/trim_shotgun.png"),
	&"uribe": preload("res://assets/player/weapons/hd/trim_machine.png"),
}
var firmes_left: float = 0.0
var partial_damage_fifths: float = 0
var skill_adapter: Node
var shot_art: int = 0
var shot_direction := Vector2.RIGHT
@onready var weapon_rig: Node2D = $WeaponRig
@onready var weapon_sprite: Sprite2D = $WeaponRig/WeaponSprite
@onready var muzzle_point: Marker2D = $WeaponRig/MuzzlePoint
@onready var hands_art: Sprite2D = $WeaponGripHands
@onready var flash_art: Sprite2D = $Muzzle/Flash
@onready var barrel_tip_art: Sprite2D = $BarrelTip

const MUZZLE_COLORS := [Color("#c5ece1"), Color("#ff945e"), Color(1, 0.82, 0.52), Color(0.58, 1, 0.81)]

@onready var spawn_position: Vector2 = global_position
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var sprite_origin: Vector2 = sprite.position
@onready var sprite_authored_scale: Vector2 = sprite.scale
@onready var muzzle: Polygon2D = $Muzzle
@onready var authored_speed: float = move_speed
@onready var authored_jump: float = jump_speed


func _ready() -> void:
	sprite.frame_changed.connect(_sync_pose_weapon)
	add_to_group(&"crew")
	sprite.animation_finished.connect(_on_animation_finished)
	set_profile(profile_index, false)


func set_profile(index: int, team: bool) -> void:
	profile_index = Roster.playable_id(index)
	profile = Roster.profile(profile_index)
	coop = team
	controls.slot = player_slot
	controls.solo = not team
	move_speed = profile.run_speed if profile_index != 0 else authored_speed
	jump_speed = profile.jump_speed if profile_index != 0 else authored_jump
	max_health = profile.max_health
	health = max_health
	base_weapon = profile.primary
	firmes_left = 0.0
	partial_damage_fifths = 0
	duel_slow_left = 0.0
	$Shadow.visible = profile.visual_theme != &"oil"
	muzzle.hide()
	$EquippedWeapon.hide()
	sprite.offset = Vector2.ZERO
	sprite.sprite_frames = profile.frames
	var idle_frame := sprite.sprite_frames.get_frame_texture(&"idle", 0)
	var premium := profile_index < 3 and idle_frame.get_size() == Roster.PREMIUM_CELL
	sprite.scale = sprite_authored_scale * (0.5 if premium else 1.0)
	barrel_tip_art.texture = BARREL_ART.get(profile.visual_theme)
	barrel_tip_art.hide()
	sprite.play(&"idle")
	_sync_weapon(_weapon_art_index(), Vector2(facing, 0))
	_update_firmes_visual()
	health_changed.emit(health)


func _physics_process(delta: float) -> void:
	if health <= 0:
		return

	controls.sample()
	duel_respawn_guard = maxf(0.0, duel_respawn_guard - delta)
	if hybrid_combat():
		# Guardar entradas incluso durante la breve pausa de impacto.
		if tournament_melee_allowed and (controls.just_pressed(&"melee") or (not hybrid.armed() and controls.just_pressed(&"shoot"))):
			duel_buffer_kind = (2 if controls.aim < -0.5 else 1) if hybrid.armed() else (2 if controls.just_pressed(&"melee") else 1)
			duel_buffer_left = 0.28
		if duel_hit_pause > 0.0:
			duel_hit_pause = maxf(0.0, duel_hit_pause - delta)
			return
		_tick_duel_combat(delta)
		_tick_hybrid(delta)
	dodge_left = maxf(0.0, dodge_left - delta)
	dodge_guard_left = maxf(0.0, dodge_guard_left - delta)
	duel_slow_left = maxf(0.0, duel_slow_left - delta)
	maneuver_left = maxf(0.0, maneuver_left - delta)
	boost_left = maxf(0.0, boost_left - delta)
	_tick_ability(delta)
	shield_left = maxf(0.0, shield_left - delta)
	melee_left = maxf(0.0, melee_left - delta)
	$Shield.visible = shield_left > 0.0 or duel_respawn_guard > 0.0 or (duel and guarding)
	$Shadow.modulate.a = (0.56 if is_on_floor() else 0.21) * DisplayPreferences.detail("shadows") / 3.0
	if not hybrid_combat():
		combat_energy = minf(1.0, combat_energy + delta * 0.25)
		_tick_burst(delta)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	rapid_cooldown = maxf(0.0, rapid_cooldown - delta)
	fire_buffer_left = 0.11 if controls.just_pressed(&"shoot") else maxf(0.0, fire_buffer_left - delta)
	recoil_time = maxf(0.0, recoil_time - delta)
	sprite.position.x = sprite_origin.x if _abelardo_is_braced() else sprite_origin.x - _recoil_shift()
	muzzle.visible = not hybrid_combat() and recoil_time > 0.018
	var flash_alpha := 0.53 if DisplayPreferences.values.reduced_flashes else 1.0
	flash_art.modulate.a = flash_alpha * clampf((recoil_time - 0.018) / 0.047, 0.0, 1.0)
	if muzzle.visible:
		_sync_weapon(shot_art, shot_direction)
		muzzle.position = _shot_offset()
	else:
		_sync_weapon(_weapon_art_index(), _shot_vector())
	$EquippedWeapon.visible = not hybrid_combat() and profile.visual_theme != &"oil" and not WeaponCatalog.uses_compact_grip(_weapon_art_index()) and sprite.is_playing() and sprite.animation in [&"shoot", &"run_shoot"]
	sprite.modulate.a = 0.82 if damage_cooldown > 0.0 and sprite.animation not in [&"hurt", &"respawn"] else 1.0

	_move_player(delta)
	_sync_pose_weapon()
	if global_position.y > get_viewport_rect().end.y + FALL_MARGIN:
		if health == 1:
			_lose_heart()
			return
		_respawn(health - 1)

	if hybrid_combat():
		_tick_duel_attack(delta)
		return

	if controls.just_pressed(&"weapon_cycle"):
		_cycle_weapon()
		fire_buffer_left = 0.0
	if (controls.just_pressed(&"ability") or controls.just_pressed(&"ultimate_touch")) and not guarding:
		_dispatch_power(controls.just_pressed(&"ultimate_touch"))
	_tick_smg(delta)
	var melee_pressed := controls.just_pressed(&"melee") and not controls.just_pressed(&"ability")
	melee_buffer_left = melee_buffer_time if melee_pressed else maxf(0.0, melee_buffer_left - delta)
	if (melee_pressed or melee_buffer_left > 0.0) and melee_left <= 0.0 and not guarding and not _priority_pose():
		melee_buffer_left = 0.0
		_melee()
	var automatic := firmes_left > 0.0 or WeaponCatalog.ENTRIES[_weapon_art_index()].automatic
	if controls.just_pressed(&"grenade") and grenades > 0 and not _priority_pose():
		_throw_grenade()
		_play_action(&"throw")
	elif not guarding and rapid_cooldown <= 0.0 and (fire_buffer_left > 0.0 or (automatic and controls.pressed(&"shoot"))):
		fire_buffer_left = 0.0
		var running := is_on_floor() and absf(velocity.x) > 45.0
		# Resolve the visible barrel or planted grip before the first shot.
		_play_shot_pose(running)
		_shoot()
		if duel:
			rapid_cooldown = maxf(rapid_cooldown, 0.34)
	elif not _action_busy():
		_play_movement_animation()


func _play_shot_pose(running: bool) -> void:
	if sprite.is_playing() and sprite.animation in [&"hurt", &"throw", &"respawn", &"victory", &"special", &"melee"]:
		return
	if not is_on_floor():
		# Keep the current aerial silhouette through the shot and its recoil.
		_play_movement_animation()
		return
	if running and sprite.animation == &"run_shoot" and sprite.is_playing():
		return
	var keep_stride := running and profile_index < 3 and sprite.animation == &"run"
	var stride_frame := sprite.frame
	var stride_progress := sprite.frame_progress
	var clip := &"run_shoot" if running else &"shoot"
	_play_action(clip)
	if keep_stride and sprite.animation == &"run_shoot":
		sprite.set_frame_and_progress(stride_frame, stride_progress)


func _move_player(delta: float) -> void:
	if ignored_drop_floor != null:
		drop_floor_left -= delta
		if drop_floor_left <= 0.0:
			_clear_drop_floor()
	var grounded := is_on_floor() and velocity.y >= 0.0
	var free_to_move := not hybrid_combat() or (duel_stun_left <= 0.0 and duel_attack_left <= 0.0 and hybrid.reload_left <= 0.0 and hybrid_shot_left <= 0.0)
	if free_to_move and controls.just_pressed(&"dodge") and dodge_left <= 0.0:
		_start_maneuver(false)
	elif free_to_move and grounded and not guarding and controls.just_pressed(&"slide") and maneuver_left <= 0.0:
		_start_maneuver(true)
	if sliding and not grounded:
		maneuver_left = 0.0
	coyote_left = coyote_time if grounded else maxf(0.0, coyote_left - delta)
	jump_buffer_left = maxf(0.0, jump_buffer_left - delta)
	var jump_pressed := free_to_move and (not duel or not guarding) and controls.just_pressed(&"jump")
	var dropping := jump_pressed and grounded and controls.aim > 0.5 and _try_drop_floor()
	if dropping:
		jump_pressed = false
		grounded = false
	if jump_pressed:
		jump_buffer_left = jump_buffer_time

	if not grounded:
		var gravity := rise_gravity if velocity.y < 0.0 else fall_gravity
		velocity.y = minf(max_fall_speed, velocity.y + gravity * delta)
	if grounded:
		air_jump_ready = true
	if free_to_move and (not duel or not guarding) and (grounded or coyote_left > 0.0) and (jump_pressed or jump_buffer_left > 0.0):
		_start_jump()
	elif hybrid_combat() and not dropping and controls.just_pressed(&"jump") and not grounded and duel_stun_left <= 0.0 and not _priority_pose() and air_jump_ready and combat_energy >= 0.22:
		air_jump_ready = false
		combat_energy -= 0.22
		_start_jump()
		velocity.y *= 0.74
	if variable_jump and not controls.pressed(&"jump"):
		velocity.y = maxf(velocity.y, -release_speed)
		variable_jump = false

	var direction := _bounded_direction(controls.move)
	var mobile_shot: bool = hybrid.armed() and hybrid.spec(hybrid.mode).id == WeaponCatalog.SUBFUSIL
	if hybrid_combat() and (duel_stun_left > 0.0 or (grounded and ((hybrid_shot_left > 0.0 and not mobile_shot) or hybrid.reload_left > 0.0))):
		direction = 0.0
	var speed_limit := move_speed * (0.36 if guarding else 1.0) * (0.62 if duel and duel_slow_left > 0.0 else 1.0)
	if hybrid_combat() and hybrid.armed():
		speed_limit *= float(hybrid.spec(hybrid.mode).get("mobility", 1.0))
	if hybrid_combat() and duel_attack_left > 0.0:
		speed_limit *= 0.48 if grounded else 0.75
	var acceleration := ground_acceleration if grounded else air_acceleration
	if direction == 0.0:
		acceleration = ground_friction if grounded else air_deceleration
	elif grounded and direction * velocity.x < 0.0:
		acceleration = ground_turn_acceleration
		if direction_snap and maneuver_left <= 0.0:
			velocity.x = 0.0
	elif not grounded and direction * velocity.x < 0.0:
		acceleration = air_turn_acceleration
	if not is_zero_approx(impact_push):
		velocity.x = _bounded_direction(signf(impact_push)) * absf(impact_push)
		impact_push = move_toward(impact_push, 0.0, 1120.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, direction * speed_limit, acceleration * delta)
	if maneuver_left > 0.0:
		var pace := maneuver_speed if not sliding else lerpf(move_speed, maneuver_speed, maneuver_left / maxf(0.01, slide_duration))
		velocity.x = _bounded_direction(maneuver_direction) * pace
	var facing_input := maneuver_direction if maneuver_left > 0.0 else direction
	if facing_input != 0.0 and (not duel or duel_attack_left <= 0.0):
		facing = signf(facing_input)
		sprite.flip_h = facing < 0.0
	if duel and maneuver_left <= 0.0:
		velocity.x += _duel_separation()

	var impact_speed := velocity.y
	move_and_slide()
	if maneuver_left > 0.0 and is_on_wall():
		maneuver_left = 0.0
		dodge_guard_left = 0.0
	if is_on_floor() and not grounded:
		if impact_speed > landing_feedback_speed:
			CombatEffect.burst(get_parent(), global_position + Vector2(0, 22), Color(0.72, 0.76, 0.68, 0.65), 6, 14.0)
			Sound.play(&"land")
		if stomp_pending:
			stomp_pending = false
			_blast(global_position + Vector2(0, 20), 85.0, 4, Color(0.76, 0.64, 1.0))
		if free_to_move and (not duel or not guarding) and jump_buffer_left > 0.0:
			_start_jump()
		elif not _action_busy():
			_play_action(&"land")
	elif is_on_floor() and absf(get_real_velocity().x) > move_speed * 0.62:
		step_time += delta
		if step_time >= footstep_interval:
			step_time = 0.0
			CombatEffect.burst(get_parent(), global_position + Vector2(-facing * 9, 23), Color(0.70, 0.74, 0.68, 0.55), 3, 8.0)
			Sound.play(&"step")
	else:
		step_time = 0.0


func _duel_separation() -> float:
	var push := 0.0
	for peer in get_parent().crew:
		if peer == self or peer.health <= 0:
			continue
		var gap: Vector2 = global_position - peer.global_position
		if absf(gap.y) < 30.0 and absf(gap.x) < 37.0:
			var side := signf(gap.x) if absf(gap.x) > 0.01 else (-1.0 if player_slot < peer.player_slot else 1.0)
			push += side * (37.0 - absf(gap.x)) * 4.6
	return clampf(push, -165.0, 165.0)


func _start_maneuver(ground_slide: bool) -> void:
	sliding = ground_slide
	maneuver_direction = signf(controls.move) if controls.move != 0.0 else facing
	maneuver_left = slide_duration if sliding else dodge_duration
	maneuver_speed = slide_speed if sliding else dodge_speed
	if not sliding:
		impact_push = 0.0
		dodge_left = dodge_cooldown
		dodge_guard_left = minf(dodge_guard, dodge_duration)
	if not _priority_pose():
		sprite.stop()
		_play_movement_animation()


func _try_drop_floor() -> bool:
	var down := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 32), 1, [get_rid()])
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(down)
	var floor_body := floor_hit.get("collider") as PhysicsBody2D
	if floor_body == null:
		return false
	if not floor_body.has_meta(&"drop_through"):
		if not campaign_hybrid:
			return false
		var owner_id := floor_body.shape_find_owner(floor_hit.shape)
		var floor_shape := floor_body.shape_owner_get_owner(owner_id) as CollisionShape2D
		if floor_shape == null or not floor_shape.one_way_collision:
			return false
	_clear_drop_floor()
	ignored_drop_floor = floor_body
	add_collision_exception_with(floor_body)
	drop_floor_left = 0.24
	jump_buffer_left = 0.0
	coyote_left = 0.0
	variable_jump = false
	velocity.y = 105.0
	_play_action(&"fall")
	return true


func _clear_drop_floor() -> void:
	if is_instance_valid(ignored_drop_floor):
		remove_collision_exception_with(ignored_drop_floor)
	ignored_drop_floor = null


func _start_jump() -> void:
	var held := controls.pressed(&"jump")
	velocity.y = -jump_speed if held else -release_speed
	Sound.play(&"jump")
	variable_jump = held
	coyote_left = 0.0
	jump_buffer_left = 0.0
	maneuver_left = 0.0
	if sprite.animation in [&"land", &"shoot", &"air_shoot", &"run_shoot"]:
		_set_jump_pose()


func _set_jump_pose() -> void:
	sprite.play(&"jump")


func _action_busy() -> bool:
	return sprite.is_playing() and sprite.animation in [
		&"shoot", &"air_shoot", &"run_shoot", &"hurt", &"throw", &"land", &"respawn", &"victory", &"death", &"melee", &"special", &"ultimate",
		&"light_1", &"light_2", &"light_3", &"heavy", &"air_attack", &"launcher",
		&"r_land", &"r_shoot", &"r_air_shoot", &"p_shoot", &"r_reload", &"p_reload", &"knife_1", &"knife_2", &"knife_3", &"knife_heavy"
	]


func _priority_pose() -> bool:
	return sprite.is_playing() and sprite.animation in [&"hurt", &"respawn", &"death", &"victory", &"special", &"ultimate"]


func _play_action(animation: StringName) -> void:
	if health <= 0 and animation != &"death":
		return
	if _priority_pose() and animation not in [&"hurt", &"death", &"victory", &"respawn"]:
		return
	if hybrid_combat() and hybrid.armed() and animation == &"land" and hybrid.mode == HybridLoadout.PRIMARY:
		animation = &"r_land"
	if sprite.sprite_frames.has_animation(animation):
		sprite.stop()
		sprite.speed_scale = 1.0
		sprite.play(animation)


func _play_movement_animation() -> void:
	var animation: StringName = &"idle"
	if hybrid_combat() and guarding and sprite.sprite_frames.has_animation(&"guard"):
		animation = &"guard"
	elif hybrid_combat() and maneuver_left > 0.0:
		animation = &"slide" if sliding else &"dodge"
	elif not is_on_floor() or velocity.y < 0.0:
		animation = &"jump" if velocity.y < -45.0 else &"fall"
	elif absf(velocity.x) > 24.0:
		animation = &"run"
		if (duel or profile_index < 3) and sprite.sprite_frames.has_animation(&"walk") and absf(velocity.x) < move_speed * 0.55:
			animation = &"walk"
	if hybrid_combat() and hybrid.armed():
		if hybrid.mode == HybridLoadout.PRIMARY and animation in [&"idle", &"walk", &"run", &"jump", &"fall", &"land", &"dodge", &"slide"]:
			animation = StringName("r_" + String(animation))
		elif hybrid.mode == HybridLoadout.SECONDARY and animation == &"idle":
			animation = &"p_idle"
	if sprite.animation != animation or not sprite.is_playing():
		sprite.speed_scale = 1.0
		sprite.play(animation)


func play_victory(freeze_world: bool) -> void:
	if freeze_world:
		sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	_play_action(&"victory")


func _on_animation_finished() -> void:
	if health == 0 and sprite.animation == &"death":
		defeated.emit()


func take_contact_damage(source: Node = null) -> void:
	_receive_damage(1, source)


func apply_rival_hit(attacker: int, points: int, allow_counter := true, damage_scale: float = 1.0, strike_kind: int = 0) -> bool:
	if duel and not duel_damage_locked and attacker >= 0 and attacker != player_slot and damage_cooldown <= 0.0 and shield_left <= 0.0 and duel_respawn_guard <= 0.0 and health > 0:
		var source: Node2D
		for peer in get_tree().get_nodes_in_group(&"crew"):
			if peer.player_slot == attacker:
				source = peer
				break
		if is_instance_valid(source) and duel_team >= 0 and source.duel_team == duel_team:
			return false
		if dodge_guard_left > 0.0:
			return false
		last_attacker = attacker
		if energy_counter_left > 0.0 and allow_counter and is_instance_valid(source) and (source.global_position.x - global_position.x) * facing > 0.0:
			energy_counter_left = 0.0
			_power_particles(source.global_position, 40.0, true)
			Sound.play(&"parry")
			source.apply_rival_hit(player_slot, 1, false, 0.8, 2)
			return false
		if guarding and is_instance_valid(source) and signf(source.position.x - position.x) == facing:
			var parry := guard_left > 0.0 and allow_counter
			combat_energy = maxf(0.0, combat_energy - (0.12 if parry else 0.27))
			if combat_energy <= 0.0:
				guarding = false
				guard_left = 0.0
			CombatEffect.burst(get_parent(), position, Color("#8ae5ff"), 7, 20.0)
			Sound.play(&"parry" if parry else &"guard")
			if parry:
				if profile_index in [4, 5]:
					combat_energy = minf(1.0, combat_energy + 0.12)
				guard_left = 0.0
				source.apply_rival_hit(player_slot, 1, false)
			return false
		var before := float(health) - partial_damage_fifths / 5.0
		_receive_damage(clampi(points, 1, 2), source, allow_counter, damage_scale, strike_kind)
		var taken := maxf(0.0, before - maxf(0.0, float(health) - partial_damage_fifths / 5.0))
		duel_damage_received += taken
		if is_instance_valid(source):
			source.duel_damage_dealt += taken
			if health <= 0:
				source.duel_eliminations += 1
		return true
	return false


func apply_rival_slow(seconds: float, from_x: float, pull := false, impulse := true) -> void:
	if not duel or health <= 0 or dodge_guard_left > 0.0:
		return
	duel_slow_left = maxf(duel_slow_left, seconds)
	if not impulse:
		return
	var push := signf(global_position.x - from_x)
	if push == 0.0:
		push = -facing
	impact_push = push * impact_push_speed * (-1.0 if pull else 1.0)


func _receive_damage(points: int, source: Node = null, allow_counter := true, damage_scale: float = 1.0, strike_kind: int = 0) -> void:
	if duel_damage_locked or damage_cooldown > 0.0 or health <= 0 or shield_left > 0.0 or duel_respawn_guard > 0.0 or dodge_guard_left > 0.0:
		return

	if campaign_hybrid and guarding and is_instance_valid(source) and source is Node2D and signf(source.global_position.x - global_position.x) == facing and combat_energy >= 0.27:
		combat_energy -= 0.27
		damage_cooldown = 0.15
		Sound.play(&"guard")
		return
	var braced := profile_index == 0 and duel_attack_kind == 2 and duel_attack_left > 0
	damage_cooldown = (0.32 if points > 1 else 0.23) if duel else CONTACT_INVULNERABILITY
	if hybrid_combat():
		_reset_duel_combo()
		duel_combo_display = 0
		duel_combo_display_left = 0.0
		_cancel_duel_attack()
		hybrid.cancel_reload()
		hybrid_shot_left = 0.0
		duel_buffer_left = 0.0
		guarding = false
		guard_left = 0.0
		duel_stun_left = 0.22 if strike_kind == 1 else 0.34 if strike_kind > 1 else 0.18
		if strike_kind == 1:
			damage_cooldown = 0.15
	damaged.emit()
	Sound.play(&"hurt")
	CombatEffect.hit(get_parent(), global_position + Vector2(0, -8), duel and points > 1)
	if damage_flash != null and damage_flash.is_valid():
		damage_flash.kill()
	sprite.self_modulate = Color("#e7b8ab") if DisplayPreferences.values.reduced_flashes else Color("#ff786e")
	damage_flash = sprite.create_tween()
	damage_flash.tween_property(sprite, "self_modulate", Color.WHITE, 0.15)
	_play_action(&"hurt")
	var mitigation: float = skill_adapter.damage_multiplier(source, allow_counter) if is_instance_valid(skill_adapter) else 1.0
	if braced:
		mitigation *= 0.8
	if duel and strike_kind > 0:
		mitigation *= 0.85
	var damage_fifths := points * (4 if firmes_left > 0.0 else 5) * mitigation * damage_scale + partial_damage_fifths
	partial_damage_fifths = fposmod(damage_fifths, 5.0)
	if damage_fifths >= 5.0 and is_instance_valid(source) and source is Node2D:
		impact_push = signf(global_position.x - source.global_position.x) * (impact_push_speed + (75.0 if duel and points > 1 else 0.0))
		if duel and points > 1:
			duel_hit_pause = 0.033
			velocity.y = minf(velocity.y, -105.0)
		maneuver_left = 0.0
	if duel and strike_kind > 0 and is_instance_valid(source) and source is Node2D:
		var direction := signf(global_position.x - source.global_position.x)
		if direction == 0.0:
			direction = source.facing
		impact_push = direction * (85.0 if strike_kind == 1 else 210.0)
		maneuver_left = 0.0
		if strike_kind == 4:
			velocity.y = minf(velocity.y, -300.0)
		elif strike_kind == 2 or strike_kind == 5:
			velocity.y = minf(velocity.y, -105.0)
			duel_hit_pause = 0.045
	for i in range(mini(floori(damage_fifths / 5.0), health)):
		_lose_heart()


func _lose_heart() -> void:
	health -= 1
	health_changed.emit(health)
	if health == 0:
		if duel:
			set_deferred("collision_layer", 0)
		CombatEffect.defeat(get_parent(), global_position)
		velocity = Vector2.ZERO
		_end_firmes()
		weapon_rig.hide()
		muzzle.hide()
		$EquippedWeapon.hide()
		if sprite.sprite_frames.has_animation(&"death"):
			_play_action(&"death")
		else:
			defeated.emit()


func retry_from_checkpoint() -> void:
	if health == 0:
		resume_at_checkpoint(max_health)


func resume_at_checkpoint(remaining_health: int) -> void:
	if duel_weapon_time > 0.0:
		_return_duel_weapon()
	damage_cooldown = CONTACT_INVULNERABILITY
	_respawn(clampi(remaining_health, 1, max_health))


func _respawn(remaining_health: int) -> void:
	echo_left = 0.0
	energy_counter_left = 0.0
	resonance_pulses = 0
	ultimate_pulses = 0
	_clear_drop_floor()
	global_position = respawn_point.global_position if is_instance_valid(respawn_point) else spawn_position
	velocity = Vector2.ZERO
	coyote_left = 0.0
	jump_buffer_left = 0.0
	variable_jump = false
	recoil_time = 0.0
	stomp_pending = false
	melee_buffer_left = 0.0
	if hybrid_combat():
		_reset_duel_combo()
		_cancel_duel_attack()
		duel_buffer_left = 0.0
		duel_stun_left = 0.0
		duel_hit_pause = 0.0
		hybrid.reset_after_respawn(duel)
		hybrid_shot_left = 0.0
		duel_combo_display = 0
		duel_combo_display_left = 0.0
		guarding = false
		guard_left = 0.0
		combat_energy = 1.0
	impact_push = 0.0
	fire_buffer_left = 0.0
	burst_left = 0
	smg_rounds = 0
	muzzle.hide()
	$EquippedWeapon.hide()
	maneuver_left = 0.0
	dodge_guard_left = 0.0
	duel_slow_left = 0.0
	_end_firmes()
	partial_damage_fifths = 0
	health = remaining_health
	health_changed.emit(health)
	_play_action(&"respawn")
	repositioned.emit()


func heal_one_heart() -> bool:
	if health <= 0 or health >= max_health:
		return false

	health += 1
	partial_damage_fifths = 0
	health_changed.emit(health)
	return true


func restore_loadout(rounds: int, weapon: int) -> void:
	special_ammo = clampi(rounds, 0, MAX_SPECIAL_AMMO)
	if equipped_special != Weapon.NORMAL:
		special_weapon = equipped_special
	else:
		special_weapon = clampi(weapon, Weapon.POWER, Weapon.TRICOLOR) if special_ammo > 0 else Weapon.NORMAL
	if special_ammo == 0:
		special_selected = false
	special_ammo_changed.emit(special_ammo, special_weapon)


func grant_campaign_ammo(rounds: int) -> int:
	var added := 0
	for slot in [HybridLoadout.PRIMARY, HybridLoadout.SECONDARY]:
		var weapon := hybrid.spec(slot)
		var supply := maxi(rounds, ceili(float(weapon.capacity) * 0.65)) if campaign_hybrid else rounds
		var top_up := mini(supply, maxi(0, int(weapon.reserve) - hybrid.reserves[slot]))
		hybrid.reserves[slot] += top_up
		added += top_up
	return added


func grant_special_ammo(rounds: int, weapon: int = Weapon.POWER) -> int:
	if equipped_special != Weapon.NORMAL:
		weapon = equipped_special
	var current_rounds := special_ammo if special_weapon == weapon else 0
	var added := mini(rounds, MAX_SPECIAL_AMMO - current_rounds)
	if added <= 0:
		return 0

	restore_loadout(current_rounds + added, weapon)
	special_selected = true
	return added


func restore_grenades(count: int) -> void:
	grenades = clampi(count, 0, MAX_GRENADES)
	grenades_changed.emit(grenades)


func grant_grenades(count: int) -> int:
	var added := mini(count, MAX_GRENADES - grenades)
	if added > 0:
		restore_grenades(grenades + added)
	return maxi(0, added)


func _throw_grenade() -> void:
	duel_respawn_guard = 0.0
	var grenade = GRENADE_SCENE.instantiate()
	grenade.owner_slot = player_slot if duel else -1
	if duel:
		grenade.damage = 1
	get_parent().add_child(grenade)
	grenade.launch(global_position + Vector2(facing * 19.0, -16.0), Vector2(facing * 290.0, -310.0), get_rid())
	restore_grenades(grenades - 1)


func _shoot() -> void:
	if duel:
		return
	_prepare_shot()
	if special_ammo <= 0 or not special_selected:
		_fire_base()
		_adjust_firmes_cadence()
		return
	var selected := WeaponCatalog.ENTRIES[_weapon_art_index()]
	Sound.play(selected.shot_cue)
	match special_weapon:
		Weapon.PLASMA:
			var plasma := _spawn_projectile(Weapon.NORMAL)
			plasma.plasma_impact = true
			plasma.pierce_left = 1
			plasma.speed = 570.0
			plasma.time_left = 0.82
			rapid_cooldown = selected.cooldown
		Weapon.TRICOLOR:
			var colors := [Color("#c8ad65"), Color("#779bb3"), Color("#ba7471")]
			var volley: Dictionary = {}
			for index in 3:
				var ray := _spawn_projectile(Weapon.NORMAL, float(index - 1) * 112.0, colors[index])
				ray.time_left = 0.66
				ray.volley = volley
				ray.per_target_limit = 2
			rapid_cooldown = selected.cooldown
		Weapon.ARC, Weapon.CRYO:
			var special_round := _spawn_projectile(Weapon.NORMAL)
			special_round.chain_jumps = 2 if special_weapon == Weapon.ARC else 0
			special_round.slow_seconds = 2.0 if special_weapon == Weapon.CRYO else 0.0
			special_round.speed = 850.0 if special_weapon == Weapon.ARC else 520.0
			special_round.time_left = 0.70
			rapid_cooldown = selected.cooldown
		Weapon.ENERGY:
			var pulse := _spawn_projectile(Weapon.NORMAL)
			pulse.damage += 2
			pulse.speed = 780.0
			pulse.time_left = 0.56
			rapid_cooldown = selected.cooldown
		Weapon.TRIPLE:
			for spread in [-150.0, 0.0, 150.0]:
				_spawn_projectile(Weapon.TRIPLE, spread)
		Weapon.RAPID:
			_spawn_projectile(Weapon.RAPID)
			rapid_cooldown = selected.cooldown
		_:
			_spawn_projectile(special_weapon)

	_adjust_firmes_cadence()
	if special_ammo > 0:
		restore_loadout(special_ammo - 1, special_weapon)


func _spawn_projectile(weapon: int, spread: float = 0.0, ink := Color.TRANSPARENT) -> Projectile:
	var projectile := PROJECTILE_SCENE.instantiate() as Projectile
	shots_fired += 1
	projectile.source_player = self
	projectile.muzzle_origin = global_position
	var aim := _shot_vector()
	projectile.direction = aim.x
	projectile.vertical_speed = (spread + _aim_speed()) if aim.y == 0.0 else spread + aim.y * Projectile.SPEED
	projectile.rotation = Vector2(aim.x * Projectile.SPEED, projectile.vertical_speed).angle()
	projectile.damage = profile.power
	projectile.damage_scale = FIRMES_DAMAGE if firmes_left > 0.0 else 1.0
	projectile.weapon_ink = muzzle.color if ink.a == 0.0 else ink
	projectile.get_node("Body").scale = [Vector2.ONE, Vector2(0.9, 1.25), Vector2(1.12, 0.78),
		Vector2(1.22, 1.32), Vector2(1.15, 1.08), Vector2(0.94, 0.88), Vector2(1.18, 0.76), Vector2(0.8, 0.8), Vector2(0.92, 0.75), Vector2(1.45, 1.18), Vector2(1.65, 1.45), Vector2(1.7, 0.7), Vector2(1.2, 1.55), Vector2(1.8, 1.45), Vector2(1.0, 0.7)][shot_art]
	projectile.owner_slot = player_slot if duel else -1
	for member in get_tree().get_nodes_in_group(&"crew"):
		if not duel or member == self or (duel_team >= 0 and member.duel_team == duel_team):
			projectile.excluded.append(member.get_rid())
	if weapon == Weapon.POWER:
		projectile.damage = profile.power + SPECIAL_DAMAGE - 1
		projectile.modulate = Color(0.54, 1.0, 0.87)
		projectile.scale = Vector2(1.35, 1.5)
	elif weapon == Weapon.TRIPLE:
		projectile.modulate = Color(0.75, 0.95, 1.0)
	elif weapon == Weapon.RAPID:
		projectile.modulate = Color(1.0, 0.72, 0.58)
		projectile.speed = 735.0
		projectile.time_left = 0.94
	if boost_left > 0.0:
		projectile.damage += 1

	get_parent().add_child(projectile)
	projectile.global_position = global_position + _shot_offset()
	return projectile


func _weapon_art_index() -> int:
	return WeaponCatalog.MARKET_SECONDARY[special_weapon - 1] if special_selected and special_ammo > 0 else base_weapon


func _adjust_firmes_cadence() -> void:
	if firmes_left > 0.0:
		rapid_cooldown = (rapid_cooldown if rapid_cooldown > 0.0 else 0.24) / FIRMES_RATE


func _prepare_shot() -> void:
	recoil_time = 0.065
	recoil_strength = 1.5
	shot_art = _weapon_art_index()
	var aim := _shot_vector()
	shot_direction = Vector2(aim.x, _aim_speed() / Projectile.SPEED).normalized() if aim.y == 0.0 else aim
	_sync_weapon(shot_art, shot_direction)
	muzzle.position = _shot_offset()
	muzzle.rotation = shot_direction.angle()
	muzzle.scale = Vector2.ONE
	_style_flash(shot_art)
	_sync_barrel_tip()
	CombatEffect.burst(get_parent(), muzzle.global_position, muzzle.color, 3, 9.0)
	muzzle.show()
	if profile.visual_theme != &"oil" and not WeaponCatalog.uses_compact_grip(shot_art):
		var barrel := $EquippedWeapon as Polygon2D
		barrel.position = Vector2(facing * 8.0, -12.0)
		barrel.rotation = shot_direction.angle()
		barrel.scale = Vector2.ONE
		barrel.show()


func _style_flash(index: int) -> void:
	var length: float = FLASH_LENGTHS[index]
	var width: float = FLASH_WIDTHS[index]
	muzzle.color = MUZZLE_COLORS[index] if index < 4 else [Color("#82ffd3"), Color("#9bdcff"), Color("#ff9b63"), Color("#ffd68b"), Color("#e7d098"), Color("#dec0ff"), Color("#a1dfbd"), Color("#e5c385"), Color("#9bd6dd"), Color("#b498c8"), Color("#c8ad65")][index - 4]
	var full_size := Vector2(length * 1.35, width * 2.0)
	flash_art.scale = full_size / flash_art.texture.get_size()
	flash_art.position.y = -full_size.y * 0.5
	flash_art.modulate = Color(muzzle.color.lightened(0.34), 0.53 if DisplayPreferences.values.reduced_flashes else 1.0)


func _sync_weapon(index: int, aim: Vector2) -> void:
	if hybrid_combat():
		weapon_rig.hide()
		hands_art.hide()
		barrel_tip_art.hide()
		$EquippedWeapon.hide()
		if sprite.material == pistol_grip:
			sprite.material = null
		return
	if profile_index >= 4:
		_sync_arcade_weapon(index, aim)
		return
	if profile.visual_theme != &"oil":
		_sync_embedded_compact_weapon(index, aim)
		return
	weapon_rig.visible = profile.visual_theme == &"oil" and health > 0 and sprite.animation not in [&"throw", &"melee"]
	if sprite.animation == &"special" and sprite.scale != sprite_authored_scale:
		weapon_rig.hide()
	hands_art.hide()
	weapon_sprite.texture = WeaponCatalog.ENTRIES[index].texture
	var running := sprite.animation in [&"run", &"run_shoot"]
	var grip := Vector2(3.0 * facing, 0.0)
	if running:
		grip.y += float(sprite.frame % 2) * 2.0
	if _abelardo_is_braced():
		grip.x -= _recoil_shift()
	weapon_rig.position = grip + Vector2(sprite.position.x - sprite_origin.x, 0) + _rifle_art_offset()
	weapon_rig.rotation = aim.angle()
	weapon_rig.scale = Vector2(1.0, facing)
	muzzle_point.position = _catalog_muzzle(index) if WeaponCatalog.uses_compact_grip(index) else Vector2(WEAPON_LENGTHS[index] * 2.0 - 8.0, -2.0 if index == WeaponCatalog.PISTOL else 0.0)
	if weapon_rig.visible and ABELARDO_GRIP_CLIPS.has(sprite.animation):
		_align_abelardo_grip(aim)


func _sync_arcade_weapon(index: int, aim: Vector2) -> void:
	weapon_rig.visible = health > 0 and sprite.animation not in [&"melee", &"special", &"throw", &"death", &"victory", &"hurt"]
	if not weapon_rig.visible:
		return
	var shooting := sprite.animation in [&"shoot", &"run_shoot"]
	var hand := Vector2(28 - roundf(sprite.frame * 2.0 / maxf(1, sprite.sprite_frames.get_frame_count(sprite.animation) - 1)), 22) if shooting else Vector2(23, 27)
	if sprite.animation in [&"run", &"run_shoot"]:
		hand += Vector2(2, roundf(absf(sin(TAU * sprite.frame / 8.0)) * 2.0))
	hand -= Vector2(20, 20)
	hand.x *= facing
	weapon_rig.position = to_local(sprite.to_global(hand))
	weapon_rig.rotation = aim.angle()
	weapon_rig.scale = Vector2(0.75, 0.75 * facing)
	weapon_sprite.texture = WeaponCatalog.ENTRIES[index].texture
	muzzle_point.position = _catalog_muzzle(index)


func _sync_embedded_compact_weapon(index: int, aim: Vector2) -> void:
	var sockets: Dictionary = EMBEDDED_BARRELS.get(profile.visual_theme, {})
	var resting := sprite.animation in [&"idle", &"run"]
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	weapon_rig.visible = WeaponCatalog.uses_compact_grip(index) and health > 0 and frame != null \
		and (resting or sockets.has(sprite.animation))
	if not weapon_rig.visible:
		if sprite.material == pistol_grip:
			sprite.material = null
		return
	var barrel := Vector2(62, 53) if profile.visual_theme == &"petro" else Vector2(60, 55)
	if sockets.has(sprite.animation):
		var points: Array = sockets[sprite.animation]
		barrel = points[mini(sprite.frame, points.size() - 1)]
	if pistol_grip == null:
		pistol_grip = ShaderMaterial.new()
		pistol_grip.shader = PISTOL_GRIP
	pistol_grip.set_shader_parameter("atlas_origin", frame.region.position)
	pistol_grip.set_shader_parameter("barrel", barrel)
	sprite.material = pistol_grip
	weapon_sprite.texture = WeaponCatalog.ENTRIES[index].texture
	weapon_rig.position = _frame_pixel(barrel - Vector2(18, 0))
	weapon_rig.rotation = aim.angle()
	weapon_rig.scale = Vector2(0.65, 0.65 * facing)
	muzzle_point.position = _catalog_muzzle(index) if WeaponCatalog.uses_compact_grip(index) else Vector2(15.0, -2.0)


func _align_abelardo_grip(aim: Vector2) -> void:
	var clip: Array = ABELARDO_GRIP_CLIPS[sprite.animation]
	var row: int = clip[0]
	var cells: Array = clip[1]
	var column: int = cells[mini(sprite.frame, cells.size() - 1)]
	if column < 0:
		row = 0
		column = 0
	var palm: Vector2 = ABELARDO_HANDS[row][column]
	var support_point := Vector2(3, 3) if weapon_sprite.texture == WeaponCatalog.ENTRIES[WeaponCatalog.PISTOL].texture else FOREGRIP
	var support := weapon_rig.transform.basis_xform(support_point)
	weapon_rig.position = _frame_pixel(palm) - support
	if _abelardo_is_braced():
		weapon_rig.position -= aim * absf(_recoil_shift()) * 0.5
	hands_art.region_rect.position = Vector2(column * 80, row * 80)
	hands_art.position = sprite.position
	hands_art.scale = sprite.scale
	hands_art.flip_h = sprite.flip_h
	hands_art.modulate = sprite.modulate
	hands_art.show()


func sync_remote_weapon(current_shot_art: int, remaining: float) -> void:
	if remaining > 0.0 and firmes_left <= 0.0:
		_show_ability_quote()
	firmes_left = remaining
	_sync_weapon(current_shot_art if muzzle.visible else _weapon_art_index(),
		Vector2.from_angle(muzzle.rotation) if muzzle.visible else Vector2(facing, 0))
	_style_flash(current_shot_art)
	_update_firmes_visual()


func _shot_vector() -> Vector2:
	if absf(controls.aim) < 0.5:
		return Vector2(facing, 0)
	var horizontal := signf(controls.move) if absf(controls.move) > 0.31 else 0.0
	return Vector2(horizontal, signf(controls.aim)).normalized()


func _shot_offset() -> Vector2:
	if profile.visual_theme == &"oil" or (weapon_rig.visible and (profile_index >= 4 or WeaponCatalog.uses_compact_grip(shot_art))):
		return weapon_rig.transform * muzzle_point.position
	var sockets: Dictionary = EMBEDDED_BARRELS.get(profile.visual_theme, {})
	if sockets.has(sprite.animation):
		return _sprite_socket(sockets)
	return Vector2(0, SHOT_OFFSET.y) + _shot_vector() * 24.0


func _sprite_socket(sockets: Dictionary) -> Vector2:
	var points: Array = sockets[sprite.animation]
	return _frame_pixel(points[mini(sprite.frame, points.size() - 1)])


func _frame_pixel(pixel: Vector2) -> Vector2:
	var point := pixel - Vector2(40, 40)
	if sprite.flip_h:
		point.x = -point.x
	return to_local(sprite.to_global(point))


func _sync_pose_weapon() -> void:
	if hybrid_combat():
		_sync_weapon(_weapon_art_index(), Vector2(facing, 0))
		return
	if profile == null:
		return
	_sync_barrel_tip()
	if profile.visual_theme == &"oil" or WeaponCatalog.uses_compact_grip(_weapon_art_index()) or pistol_grip != null:
		var aim := Vector2(absf(shot_direction.x) * facing, shot_direction.y) if muzzle.visible else _shot_vector()
		_sync_weapon(shot_art if muzzle.visible else _weapon_art_index(), aim)
	if muzzle.visible and profile_index < 3:
		muzzle.position = _shot_offset()
		muzzle.rotation = Vector2(absf(shot_direction.x) * facing, shot_direction.y).angle()


func _sync_barrel_tip() -> void:
	var sockets: Dictionary = EMBEDDED_BARRELS.get(profile.visual_theme, {})
	barrel_tip_art.visible = health > 0 and not WeaponCatalog.uses_compact_grip(_weapon_art_index()) and sockets.has(sprite.animation)
	if barrel_tip_art.visible:
		barrel_tip_art.position = _sprite_socket(sockets)
		barrel_tip_art.scale.x = -1.0 if sprite.flip_h else 1.0
		var lifted: bool = sprite.animation == &"shoot" and sprite.frame == 1
		barrel_tip_art.rotation = -0.27 * facing if lifted else 0.0


func _rifle_art_offset() -> Vector2:
	# The premium grounded grip sits higher inside the frame.
	return Vector2(0, -7) if profile.visual_theme == &"oil" and sprite.scale != sprite_authored_scale else Vector2.ZERO


func _recoil_shift() -> float:
	return facing * roundf(recoil_strength * recoil_time / 0.065)


func _abelardo_is_braced() -> bool:
	return profile.visual_theme == &"oil" and sprite.animation == &"shoot"


func _aim_speed() -> float:
	var intent := controls.aim * 375.0
	if not Campaign.aim_assist or not controls.using_pad or duel:
		return intent
	var from := global_position + Vector2(SHOT_OFFSET.x * facing, SHOT_OFFSET.y)
	var best := 72.0
	var correction := 0.0
	for target in get_tree().get_nodes_in_group(&"aim_targets"):
		var offset: Vector2 = target.global_position - from
		var range := offset.x * facing
		if range < 34.0 or range > 340.0:
			continue
		var error := offset.y * 620.0 / range - intent
		if absf(error) < best:
			best = absf(error)
			correction = error
	return intent + correction * 0.42


func _bounded_direction(direction: float) -> float:
	var weight := 1.0
	if coop and not duel and direction != 0.0:
		for peer in get_tree().get_nodes_in_group(&"crew"):
			if peer != self and peer.health > 0:
				var gap: float = (global_position.x - peer.global_position.x) * signf(direction)
				weight = minf(weight, 1.0 - smoothstep(550.0, 675.0, gap))
	return direction * weight


func weapon_title() -> String:
	if campaign_hybrid:
		return hybrid.status()
	return WeaponCatalog.ENTRIES[_weapon_art_index()].title


func weapon_texture() -> Texture2D:
	if campaign_hybrid:
		if hybrid.mode == HybridLoadout.BLADE:
			return preload("res://scripts/R8ModularArt.gd").weapon_texture(hybrid.blade)
		if hybrid.armed():
			return HybridLoadout.ICONS[hybrid.spec(hybrid.mode).id]
		return null
	return WeaponCatalog.ENTRIES[_weapon_art_index()].texture


static func closest_to(source: Node2D) -> Node2D:
	var closest: Node2D
	var best := INF
	for peer in source.get_tree().get_nodes_in_group(&"crew"):
		if peer.health <= 0:
			continue
		var distance: float = peer.global_position.distance_squared_to(source.global_position)
		if distance < best:
			best = distance
			closest = peer
	return closest


func _cycle_weapon() -> void:
	if duel:
		return
	smg_rounds = 0
	if starter_loadout or equipped_special != Weapon.NORMAL:
		special_selected = special_ammo > 0 and not special_selected
		return
	if special_selected and special_ammo > 0:
		special_selected = false
		base_weapon = 0
	elif base_weapon == 3 and special_ammo > 0:
		special_selected = true
	else:
		base_weapon = (base_weapon + 1) % WeaponCatalog.BASE_COUNT


func _fire_base() -> void:
	var selected := WeaponCatalog.ENTRIES[base_weapon]
	Sound.play(selected.shot_cue)
	rapid_cooldown = selected.cooldown
	match base_weapon:
		WeaponCatalog.SUBFUSIL:
			smg_rounds = 2
			smg_delay = 0.075
			_fire_smg_round(0.0)
		0:
			var rifle_round := _spawn_projectile(Weapon.NORMAL)
			rifle_round.speed = 820.0
			rifle_round.time_left = 0.78
			rifle_round.scale = Vector2(1.25, 0.85)
		1:
			recoil_strength = 4.0
			var volley: Dictionary = {}
			for spread in [-180.0, -90.0, 0.0, 90.0, 180.0]:
				var pellet := _spawn_projectile(Weapon.NORMAL, spread)
				pellet.time_left = 0.29
				pellet.speed = 555.0
				pellet.scale = Vector2(0.65, 0.8)
				pellet.per_target_limit = 3
				pellet.volley = volley
		WeaponCatalog.HEAVY:
			recoil_strength = 4.0
			var heavy_round := _spawn_projectile(Weapon.NORMAL)
			heavy_round.damage += 1
			heavy_round.speed = 645.0
			heavy_round.time_left = 0.92
			CombatEffect.eject_brass(get_parent(), muzzle_point.global_position, facing)
		2:
			_spawn_projectile(Weapon.RAPID).time_left = 0.82
			CombatEffect.eject_brass(get_parent(), weapon_rig.global_position if weapon_rig.visible else global_position, facing)
		3:
			recoil_strength = 5.0
			var shell := _spawn_projectile(Weapon.POWER)
			shell.speed = 395.0
			shell.explosive_radius = 58.0
			shell.time_left = 0.90
		_:
			_spawn_projectile(Weapon.NORMAL)


func _catalog_muzzle(index: int) -> Vector2:
	match index:
		0, 1, 2, WeaponCatalog.SUBFUSIL, WeaponCatalog.HEAVY, WeaponCatalog.ENERGY, WeaponCatalog.ARC, WeaponCatalog.CRYO, WeaponCatalog.PLASMA, WeaponCatalog.TRICOLOR:
			return Vector2(27, -3)
	return Vector2(15, -2)


func _tick_smg(delta: float) -> void:
	if smg_rounds == 0:
		return
	if _weapon_art_index() != WeaponCatalog.SUBFUSIL or _priority_pose():
		smg_rounds = 0
		return
	smg_delay -= delta
	if smg_delay > 0.0:
		return
	smg_rounds -= 1
	smg_delay += 0.075
	_play_shot_pose(is_on_floor() and absf(velocity.x) > 45.0)
	_prepare_shot()
	Sound.play(WeaponCatalog.ENTRIES[WeaponCatalog.SUBFUSIL].shot_cue)
	_fire_smg_round(float(smg_rounds * 2 - 1) * 23.0)


func _fire_smg_round(spread: float) -> void:
	var round := _spawn_projectile(Weapon.NORMAL, spread)
	round.speed = 665.0
	round.time_left = 0.50


func _blast(at: Vector2, radius: float, damage: int, tint: Color, cue: StringName = &"explosion") -> void:
	CombatArea.damage(get_world_2d().direct_space_state, at, radius, damage, [get_rid()], player_slot if duel else -1, 0.84 if duel else 1.0)
	CombatEffect.burst(get_parent(), at, tint, 11, radius * 0.65)
	Sound.play(cue)


func _reset_duel_combo() -> void:
	combo_step = 0
	combo_left = 0.0
	duel_combo_target = -1


func _cancel_duel_attack() -> void:
	duel_attack_left = 0.0
	duel_strike_left = 0.0
	duel_attack_kind = 0
	duel_attack_step = 0
	melee_left = 0.0
	sprite.speed_scale = 1.0


func _tick_duel_combat(delta: float) -> void:
	combo_left = maxf(0.0, combo_left - delta)
	if combo_left <= 0.0:
		_reset_duel_combo()
	duel_combo_display_left = maxf(0.0, duel_combo_display_left - delta)
	if duel_combo_display_left <= 0.0:
		duel_combo_display = 0
	duel_stun_left = maxf(0.0, duel_stun_left - delta)
	guard_left = maxf(0.0, guard_left - delta)
	var guard_button := controls.pressed(&"grenade") and ((duel and not duel_grenades_enabled) or grenades == 0)
	var wants_guard := is_on_floor() and hybrid.reload_left <= 0.0 and hybrid_shot_left <= 0.0 and duel_attack_left <= 0.0 and duel_stun_left <= 0.0 and maneuver_left <= 0.0 and (guard_button or (controls.aim > 0.5 and controls.pressed(&"slide")))
	if wants_guard and not guarding and combat_energy > 0.28:
		guard_left = 0.14
	guarding = wants_guard and (combat_energy > 0.28 or (guarding and combat_energy > 0.0))
	combat_energy = clampf(combat_energy + delta * (-0.20 if guarding else 0.25 if not wants_guard else 0.0), 0.0, 1.0)


func _tick_duel_attack(delta: float) -> void:
	duel_buffer_left = maxf(0.0, duel_buffer_left - delta)
	if duel_attack_left > 0.0:
		duel_attack_left = maxf(0.0, duel_attack_left - delta)
		if duel_strike_left > 0.0:
			duel_strike_left -= delta
			if duel_strike_left <= 0.0:
				duel_strike_left = 0.0
				_resolve_duel_strike()
		if duel_attack_left <= 0.0:
			_cancel_duel_attack()
			if sprite.animation == &"melee" or sprite.animation in DuelMasterArt.ATTACKS or String(sprite.animation).begins_with("knife_"):
				sprite.stop()
	if duel_stun_left > 0.0 or duel_attack_left > 0.0 or duel_damage_locked:
		return
	if hybrid.reload_left > 0.0:
		if not _priority_pose():
			_sync_hybrid_reload_pose()
		return
	if hybrid_shot_left > 0.0:
		return
	if guarding or maneuver_left > 0.0:
		if not _priority_pose():
			_play_movement_animation()
		return
	if sprite.animation == &"hurt" and sprite.is_playing():
		sprite.stop()
	if _priority_pose():
		return
	if (campaign_hybrid or duel_grenades_enabled) and grenades > 0 and controls.just_pressed(&"grenade"):
		_throw_grenade()
		_play_action(&"throw")
		return
	if (controls.just_pressed(&"ability") or controls.just_pressed(&"ultimate_touch")) and (not duel or duel_abilities_enabled):
		duel_buffer_left = 0.0
		_reset_duel_combo()
		_dispatch_power(controls.just_pressed(&"ultimate_touch"))
		return
	if hybrid.armed() and not controls.just_pressed(&"melee") and not controls.just_pressed(&"weapon_cycle") and (controls.just_pressed(&"shoot") or (controls.pressed(&"shoot") and hybrid.spec(hybrid.mode).get("automatic", false))):
		duel_buffer_left = 0.0
		_try_hybrid_fire()
		return
	if duel_buffer_left > 0.0:
		var kind := duel_buffer_kind
		duel_buffer_left = 0.0
		_start_duel_attack(kind)
		return
	if not _action_busy():
		_play_movement_animation()


func _tick_hybrid(delta: float) -> void:
	if duel_weapon_time > 0.0:
		duel_weapon_time = maxf(0.0, duel_weapon_time - delta)
		if duel_weapon_time <= 0.0:
			_return_duel_weapon()
	var was_reloading := hybrid.reload_left > 0.0
	hybrid.tick(delta)
	hybrid_shot_left = maxf(0.0, hybrid_shot_left - delta)
	if was_reloading and hybrid.reload_left <= 0.0:
		sprite.stop()
	var reload_requested := controls.just_pressed(&"reload_touch")
	if not (controls.just_pressed(&"weapon_cycle") or reload_requested) or guarding or duel_attack_left > 0.0 or duel_stun_left > 0.0 or (hybrid_shot_left > 0.0 and is_on_floor()) or _priority_pose() or maneuver_left > 0.0 or duel_damage_locked:
		return
	if reload_requested or (controls.aim > 0.5 and hybrid.armed()):
		if hybrid.armed():
			_begin_hybrid_reload()
		return
	if hybrid.reload_left > 0.0:
		hybrid.cancel_reload()
	if tournament_guns_only:
		hybrid.mode = HybridLoadout.SECONDARY if hybrid.mode == HybridLoadout.PRIMARY else HybridLoadout.PRIMARY
	else:
		hybrid.cycle()
	_reset_duel_combo()
	duel_buffer_left = 0.0
	fire_buffer_left = 0.0
	sprite.stop()
	_play_movement_animation()


func borrow_duel_weapon(index: int) -> void:
	duel_previous_weapon.assign([hybrid.principal, hybrid.magazines[HybridLoadout.PRIMARY], hybrid.reserves[HybridLoadout.PRIMARY]])
	hybrid.set_principal(index)
	hybrid.mode = HybridLoadout.PRIMARY
	hybrid.cancel_reload()
	hybrid.magazines[HybridLoadout.PRIMARY] = 10
	hybrid.reserves[HybridLoadout.PRIMARY] = 0
	duel_weapon_time = 9.0
	fire_buffer_left = 0.0
	sprite.stop()
	_play_movement_animation()


func _return_duel_weapon() -> void:
	hybrid.set_principal(duel_previous_weapon[0])
	hybrid.magazines[HybridLoadout.PRIMARY] = duel_previous_weapon[1]
	hybrid.reserves[HybridLoadout.PRIMARY] = duel_previous_weapon[2]
	duel_previous_weapon.clear()
	duel_weapon_time = 0.0


func _begin_hybrid_reload() -> void:
	if hybrid.start_reload():
		_sync_hybrid_reload_pose()


func _sync_hybrid_reload_pose() -> void:
	if not is_on_floor():
		_play_movement_animation()
		return
	var clip := &"r_reload" if hybrid.mode == HybridLoadout.PRIMARY else &"p_reload"
	if sprite.animation == clip or not sprite.sprite_frames.has_animation(clip):
		return
	var frames := sprite.sprite_frames.get_frame_count(clip)
	var duration: float = hybrid.spec(hybrid.mode).reload
	var remaining := clampf(hybrid.reload_left / duration, 0.0, 1.0)
	var phase := minf(float(frames) * (1.0 - remaining), float(frames) - 0.001)
	_play_action(clip)
	sprite.speed_scale = float(frames) / (duration * sprite.sprite_frames.get_animation_speed(clip))
	sprite.set_frame_and_progress(floori(phase), fposmod(phase, 1.0))


func _try_hybrid_fire() -> void:
	if not hybrid.armed() or hybrid.reload_left > 0.0 or hybrid_shot_left > 0.0:
		return
	if hybrid.magazines[hybrid.mode] <= 0:
		_begin_hybrid_reload()
		return
	if not hybrid.spend():
		return
	duel_respawn_guard = 0.0
	var direction := _shot_vector()
	shot_direction = direction
	var data: Dictionary = hybrid.spec(hybrid.mode)
	var clip := &"r_shoot" if is_on_floor() else &"r_air_shoot"
	if hybrid.mode == HybridLoadout.SECONDARY:
		clip = &"p_shoot" if is_on_floor() else (&"p_air_rise" if velocity.y < 0.0 else &"p_air_fall")
	_play_action(clip)
	# La segunda pose incluye el destello; sincronizarla con el disparo.
	if clip not in [&"p_air_rise", &"p_air_fall"]:
		sprite.set_frame_and_progress(1, 0.0)
	hybrid_shot_left = data.get("recovery", 0.23)
	if is_on_floor() and data.id != WeaponCatalog.SUBFUSIL:
		velocity.x = 0.0
	var bridge := get_node_or_null("R8VisualBridge")
	if bridge:
		bridge.sync_pose()
	var origin := DuelMasterArt.muzzle_global(self, clip)
	var modular_muzzle: bool = bridge != null and bridge.using_modular_pose()
	if modular_muzzle:
		var barrel: Vector2 = data.get("barrel", Vector2(350, 45) if hybrid.mode == HybridLoadout.PRIMARY else Vector2(181, 28))
		origin = bridge.art.weapon_point(barrel)
	var body_origin := global_position + Vector2(0, -8)
	if direction.y != 0 and not modular_muzzle:
		origin = body_origin + direction * 21.0
	var muzzle_color: Color = data.get("ink", Color("#ffd099") if data.id == 1 else Color("#efcf95"))
	var volley: Dictionary = {}
	for radians: float in data.get("spread", [0.0]):
		var shot := PROJECTILE_SCENE.instantiate() as Projectile
		var heading := direction.rotated(radians)
		shot.source_player = self
		shot.owner_slot = player_slot if duel else -1
		shot.muzzle_origin = body_origin
		shot.direction = heading.x
		shot.vertical_speed = heading.y * Projectile.SPEED
		shot.rotation = heading.angle()
		shot.damage = 1
		shot.damage_scale = data.damage
		shot.light_target_bonus = data.get("light_target_bonus", 1.0)
		shot.falloff_start = data.get("falloff_start", 0.0)
		shot.pierce_left = data.get("pierce", 0)
		shot.slow_seconds = data.get("slow", 0.0)
		shot.chain_jumps = data.get("chain", 0)
		shot.plasma_impact = data.get("plasma", false)
		shot.explosive_radius = data.get("explosive", 0.0)
		shot.volley = volley
		shot.weapon_ink = muzzle_color
		if data.id == WeaponCatalog.TRICOLOR:
			shot.weapon_ink = Color("#ffe185") if radians < 0.0 else (Color("#79baff") if radians == 0.0 else Color("#ff6a5b"))
		shot.speed = data.speed
		shot.time_left = data.flight
		for member in get_tree().get_nodes_in_group(&"crew"):
			if not duel or member == self or member.duel_team == duel_team:
				shot.excluded.append(member.get_rid())
		get_parent().add_child(shot)
		shot.global_position = origin
	var extra_flash: bool = direction.y != 0 or clip in [&"p_air_rise", &"p_air_fall"] or data.has("art") or (bridge and bridge.using_modular_pose())
	if extra_flash and not (bridge and bridge.using_composite_pose()):
		CombatEffect.burst(get_parent(), origin, muzzle_color, 7 if data.id == 1 else 4, 12.0)
	shots_fired += 1
	Sound.play(WeaponCatalog.ENTRIES[int(data["id"])].shot_cue)


func _start_duel_attack(kind: int) -> void:
	if not tournament_melee_allowed or not hybrid_combat() or health <= 0 or duel_damage_locked or duel_attack_left > 0.0 or duel_stun_left > 0.0 or guarding:
		return
	duel_attack_facing = facing
	duel_attack_aim = controls.aim
	duel_attack_kind = kind
	duel_attack_step = 1
	if not is_on_floor():
		duel_attack_kind = 3
	elif kind == 2 and controls.aim < -0.5 and hybrid.mode == HybridLoadout.HANDS:
		duel_attack_kind = 4
	elif kind == 1 and combo_left > 0.0 and combo_step > 0:
		duel_attack_step = mini(combo_step + 1, 3)
	if duel_attack_kind != 1:
		if combat_energy < 0.18 and duel_attack_kind != 3:
			_cancel_duel_attack()
			return
		if duel_attack_kind != 3:
			combat_energy = maxf(0.0, combat_energy - 0.18)
		_reset_duel_combo()
	elif duel_attack_step == 3:
		duel_attack_kind = 5 # remate de cadena, no consume energía
	duel_respawn_guard = 0.0
	var light := duel_attack_kind == 1
	duel_strike_left = 0.075 if light else 0.14 if duel_attack_kind == 2 else 0.10
	duel_attack_left = 0.25 if light else 0.44 if duel_attack_kind == 2 else 0.37
	if hybrid.mode != HybridLoadout.HANDS:
		var duration: float = hybrid.blade_spec()[3]
		duel_attack_left *= duration
		duel_strike_left *= duration
	melee_left = duel_attack_left
	var requested_clip := DuelMasterArt.strike_clip(duel_attack_kind, duel_attack_step)
	if hybrid.mode != HybridLoadout.HANDS and hybrid.blade == HybridLoadout.KNIFE:
		match duel_attack_kind:
			3: requested_clip = &"knife_air"
			2: requested_clip = &"knife_heavy"
			_: requested_clip = StringName("knife_%d" % duel_attack_step)
	_play_action(requested_clip if sprite.sprite_frames.has_animation(requested_clip) else &"melee")
	var clip := sprite.animation
	var frames := sprite.sprite_frames.get_frame_count(clip)
	var fps := sprite.sprite_frames.get_animation_speed(clip)
	if fps > 0.0:
		sprite.speed_scale = clampf(float(frames) / (fps * duel_attack_left), 0.65, 3.5)


func _resolve_duel_strike() -> void:
	var kind := duel_attack_kind
	if kind == 0 or health <= 0 or duel_damage_locked:
		return
	var reach := 66.0 if kind == 2 or kind == 5 else 50.0
	var edge_power := 1.0
	if hybrid.mode != HybridLoadout.HANDS:
		var blade: Array = hybrid.blade_spec()
		reach += float(blade[1])
		edge_power = float(blade[2])
	var aim_y := -25.0 if kind == 4 else 14.0 if kind == 3 else -6.0
	if kind == 2 and duel_attack_aim > 0.5:
		aim_y = 17.0
	var at := global_position + Vector2(duel_attack_facing * reach * 0.55, aim_y)
	var rivals: Array[Node2D] = []
	var excluded: Array[RID] = []
	for actor in get_tree().get_nodes_in_group(&"crew"):
		if actor is CharacterBody2D:
			excluded.append(actor.get_rid())
		if actor == self or not actor is CharacterBody2D or not actor.duel or actor.health <= 0 or actor.duel_team == duel_team:
			continue
		var gap: Vector2 = actor.global_position - global_position
		if gap.x * duel_attack_facing < -8.0 or absf(gap.x) > reach or absf(gap.y - aim_y) > 35.0:
			continue
		rivals.append(actor)
	rivals.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	var landed := false
	var target_slot := -1
	if campaign_hybrid:
		landed = CombatArea.damage(get_world_2d().direct_space_state, at, reach * 0.5, profile.power + int(kind != 1), excluded, -1, edge_power, true) > 0
	for rival in rivals:
		var ray := PhysicsRayQueryParameters2D.create(global_position, rival.global_position, 1, excluded)
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		if (kind == 1 or kind == 5) and duel_attack_step > 1 and rival.player_slot != duel_combo_target:
			kind = 1
			duel_attack_step = 1
		var amount := 0.4 if kind == 1 and duel_attack_step == 1 else 0.6 if kind == 1 else 0.8 if kind == 3 or kind == 4 else 1.0
		amount *= edge_power
		if firmes_left > 0.0:
			amount *= 1.20
		landed = rival.apply_rival_hit(player_slot, 1, true, amount, kind)
		target_slot = rival.player_slot
		if landed:
			at = rival.global_position + Vector2(0.0, -12.0)
		break # un golpe por ataque; sin atravesar a un defensor
	if landed and (kind == 1 or kind == 5):
		var confirmed := duel_attack_step if duel_combo_target == target_slot or duel_attack_step == 1 else 1
		duel_combo_display = confirmed
		if confirmed > 1 and profile_index in [1, 2]:
			combat_energy = minf(1.0, combat_energy + 0.05 * confirmed)
		duel_combo_display_left = 0.85
		if kind == 1:
			combo_step = confirmed
			combo_left = 0.62
			duel_combo_target = target_slot
		else:
			_reset_duel_combo()
	else:
		_reset_duel_combo()
	if landed:
		duel_hit_pause = 0.025 if kind == 1 else 0.045
	CombatEffect.burst(get_parent(), at, profile.accent if kind != 1 else Color("#fff2cd"), 10 if landed else 3, 28.0 if kind != 1 else 16.0, landed)
	var cue: StringName = &"heavy_melee" if kind != 1 else &"melee"
	if landed:
		cue = &"heavy_contact" if kind != 1 else &"melee_contact"
		if hybrid.mode != HybridLoadout.HANDS and hybrid.blade != HybridLoadout.KNIFE:
			cue = &"blade_impact" if hybrid.blade in ["garrote", "baston", "hacha_madera", "hacha_roja", "martillo", "mangual"] else &"blade_cut"
	Sound.play(cue)


func _melee() -> void:
	if duel:
		_start_duel_attack(1)
		return
	melee_left = 0.33
	var at := global_position + Vector2(facing * 34.0, 0)
	CombatArea.damage(get_world_2d().direct_space_state, at, 27.0, profile.power + 1, [get_rid()], player_slot if duel else -1)
	Sound.play(&"melee")
	_play_action(&"melee" if sprite.sprite_frames.has_animation(&"melee") else &"throw")


func _dispatch_power(ultimate := false) -> void:
	var ready := ability_left <= 0.0
	if ultimate or controls.pressed(&"melee"):
		_activate_ultimate()
	elif controls.aim < -0.5:
		_activate_secondary_power()
	else:
		activate_ability()
	if duel and ready and ability_left > 0.0:
		duel_respawn_guard = 0.0
		duel_powers_used += 1

func _power_particles(center: Vector2, radius: float, impact := false) -> void:
	var accent: Color = profile.accent
	var offset := Vector2(0, -12)
	match profile_index:
		0:
			accent = Color("#ffc05c")
			offset = Vector2(0, 16)
		1:
			accent = Color("#ed668e")
			offset = Vector2(-facing * 17, -10)
		2:
			accent = Color("#ffe3af")
			offset = Vector2(facing * 20, -8)
		4:
			accent = Color("#82dcf2")
			offset = Vector2(0, -22)
		5:
			accent = Color("#bd91ff")
			offset = Vector2(facing * 15, -16)
	CombatEffect.burst(get_parent(), center, accent, 10, radius, impact)
	CombatEffect.burst(get_parent(), center + offset, accent.lightened(0.30), 5, radius * 0.54)


func _activate_secondary_power() -> void:
	if ability_left > 0.0 or combat_energy < 0.35 or health <= 0:
		return
	alternate_power = true
	combat_energy -= 0.35
	ability_left = profile.cooldown
	_play_action(&"special")
	match profile_index:
		0, 4:
			var center := global_position + Vector2(facing * 32, 0)
			_blast(center, 68, 1, profile.accent, &"impact" if profile_index == 0 else &"guard")
			_power_particles(center, 38.0, true)
			for peer in get_tree().get_nodes_in_group(&"crew"):
				if duel and peer != self and peer.duel_team != duel_team and global_position.distance_to(peer.global_position) <= 84 and peer.dodge_guard_left <= 0:
					peer.impact_push = signf(peer.global_position.x - global_position.x) * 300
		5:
			resonance_pulses = 4
			resonance_delay = 0.0
			resonance_center = global_position + Vector2(facing * 54, 0)
		1:
			CharacterSpecialAdapterScript.wave_from(self)
			_power_particles(global_position, 68.0)
		2:
			energy_counter_left = 0.42
			_power_particles(global_position + Vector2(18 * facing, -8), 27.0, true)
	Sound.play(ABILITY_CUES.get(profile_index, &"ability"))

func activate_ability() -> void:
	if ability_left > 0.0 or health <= 0:
		return
	alternate_power = false
	if profile.visual_theme == &"oil":
		if firmes_left > 0.0:
			return
		firmes_left = FIRMES_DURATION
		_show_ability_quote()
		_play_action(&"special")
		_update_firmes_visual()
		_power_particles(global_position, 32.0)
		Sound.play(&"firmes")
		return
	ability_left = profile.cooldown
	_power_particles(global_position, 30.0)
	Sound.play(ABILITY_CUES.get(profile_index, &"ability"))
	match profile.ability:
		0:
			if duel:
				return
			burst_left = 5
			burst_delay = 0.0
		1:
			shield_left = 2.6
			$Shield.show()
		2:
			velocity.y = -jump_speed * 1.22
			variable_jump = false
			coyote_left = 0.0
			jump_buffer_left = 0.0
			stomp_pending = true
		3:
			var bolt := _spawn_projectile(Weapon.POWER)
			bolt.damage = 3
			bolt.pierce_left = 5
			bolt.modulate = profile.accent
			bolt.scale = Vector2(1.8, 1.4)
			_play_action(&"shoot")
		5:
			shield_left = 1.35
			$Shield.show()
			_play_action(&"special")
		6:
			echo_center = global_position + Vector2(74.0 * facing, 0.0)
			echo_left = 0.28
			_power_particles(echo_center, 30.0)
			_play_action(&"special")


func _activate_ultimate() -> bool:
	if combat_energy < 0.95 or ability_left > 0.0:
		return false
	alternate_power = true
	combat_energy = 0.0
	ability_left = profile.cooldown
	if profile_index == 4:
		bastion_center = global_position
		shield_left = 0.82
		$Shield.show()
	elif profile_index == 2:
		shield_left = 1.1
		impact_push = facing * 420.0
	elif profile_index == 5:
		velocity.y = -190.0
	elif profile_index == 0:
		firmes_left = FIRMES_DURATION
	ultimate_pulses = 3 if profile_index in [1, 2, 5] else 1
	ultimate_delay = 0.72 if profile_index == 4 else 0.16
	_power_particles(global_position, 45.0, true)
	if profile_index == 1:
		bastion_center = global_position
		CharacterSpecialAdapterScript.wave_at(self, bastion_center, 125.0, 1.25, true)
	_play_action(&"ultimate" if sprite.sprite_frames.has_animation(&"ultimate") else &"special")
	var signature: StringName = ABILITY_CUES.get(profile_index, &"ability")
	Sound.play({4: &"ultimate_duque", 5: &"ultimate_cepeda"}.get(profile_index, signature))
	return true


func _tick_ability(delta: float) -> void:
	if echo_left > 0.0:
		echo_left = maxf(0.0, echo_left - delta)
		if echo_left <= 0.0:
			_blast(echo_center, 52.0, 1, profile.accent, &"echo_cepeda")
			_power_particles(echo_center, 41.0, true)
	energy_counter_left = maxf(0.0, energy_counter_left - delta)
	if resonance_pulses > 0:
		resonance_delay -= delta
		if resonance_delay <= 0.0:
			resonance_pulses -= 1
			resonance_delay = 0.36
			CharacterSpecialAdapterScript.wave_at(self, resonance_center, 65.0, 0.65)
			_power_particles(resonance_center, 52.0)
	if ultimate_pulses > 0:
		ultimate_delay -= delta
		if ultimate_delay <= 0:
			ultimate_pulses -= 1
			ultimate_delay = 0.33
			var reach := 48.0 if profile_index in [2, 4] else 76.0
			var center := bastion_center if profile_index in [1, 4] else global_position + Vector2(facing * reach, 0)
			if profile_index == 1:
				CharacterSpecialAdapterScript.wave_at(self, center, reach + 30.0, 0.8, true)
			var impact_cue: StringName = {0: &"explosion", 1: &"petro", 2: &"parry", 4: &"guard", 5: &"echo_cepeda"}.get(profile_index, &"explosion")
			_blast(center, reach, 1 if profile_index in [1, 2, 5] else 2, profile.accent, impact_cue)
			_power_particles(center, reach * 0.71, ultimate_pulses == 0)
	if firmes_left > 0.0:
		firmes_left = maxf(0.0, firmes_left - delta)
		if firmes_left == 0.0:
			ability_left = profile.cooldown
	else:
		ability_left = maxf(0.0, ability_left - delta * (1.65 if boost_left > 0.0 else 1.0))
	_update_firmes_visual()


func _end_firmes() -> void:
	if firmes_left > 0.0:
		firmes_left = 0.0
		ability_left = profile.cooldown
	_update_firmes_visual()


func _update_firmes_visual() -> void:
	$FirmesAura.visible = firmes_left > 0.0 and health > 0
	if $FirmesAura.visible:
		$FirmesAura.default_color.a = 0.46 + sin(firmes_left * 13.0) * 0.21


func ability_status() -> String:
	if is_instance_valid(skill_adapter) and skill_adapter.active_left > 0.0:
		return "Activo · %.1f s" % skill_adapter.active_left
	if firmes_left > 0.0:
		return "Activo · %.1f s" % firmes_left
	return "Lista" if ability_left <= 0.0 else "%.1f s" % ability_left


func _show_ability_quote() -> void:
	var previous := get_node_or_null("AbilityQuote")
	if previous != null:
		previous.queue_free()
	var label := Label.new()
	label.name = "AbilityQuote"
	label.position = Vector2(-103.0, -76.0)
	label.size.x = 206.0
	if duel:
		label.position.y = -110.0 - (player_slot % 2) * 26.0
		label.add_theme_font_size_override("font_size", 12)
	label.z_index = 5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("outline_size", 7)
	label.add_theme_color_override("font_outline_color", Color(0.09, 0.13, 0.17))
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.10, 0.16, 0.19, 0.94)
	card.border_color = Color(0.83, 0.70, 0.44)
	card.border_width_bottom = 2
	label.add_theme_stylebox_override("normal", card)
	label.text = "¡Firmes por la patria!"
	add_child(label)
	var fade := label.create_tween()
	fade.tween_interval(1.15)
	fade.tween_property(label, "modulate:a", 0.0, 0.22)
	fade.tween_callback(label.queue_free)


func _tick_burst(delta: float) -> void:
	if burst_left <= 0:
		return
	burst_delay -= delta
	if burst_delay <= 0.0:
		burst_left -= 1
		burst_delay = 0.085
		_prepare_shot()
		_spawn_projectile(Weapon.NORMAL, float(burst_left % 3 - 1) * 55.0)
		Sound.play(&"machine")
		if not _action_busy():
			_play_action(&"run_shoot" if absf(velocity.x) > 45.0 else &"shoot")

