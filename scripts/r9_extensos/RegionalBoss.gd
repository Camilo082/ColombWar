extends "res://scripts/Boss.gd"

const Regions = preload("res://scripts/r9_extensos/Regions.gd")
const OPENING := [Strike.BOLT, Strike.LOB, Strike.HIGH, Strike.HIGH, Strike.BOLT, Strike.LOB, Strike.BOLT]
const FOLLOW_UP := [Strike.HIGH, Strike.BOLT, Strike.LOB, Strike.BOLT, Strike.LOB, Strike.HIGH, Strike.BOLT]

@export_range(0, 6) var region := 0

const VISUAL_ROOT := "res://assets/enemy/r10/bosses/"
const WARNING_TINTS := [Color("#ffdf81"), Color("#8ee6ff"), Color("#ff9a58"), Color("#ff6868")]
const PHASE_CUES := [&"guard", &"plasma", &"heavy", &"energy", &"launcher", &"arc", &"heavy_melee"]
var active_clip: StringName
var clip_elapsed := 0.0
var strike_clip: StringName
var warning_duration := 1.0
var aligned_to_floor := false


func _ready() -> void:
	var frames_path: String = VISUAL_ROOT + Regions.SLUGS[region] + "/BossFrames.tres"
	if ResourceLoader.exists(frames_path, "SpriteFrames"):
		visual_frames = load(frames_path) as SpriteFrames
	else:
		visual_sheet = load("res://assets/enemy/r9_originales/jefe_%d.png" % region) as Texture2D
	max_health = [18, 20, 23, 25, 27, 24, 28][region]
	hit_points = max_health
	preferred_distance = [160.0, 135.0, 210.0, 190.0, 225.0, 155.0, 170.0][region]
	recovery_seconds = [1.60, 1.44, 1.58, 1.36, 1.46, 1.52, 1.42][region]
	phase_count = 2 if region < 2 else 3
	second_phase_health = 0.63
	final_phase_health = 0.30
	patrol_radius = 176.0
	activation_range = 405.0
	$Sprite/Armor.hide()
	super()
	if visual_frames != null:
		if region == 1:
			_fit_locomotive_body()
		sprite.texture = visual_frames.get_frame_texture(&"idle", 0)
		sprite.scale = Vector2.ONE
		var frame := sprite.texture.get_image()
		var footprint := frame.get_used_rect()
		sprite.position.y = _foot_offset() - (footprint.end.y - frame.get_height() * 0.5)
		rest_sprite_position = sprite.position
		$HealthBar.position.y = sprite.position.y + footprint.position.y - frame.get_height() * 0.5 - 12.0


func _fit_locomotive_body() -> void:
	# The armored locomotive is wider and lower than the common upright body.
	var body := $CollisionShape2D as CollisionShape2D
	var feet := _foot_offset()
	var shape := body.shape.duplicate() as RectangleShape2D
	shape.size = Vector2(106, 64)
	body.shape = shape
	body.position.y = feet - shape.size.y * 0.5


func _physics_process(delta: float) -> void:
	if visual_frames != null and not aligned_to_floor:
		aligned_to_floor = true
		var feet := global_position + Vector2.DOWN * _foot_offset()
		var ray := PhysicsRayQueryParameters2D.create(
			feet - Vector2(0, 4), feet + Vector2(0, 35), WORLD_MASK, [get_rid()])
		var ground := get_world_2d().direct_space_state.intersect_ray(ray)
		if ground.get("collider") is StaticBody2D and ground.normal.y < -0.8:
			var offset: float = ground.position.y - feet.y - 1.0
			$CollisionShape2D.position.y += offset
			$Contact.position.y += offset
			$HealthBar.position.y += offset
			sprite.position.y += offset
			rest_sprite_position = sprite.position
	super(delta)


func balance_for_party(size: int) -> void:
	max_health += (size - 1) * 3
	restore_health(max_health)


func _boss_name() -> String:
	return Regions.BOSSES[region]


func _pattern() -> Array[int]:
	var opener: int = OPENING[region]
	var follow: int = FOLLOW_UP[region]
	if phase == 1:
		return [opener] if use_burst else [Strike.BOLT]
	if phase == 2:
		return [opener, follow] if use_burst else [follow]
	return [follow, opener, Strike.BOLT] if use_burst else [opener, follow]


func _boss_warning_duration(seconds: float) -> float:
	return maxf(0.49, super(seconds))


func _barrel_height(strike: int) -> float:
	# The playable floor is 24 px below the boss origin in Arte Cierre.
	match strike:
		Strike.HIGH: return -36.0
		Strike.LOB: return -20.0
		_: return -6.0


func _warn_next_strike() -> void:
	super()
	if visual_frames != null and attack == Attack.WARNING:
		warning_duration = attack_timer


func _on_warning(strike: int) -> void:
	if visual_frames == null:
		return
	var tint: Color = WARNING_TINTS[strike]
	var marker := PackedVector2Array([Vector2.ZERO, Vector2(20.0 * aim, 0)])
	if strike == Strike.LOB:
		marker = PackedVector2Array([Vector2.ZERO, Vector2(22.0 * aim, -16), Vector2(51.0 * aim, -24), Vector2(77.0 * aim, -16)])
	shot_guide.visible = true
	shot_guide.points = marker if strike == Strike.LOB else shot_guide.points
	shot_guide.default_color = Color(tint, 0.68)


func _perform_strike(strike: int) -> void:
	super(strike)
	if visual_frames == null or visual_attack_time <= 0.0:
		return
	var primary: bool = strike == OPENING[region]
	if OPENING[region] == FOLLOW_UP[region]:
		# The Arriero already uses the same projectile in both patterns.
		primary = phase == 1 or (use_burst and not strikes.is_empty())
	strike_clip = &"primary" if primary else &"secondary"
	active_clip = &""
	CombatEffect.burst(get_parent(), global_position + Vector2(51.0 * aim, _barrel_height(strike)), WARNING_TINTS[strike], 5, 15.0)


func _visual_pose(clip: StringName, _frame: int, delta: float, step_x: float) -> Texture2D:
	var next := &"move" if absf(step_x) > 0.01 else &"idle"
	if attack == Attack.TRANSITION:
		next = &"phase"
	elif clip == &"hurt":
		next = &"hurt"
	elif attack == Attack.WARNING:
		next = &"windup"
	elif strike_clip != &"" and (clip == &"attack" or (active_clip == strike_clip and clip_elapsed < 0.26)):
		next = strike_clip
	elif attack == Attack.RECOVERY:
		next = &"recover"
	if next != active_clip:
		active_clip = next
		clip_elapsed = 0.0
		if next == &"phase":
			Sound.play(PHASE_CUES[region])
	else:
		clip_elapsed += delta
	var count := visual_frames.get_frame_count(next)
	var index := floori(clip_elapsed * visual_frames.get_animation_speed(next))
	if next == &"windup":
		index = floori((1.0 - clampf(attack_timer / warning_duration, 0.0, 1.0)) * count)
	elif next == &"phase":
		index = floori((1.0 - clampf(attack_timer / 0.86, 0.0, 1.0)) * count)
	elif visual_frames.get_animation_loop(next):
		index %= count
	return visual_frames.get_frame_texture(next, clampi(index, 0, count - 1))


func _play_defeat() -> void:
	if visual_frames == null:
		super()
		return
	dying = true
	set_deferred("collision_layer", 0)
	$CollisionShape2D.set_deferred("disabled", true)
	$HealthBar.hide()
	_clear_warning()
	_defeat_blast(Vector2(-21, 5), 49.0)
	sprite.position = rest_sprite_position
	sprite.self_modulate = Color.WHITE
	var sequence := create_tween()
	var count := visual_frames.get_frame_count(&"defeat")
	for i in count:
		sequence.tween_callback(_defeat_pose.bind(i))
		sequence.tween_interval(0.56 / count)
	sequence.tween_callback(_finish_defeat)


func _defeat_pose(index: int) -> void:
	sprite.texture = visual_frames.get_frame_texture(&"defeat", index)
	if index == 3 or index == 6:
		_defeat_blast(Vector2(16.0 * sprite.scale.x, -18 if index == 3 else 9), 36.0 if index == 3 else 58.0)
