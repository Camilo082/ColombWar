extends "res://scripts/ShooterEnemy.gd"

@export_enum("Rondador", "Ariete", "Vigía", "Bastión") var role := 0

const ROLE_FRAMES := [
	"res://assets/enemy/r10/RondadorFrames.tres",
	"res://assets/enemy/r10/ArieteFrames.tres",
	"res://assets/enemy/r10/VigiaFrames.tres",
	"res://assets/enemy/r10/BastionFrames.tres",
]

var active_clip: StringName
var clip_time := 0.0


func _ready() -> void:
	visual_frames = load(ROLE_FRAMES[role]) as SpriteFrames
	detection_range = [324.0, 360.0, 368.0, 278.0][role]
	patrol_speed = [101.0, 115.0, 85.0, 80.0][role]
	hit_points = [2, 3, 2, 4][role]
	attack_range = [38.0, 37.0, 34.0, 46.0][role]
	can_fire = role == 2
	charge_attack = role == 1
	armored_advance = role == 3
	attack_cooldown = 1.18
	aim_time = 0.38
	retreat_distance = 90.0
	melee_windup = 0.30
	melee_recovery = 0.72
	super()
	if role == 0:
		# Use the existing full regional guard animation instead of the older patrol sheet.
		var art := load("res://assets/enemy/r10/regionales/guardia-colonial/EnemyFrames.tres") as SpriteFrames
		if art and not is_instance_valid(regional_visual):
			var presentation := RegionalEnemyVisual.new()
			presentation.install(self, art)
			regional_visual = presentation
	else:
		sprite.scale = Vector2.ONE
		sprite.texture = visual_frames.get_frame_texture(&"idle", 0)


func _patrol_heading() -> float:
	if can_fire and locked_shot == Vector2.ZERO and is_instance_valid(detected_player):
		var gap := detected_player.global_position - global_position
		if absf(gap.x) > 245.0 and absf(gap.y) < 70.0:
			visual_state = Visual.CHASE
			return signf(gap.x) * chase_speed_scale
	return super()


func _visual_pose(clip: StringName, frame: int, delta: float, step_x: float) -> Texture2D:
	if role == 0:
		return super(clip, frame, delta, step_x)
	var next := _role_clip(clip, step_x)
	if next != active_clip:
		active_clip = next
		clip_time = 0.0
	else:
		clip_time += delta
	var count := visual_frames.get_frame_count(active_clip)
	var index := floori(clip_time * visual_frames.get_animation_speed(active_clip))
	if visual_frames.get_animation_loop(active_clip):
		index %= count
	return visual_frames.get_frame_texture(active_clip, mini(index, count - 1))


func _role_clip(base: StringName, step_x: float) -> StringName:
	if base == &"hurt" or stagger_left > 0.0:
		return &"hurt"
	var moving := absf(step_x) > 0.01
	match role:
		1:
			match charge_state:
				Charge.WINDUP:
					return &"windup"
				Charge.RUSH:
					return &"rush"
				Charge.RECOVER:
					sprite.flip_h = charge_heading < 0.0
					return &"recover"
			if melee_state == Melee.WINDUP:
				return &"windup"
			if base == &"attack":
				return &"rush"
			if melee_state == Melee.RECOVER:
				return &"recover"
		2:
			if base == &"attack" or (active_clip == &"fire" and clip_time < 0.18):
				return &"fire"
			if locked_shot != Vector2.ZERO:
				return &"aim"
			if moving and is_instance_valid(detected_player):
				var offset := detected_player.global_position.x - global_position.x
				if step_x * offset < 0.0:
					sprite.flip_h = offset < 0.0
					return &"retreat"
		3:
			if melee_state == Melee.WINDUP:
				return &"windup"
			if base == &"attack" or (melee_state == Melee.RECOVER and active_clip == &"strike" and clip_time < 0.17):
				return &"strike"
			if melee_state == Melee.RECOVER:
				return &"recover"
			if is_instance_valid(detected_player) and not moving:
				return &"block"
	return &"move" if moving else &"idle"


func _play_defeat_visual() -> void:
	if role == 0:
		super()
		return
	var remains := AnimatedSprite2D.new()
	remains.name = &"RegionalDefeat"
	remains.sprite_frames = visual_frames
	remains.flip_h = sprite.flip_h
	remains.texture_filter = sprite.texture_filter
	remains.scale = sprite.scale
	remains.z_index = sprite.z_index
	var first := visual_frames.get_frame_texture(&"defeat", 0)
	var feet := float(first.get_image().get_used_rect().end.y) - first.get_height() * 0.5
	get_parent().add_child(remains)
	remains.global_position = global_position + Vector2(0, _foot_offset() - feet * sprite.scale.y)
	remains.animation_finished.connect(func():
		var fade := remains.create_tween()
		fade.tween_property(remains, "modulate:a", 0.0, 0.25).set_delay(0.20)
		fade.tween_callback(remains.queue_free))
	remains.play(&"defeat")
