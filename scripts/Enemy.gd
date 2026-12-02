extends "res://scripts/CampaignActor.gd"

signal defeated

enum Visual { PATROL, ALERT, CHASE, ATTACK }
enum Brain { IDLE, PATROL, ALERT, CHASE, ATTACK, HURT, RETURN, DEAD }
enum Charge { PATROL, WINDUP, RUSH, RECOVER }
enum Melee { READY, WINDUP, RECOVER }

const Player = preload("res://scripts/Player.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")
const RegionalEnemyVisual := preload("res://scripts/r10/RegionalEnemyVisual.gd")
const POSES: SpriteFrames = preload("res://assets/enemy/EnemyFrames.tres")
var foot_pixels: Dictionary = {}
const ALERT_COLOR := Color(1.0, 0.62, 0.24)
const CAMPAIGN_DIFFICULTY := preload("res://scripts/CampaignDifficulty.gd")
var difficulty_tier := 0
var campaign_level := 0
var warning_scale := 1.0
var recovery_scale := 1.0
var attack_spacing := 0.15

@export_range(40.0, 700.0) var detection_range := 165.0
@export_range(12.0, 100.0) var attack_range := 32.0
@export_range(0.0, 1.0) var reaction_time := 0.14
@export_range(0.0, 2.0) var lose_target_delay := 0.45
@export_range(0.2, 2.0) var chase_speed_scale := 1.0
@export var armored_advance: bool = false
@export var charge_attack: bool = false
@export var hit_points: int = 1
@export var visual_sheet: Texture2D
@export var visual_frames: SpriteFrames
@export_range(0.1, 1.0, 0.01) var melee_windup := 0.24
@export_range(0.2, 2.0, 0.05) var melee_recovery := 0.65

var melee_state := Melee.READY
var melee_timer := 0.0
var melee_heading := -1.0
var rush_spent := false

var stagger_left: float = 0.0
var skill_slow: Timer
var charge_state := Charge.PATROL
var charge_timer := 0.0
var charge_heading := 1.0
var detected_player: Player
var visual_state: Visual = Visual.PATROL
var visual_hit_time: float = 0.0
var visual_attack_time: float = 0.0
var gait: float = 0.0
var pose_time: float = 0.0
var brain := Brain.PATROL
var sense_refresh := 0.0
var reaction_left := 0.0
var lost_left := 0.0
var last_seen_x := 0.0
var patrol_pause := 0.0
var return_home := false
var wake_refresh: float = 0.0
var awake: bool = true
var alternate_poses: Array[AtlasTexture] = []
var regional_visual: Sprite2D
var pose_lookup: Dictionary = {}

@onready var sprite: Sprite2D = $Sprite
@onready var detection: Area2D = $Detection
@onready var contact: Area2D = $Contact
@onready var rest_sprite_position: Vector2 = sprite.position
@onready var last_world_x: float = global_position.x


func _ready() -> void:
	add_to_group(&"aim_targets")
	var sensor := $Detection/CollisionShape2D as CollisionShape2D
	var circle := sensor.shape as CircleShape2D
	if circle != null and detection_range > circle.radius + 20.0:
		circle = circle.duplicate() as CircleShape2D
		circle.radius = detection_range
		sensor.shape = circle
	if visual_frames != null:
		for clip in visual_frames.get_animation_names():
			for frame_index in visual_frames.get_frame_count(clip):
				var pose := visual_frames.get_frame_texture(clip, frame_index)
				if pose != null:
					pose_lookup[pose] = [clip, frame_index]
		sprite.texture = _dedicated_pose(&"patrol", 0)
	elif visual_sheet != null:
		for index in range(4):
			var frame := AtlasTexture.new()
			frame.atlas = visual_sheet
			frame.region = Rect2(index * 40, 0, 40, 40)
			frame.filter_clip = true
			alternate_poses.append(frame)
		sprite.texture = alternate_poses[0]
	var art_path := RegionalEnemyVisual.resource_path_for(scene_file_path)
	# Plain actors instantiated in an inherited scene may not expose a scene path.
	if art_path.is_empty() and visual_frames == null and visual_sheet == null and get_script() == load("res://scripts/Enemy.gd"):
		art_path = RegionalEnemyVisual.resource_path_for("FastEnemy.tscn" if charge_attack else "ArmoredEnemy.tscn" if armored_advance else "SlowEnemy.tscn" if patrol_speed < 55.0 else "Enemy.tscn")
	if not art_path.is_empty() and ResourceLoader.exists(art_path, "SpriteFrames"):
		var art := load(art_path) as SpriteFrames
		if art != null:
			var presentation := RegionalEnemyVisual.new()
			presentation.install(self, art)
			regional_visual = presentation


func _process(delta: float) -> void:
	if is_queued_for_deletion() or hit_points <= 0:
		return
	var step_x := global_position.x - last_world_x
	var travel := absf(step_x)
	last_world_x = global_position.x
	visual_hit_time = maxf(0.0, visual_hit_time - delta)
	visual_attack_time = maxf(0.0, visual_attack_time - delta)
	var screen_position := get_global_transform_with_canvas().origin
	if not get_viewport_rect().grow(110.0).has_point(screen_position):
		return

	if visual_hit_time < 0.085:
		gait = fposmod(gait + travel * (0.20 if visual_state == Visual.CHASE else 0.14), TAU * 4.0)
	pose_time = fposmod(pose_time + delta, 8.0)
	var step := -roundf(absf(sin(gait)) * 2.0) if travel > 0.05 else 0.0
	var recoil := (1.0 if sprite.flip_h else -1.0) * roundf(visual_attack_time * 25.0)
	sprite.position = rest_sprite_position + Vector2(recoil, step)
	var pose := Visual.ATTACK if visual_attack_time > 0.0 else visual_state
	var clip: StringName = &"patrol"
	var frame := int(gait * 1.25) % 4
	match pose:
		Visual.ALERT:
			sprite.self_modulate = ALERT_COLOR
			clip = &"alert"
			frame = int(pose_time * 5.0) % 2
		Visual.CHASE:
			sprite.self_modulate = Color(1.12, 0.93, 0.82)
			clip = &"chase"
		Visual.ATTACK:
			sprite.self_modulate = Color(1.23, 1.14, 0.80)
			clip = &"attack"
			frame = clampi(int((0.12 - visual_attack_time) * 24.0), 0, 2)
		_:
			sprite.self_modulate = Color.WHITE
	if visual_hit_time > 0.0:
		sprite.self_modulate = Color(1.65, 1.45, 1.24)
		clip = &"hurt"
		frame = 0 if visual_hit_time > 0.07 else 1
	var texture: Texture2D
	if visual_frames != null:
		texture = _visual_pose(clip, frame, delta, step_x)
	elif not alternate_poses.is_empty():
		texture = alternate_poses[3 if clip == &"attack" else frame]
	else:
		texture = POSES.get_frame_texture(clip, frame)
	if sprite.texture != texture:
		sprite.texture = texture
	if settle_on_terrain:
		if not foot_pixels.has(texture):
			var bounds := texture.get_image().get_used_rect()
			foot_pixels[texture] = float(bounds.end.y) - texture.get_height() * 0.5
		sprite.position.y = _foot_offset() - float(foot_pixels[texture]) * sprite.scale.y


func _visual_pose(clip: StringName, frame: int, _delta: float, _step_x: float) -> Texture2D:
	return _dedicated_pose(clip, frame)


func _dedicated_pose(clip: StringName, frame: int) -> Texture2D:
	if visual_frames.has_animation(clip):
		var count := visual_frames.get_frame_count(clip)
		if count > 0:
			var texture := visual_frames.get_frame_texture(clip, mini(frame, count - 1))
			if texture != null:
				return texture
	# Never fall back to the old generic purple art when dedicated frames exist.
	for fallback in [&"move", &"idle", &"patrol"]:
		if visual_frames.has_animation(fallback) and visual_frames.get_frame_count(fallback) > 0:
			return visual_frames.get_frame_texture(fallback, mini(frame, visual_frames.get_frame_count(fallback) - 1))
	return sprite.texture


func network_sprite_pose() -> Array:
	if not is_instance_valid(regional_visual) and visual_frames != null and pose_lookup.has(sprite.texture):
		return pose_lookup[sprite.texture]
	return []


func apply_network_sprite_pose(pose: Array) -> void:
	if pose.size() != 2 or visual_frames == null or not visual_frames.has_animation(pose[0]):
		return
	var count := visual_frames.get_frame_count(pose[0])
	if count > 0:
		sprite.texture = visual_frames.get_frame_texture(pose[0], clampi(int(pose[1]), 0, count - 1))


func show_attack() -> void:
	visual_attack_time = 0.12
	brain = Brain.ATTACK
	visual_state = Visual.ATTACK


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if settle_on_terrain:
		_settle_feet(delta)
	wake_refresh -= delta
	if wake_refresh <= 0.0:
		wake_refresh = 0.17
		var nearest := Player.closest_to(self)
		awake = nearest != null and absf(nearest.global_position.x - global_position.x) < 880.0
	if not awake:
		detected_player = null
		brain = Brain.IDLE
		lost_left = 0.0
		return

	_update_detection(delta)
	visual_state = Visual.PATROL
	if is_instance_valid(detected_player):
		visual_state = Visual.ALERT
		if reaction_left > 0.0:
			brain = Brain.ALERT
			sprite.flip_h = detected_player.global_position.x < global_position.x
		else:
			brain = Brain.CHASE
	elif return_home:
		brain = Brain.RETURN
	else:
		brain = Brain.IDLE if patrol_pause > 0.0 else Brain.PATROL
	patrol_pause = maxf(0.0, patrol_pause - delta)
	if charge_attack:
		_update_charge(delta)
	stagger_left = maxf(0.0, stagger_left - delta)
	if stagger_left > 0.0:
		brain = Brain.HURT
	elif reaction_left <= 0.0 and patrol_pause <= 0.0:
		var order_pace := 1.28 if Engine.get_physics_frames() < int(get_meta(&"order_until", 0)) else 1.0
		var step := Vector2(_patrol_heading() * patrol_speed * order_pace * skill_movement_multiplier() * delta, 0.0)
		if not is_zero_approx(step.x):
			if not _try_ground_step(step):
				direction = -signf(step.x)
				if return_home:
					return_home = false
				if not is_instance_valid(detected_player):
					patrol_pause = 0.08
				if charge_state == Charge.RUSH:
					_set_charge(Charge.RECOVER, 0.54)
			else:
				direction = signf(step.x)
			sprite.flip_h = direction < 0.0

	if _uses_melee():
		_update_melee(delta)
	elif stagger_left <= 0.0:
		for body in contact.get_overlapping_bodies():
			if body is Player:
				body.take_contact_damage(self)


func _uses_melee() -> bool:
	return true


func apply_campaign_difficulty(level: int, tier: int) -> void:
	campaign_level = level
	difficulty_tier = tier
	var timing := CAMPAIGN_DIFFICULTY.profile(level, tier)
	warning_scale = timing.warning_scale
	recovery_scale = timing.recovery_scale
	attack_spacing = timing.attack_spacing
	patrol_speed *= 1.0 + tier * 0.09


func _warning_duration(seconds: float, minimum: float) -> float:
	return maxf(minf(seconds, minimum), seconds * warning_scale)


func _attack_recovery(seconds: float, minimum: float) -> float:
	return maxf(minf(seconds, minimum), seconds * recovery_scale)


func _update_melee(delta: float) -> void:
	melee_timer = maxf(0.0, melee_timer - delta)
	if stagger_left > 0.0:
		if melee_state == Melee.WINDUP:
			melee_state = Melee.RECOVER
			melee_timer = _attack_recovery(melee_recovery, 0.40)
		return
	if charge_state == Charge.RUSH:
		if not rush_spent:
			rush_spent = _hit_in_reach(charge_heading)
		return
	if charge_state != Charge.PATROL:
		return
	match melee_state:
		Melee.READY:
			if reaction_left <= 0.0 and _in_melee_range(detected_player):
				var preparation := _warning_duration(melee_windup, 0.21)
				if difficulty_tier > 0 and not _reserve_attack(detected_player, preparation):
					return
				melee_heading = -1.0 if detected_player.global_position.x < global_position.x else 1.0
				sprite.flip_h = melee_heading < 0.0
				melee_state = Melee.WINDUP
				melee_timer = preparation
		Melee.WINDUP:
			visual_state = Visual.ALERT
			brain = Brain.ATTACK
			if melee_timer <= 0.0:
				show_attack()
				_hit_in_reach(melee_heading)
				melee_state = Melee.RECOVER
				melee_timer = _attack_recovery(melee_recovery, 0.40)
		Melee.RECOVER:
			if melee_timer <= 0.0:
				melee_state = Melee.READY


func _in_melee_range(target: Player) -> bool:
	return is_instance_valid(target) and target.health > 0 and absf(target.global_position.x - global_position.x) <= attack_range and absf(target.global_position.y - global_position.y) <= 32.0


func _hit_in_reach(heading: float) -> bool:
	for body in contact.get_overlapping_bodies():
		var member := body as Player
		if _in_melee_range(member) and (member.global_position.x - global_position.x) * heading >= -6.0 and _has_line_of_sight(member):
			member.take_contact_damage(self)
			return true
	return false


func _update_detection(delta: float) -> void:
	reaction_left = maxf(0.0, reaction_left - delta)
	lost_left = maxf(0.0, lost_left - delta)
	if is_instance_valid(detected_player) and detected_player.health <= 0:
		detected_player = null
		sense_refresh = 0.0
	sense_refresh -= delta
	if sense_refresh > 0.0:
		return
	sense_refresh = 0.10
	var had_target := is_instance_valid(detected_player)
	var visible := _visible_target(detection.get_overlapping_bodies(), detection_range, 120.0, had_target)
	detected_player = visible
	if visible != null:
		if not had_target and not return_home:
			reaction_left = reaction_time
		_remember_target(visible)
	elif had_target:
		reaction_left = 0.0


func _remember_target(target: Player) -> void:
	last_seen_x = target.global_position.x
	lost_left = lose_target_delay
	return_home = true


func _search_heading() -> float:
	var gap := last_seen_x - global_position.x
	return signf(gap) * 0.72 if absf(gap) > 5.0 else 0.0


func _reserve_attack(target: Player, preparation: float) -> bool:
	var frame := Engine.get_physics_frames()
	if frame < int(target.get_meta(&"enemy_attack_until", 0)):
		return false
	target.set_meta(&"enemy_attack_until", frame + ceili((preparation + attack_spacing) * Engine.physics_ticks_per_second))
	return true


func _visible_target(candidates: Array, horizontal: float, vertical: float, tracking: bool) -> Player:
	var closest: Player
	var best := INF
	for node in candidates:
		var candidate := node as Player
		if candidate == null or candidate.health <= 0:
			continue
		var gap := candidate.global_position - global_position
		var sight := horizontal if tracking or signf(gap.x) == direction else horizontal * 0.75
		if absf(gap.x) > sight or absf(gap.y) > vertical or gap.length_squared() >= best:
			continue
		if _has_line_of_sight(candidate):
			closest = candidate
			best = gap.length_squared()
	return closest


func _has_line_of_sight(candidate: Player) -> bool:
	if not is_instance_valid(candidate) or candidate.health <= 0:
		return false
	var line := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10),
		candidate.global_position + Vector2(0, -10), WORLD_MASK, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(line)
	return hit.is_empty() or hit.get("collider") == candidate


func _set_charge(state: Charge, time: float) -> void:
	charge_state = state
	rush_spent = false
	charge_timer = time


func _update_charge(delta: float) -> void:
	charge_timer = maxf(0.0, charge_timer - delta)
	match charge_state:
		Charge.PATROL:
			if is_instance_valid(detected_player):
				var gap := detected_player.global_position - global_position
				if absf(gap.x) >= 96.0 and absf(gap.x) <= 186.0 and absf(gap.y) < 42.0:
					var preparation := _warning_duration(0.36 + float(posmod(roundi(patrol_origin_x), 6)) * 0.026, 0.35)
					if difficulty_tier > 0 and not _reserve_attack(detected_player, preparation):
						return
					charge_heading = signf(gap.x)
					sprite.flip_h = charge_heading < 0.0
					_set_charge(Charge.WINDUP, preparation)
		Charge.WINDUP:
			if not is_instance_valid(detected_player):
				_set_charge(Charge.RECOVER, 0.54)
				return
			visual_state = Visual.ALERT
			if charge_timer <= 0.0:
				_set_charge(Charge.RUSH, 0.31 + (difficulty_tier * 0.055 if campaign_level == 2 else 0.0))
				show_attack()
		Charge.RUSH:
			visual_state = Visual.CHASE
			if charge_timer <= 0.0:
				_set_charge(Charge.RECOVER, 0.56)
		Charge.RECOVER:
			if charge_timer <= 0.0:
				charge_state = Charge.PATROL


func apply_skill_slow(seconds: float) -> void:
	if skill_slow == null:
		skill_slow = Timer.new()
		skill_slow.name = "SkillSlow"
		skill_slow.one_shot = true
		skill_slow.process_callback = Timer.TIMER_PROCESS_PHYSICS
		add_child(skill_slow)
	skill_slow.start(maxf(seconds, skill_slow.time_left))


func skill_movement_multiplier() -> float:
	return 0.60 if skill_slow != null and not skill_slow.is_stopped() else 1.0


func _patrol_heading() -> float:
	if charge_state == Charge.RUSH:
		return charge_heading * 1.28
	if charge_state == Charge.RECOVER:
		return -charge_heading * 0.40
	if charge_state == Charge.WINDUP or melee_state != Melee.READY:
		return 0.0
	if is_instance_valid(detected_player):
		var distance := detected_player.global_position.x - global_position.x
		if absf(distance) <= attack_range or absf(detected_player.global_position.y - global_position.y) > 48.0:
			return 0.0
		visual_state = Visual.CHASE
		return signf(distance) * chase_speed_scale * (0.74 if armored_advance else 1.0)
	if return_home:
		if lost_left > 0.0:
			return _search_heading()
		var to_origin := patrol_origin_x - global_position.x
		if absf(to_origin) > 4.0:
			return signf(to_origin)
		return_home = false
	return direction


func takes_campaign_round_bonus() -> bool:
	return not armored_advance and not has_method(&"blocks_projectile")


func take_projectile_hit(damage: int) -> void:
	if damage <= 0 or is_queued_for_deletion():
		return

	hit_points -= damage
	visual_hit_time = 0.12
	brain = Brain.HURT
	stagger_left = maxf(stagger_left, 0.11)
	if armored_advance and hit_points > 0:
		stagger_left = 0.23
	if hit_points <= 0:
		brain = Brain.DEAD
		queue_free()
		_play_defeat_visual()
		CombatEffect.burst(get_parent(), global_position, Color(1.0, 0.53, 0.30), 8, 28.0)
		defeated.emit()


func _play_defeat_visual() -> void:
	if is_instance_valid(regional_visual):
		regional_visual.call("play_defeat")
	else:
		CombatEffect.falling_sprite(get_parent(), sprite)


