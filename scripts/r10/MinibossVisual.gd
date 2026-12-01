extends "res://scripts/Boss.gd"

const ART_ROOT := "res://assets/enemy/r10/minibosses/"
const STRIKE_VISUAL_SECONDS := 0.16
const DEFEAT_SECONDS := 0.56

var active_clip: StringName
var clip_elapsed := 0.0
var warning_duration := 1.0
var strike_clip: StringName
var strike_left := 0.0


func _ready() -> void:
	var slug := _miniboss_slug()
	var frames_path := ART_ROOT + slug + "/MinibossFrames.tres"
	if not slug.is_empty() and ResourceLoader.exists(frames_path, "SpriteFrames"):
		visual_frames = load(frames_path) as SpriteFrames
	super()
	if visual_frames != null:
		sprite.texture = visual_frames.get_frame_texture(&"idle", 0)
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var image := sprite.texture.get_image()
		var bounds := image.get_used_rect()
		sprite.position = Vector2(0, _foot_offset() - bounds.end.y + image.get_height() * 0.5)
		rest_sprite_position = sprite.position
		$HealthBar.position.y = sprite.position.y + bounds.position.y - image.get_height() * 0.5 - 10.0
		$Sprite/Armor.hide()


func _miniboss_slug() -> String:
	return ""


func _warn_next_strike() -> void:
	super()
	if attack == Attack.WARNING:
		warning_duration = attack_timer


func _animate_strike(strike: int) -> void:
	if visual_frames != null:
		strike_clip = &"secondary" if strike == Strike.RUPTURE else &"primary"
		strike_left = STRIKE_VISUAL_SECONDS


func _process(delta: float) -> void:
	super(delta)
	strike_left = maxf(0.0, strike_left - delta)


func _visual_pose(clip: StringName, _frame: int, delta: float, step_x: float) -> Texture2D:
	var next := &"move" if absf(step_x) > 0.01 else &"idle"
	if attack == Attack.TRANSITION:
		next = &"phase"
	elif clip == &"hurt":
		next = &"hurt"
	elif attack == Attack.WARNING:
		next = &"windup"
	elif strike_left > 0.0:
		next = strike_clip
	elif attack == Attack.RECOVERY:
		next = &"recover"

	if next != active_clip:
		active_clip = next
		clip_elapsed = 0.0
	else:
		clip_elapsed += delta

	var count := visual_frames.get_frame_count(next)
	var index := floori(clip_elapsed * visual_frames.get_animation_speed(next))
	if next == &"windup":
		index = floori((1.0 - attack_timer / warning_duration) * count)
	elif next == &"phase":
		index = floori((1.0 - attack_timer / 0.86) * count)
	elif next == strike_clip and strike_left > 0.0:
		index = floori((1.0 - strike_left / STRIKE_VISUAL_SECONDS) * count)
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
	sprite.self_modulate = Color.WHITE
	sprite.position = rest_sprite_position
	var sequence := create_tween()
	var count := visual_frames.get_frame_count(&"defeat")
	for i in count:
		sequence.tween_callback(_defeat_frame.bind(i))
		sequence.tween_interval(DEFEAT_SECONDS / count)
	sequence.tween_callback(_finish_defeat)


func _defeat_frame(index: int) -> void:
	active_clip = &"defeat"
	sprite.texture = visual_frames.get_frame_texture(&"defeat", index)
	if index == 3:
		_defeat_blast(Vector2(18, -18), 36.0)
	elif index == 5:
		_defeat_blast(Vector2(5, 11), 58.0)
