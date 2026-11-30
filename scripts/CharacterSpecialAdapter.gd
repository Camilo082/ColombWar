extends Node

const CombatEffect := preload("res://scripts/CombatEffect.gd")
const OilVisual := preload("res://scripts/OilAbilityVisual.gd")
const Aura := preload("res://scripts/CharacterSkillVisual.gd")
const WaveRadius := 180.0
const SlowSeconds := 3.0
const ShieldSeconds := 5.0
const CounterDamage := 2

var member
var active_left := 0.0
var previous_cooldown := 0.0
var was_firmes := false
var effect: Node2D


static func attach(player: Node) -> void:
	if player.profile.visual_theme not in [&"oil", &"petro", &"uribe"]:
		return
	var skill := new()
	skill.name = "CharacterSpecial"
	skill.member = player
	player.add_child(skill)
	player.skill_adapter = skill
	if player.profile.visual_theme != &"oil":
		player.get_node("EquippedWeapon").self_modulate.a = 0.0
	player.repositioned.connect(skill._clear_effect)
	player.health_changed.connect(skill._on_health_changed)


func _physics_process(delta: float) -> void:
	var cooldown: float = member.ability_left
	if member.health > 0:
		if member.profile.visual_theme == &"oil":
			var firmes: bool = member.firmes_left > 0.0
			if firmes and not was_firmes:
				_spawn_oil()
			was_firmes = firmes
		elif not member.alternate_power and cooldown > previous_cooldown + 0.10:
			_activate()
	if active_left > 0.0:
		active_left = maxf(0, active_left - delta)
		if active_left == 0.0:
			_clear_effect()
	previous_cooldown = cooldown


func _activate() -> void:
	_clear_effect()
	member._play_action(&"special")
	var petro: bool = member.profile.visual_theme == &"petro"
	_show_quote(member.profile.ability_name)
	_spawn_aura(petro)
	if petro:
		_wave()
	else:
		active_left = 3.0 if member.duel else ShieldSeconds


func _spawn_oil() -> void:
	var machinery := OilVisual.new()
	machinery.name = "Fracking"
	machinery.z_index = 2
	if LanSession.playing and not LanSession.is_host():
		machinery.process_mode = Node.PROCESS_MODE_ALWAYS
	member.add_child(machinery)
	if not LanSession.playing or LanSession.is_host():
		CombatEffect.burst(member.get_parent(), member.global_position + Vector2(0, 14), Color("#ffe3a0"), 6, 26.0, true)
	machinery.position = Vector2(0, 24)
	effect = machinery


func _spawn_aura(petro: bool) -> void:
	var visual := Aura.new()
	visual.name = "SpecialAura"
	visual.shield = not petro
	visual.z_index = 2
	if LanSession.playing and not LanSession.is_host():
		visual.process_mode = Node.PROCESS_MODE_ALWAYS
	member.add_child(visual)
	effect = visual


func sync_remote(remote_left: float) -> void:
	var firmes: bool = member.firmes_left > 0.0
	var cooling: float = member.ability_left
	if member.health <= 0:
		_clear_effect()
	elif member.profile.visual_theme == &"oil" and firmes and not was_firmes:
		_spawn_oil()
	elif member.profile.visual_theme == &"petro" and not member.alternate_power and cooling > previous_cooldown + 0.10:
		_clear_effect()
		_show_quote(member.profile.ability_name)
		_spawn_aura(true)
	elif member.profile.visual_theme == &"uribe":
		if remote_left > 0.0 and active_left <= 0.0:
			_show_quote(member.profile.ability_name)
			_spawn_aura(false)
		elif remote_left <= 0.0 and active_left > 0.0:
			_clear_effect()
		active_left = remote_left
	previous_cooldown = cooling
	was_firmes = firmes


func _on_health_changed(value: int) -> void:
	if value <= 0:
		_clear_effect()


func _clear_effect() -> void:
	active_left = 0.0
	if is_instance_valid(effect):
		effect.queue_free()
	effect = null
	var quote = member.get_node_or_null("SpecialQuote")
	if quote != null:
		quote.queue_free()


func _show_quote(words: String) -> void:
	var label := Label.new()
	label.name = "SpecialQuote"
	label.position = Vector2(-144, -85)
	label.size = Vector2(288, 47)
	if member.duel:
		label.position = Vector2(-92, -114 - (member.player_slot % 2) * 26)
		label.size = Vector2(184, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = words.to_upper()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 6
	label.add_theme_font_size_override("font_size", 11 if member.duel else 13)
	var bubble := StyleBoxFlat.new()
	bubble.bg_color = Color("#2e212a")
	bubble.border_color = member.profile.accent
	bubble.set_border_width_all(2)
	bubble.set_content_margin_all(5)
	label.add_theme_stylebox_override("normal", bubble)
	if LanSession.playing and not LanSession.is_host():
		label.process_mode = Node.PROCESS_MODE_ALWAYS
	member.add_child(label)
	label.modulate.a = 0.0
	var tween := label.create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.10)
	tween.tween_interval(1.1)
	tween.tween_property(label, "modulate:a", 0.0, 0.25)
	tween.tween_callback(label.queue_free)


func damage_multiplier(source: Node, allow_counter: bool) -> float:
	if active_left <= 0.0 or member.profile.visual_theme != &"uribe":
		return 1.0
	if is_instance_valid(effect):
		effect.flash_guard(member.facing)
	CombatEffect.burst(member.get_parent(), member.global_position + Vector2(member.facing * 12, -9), Color("#ffd477"), 5, 16.0, true)
	Sound.play(&"guard")
	if allow_counter and is_instance_valid(source) and source != member:
		_counter.call_deferred(source)
	return 0.5


func _counter(source: Node) -> void:
	if not is_instance_valid(source) or member.health <= 0 or active_left <= 0.0:
		return
	if source.has_method(&"take_projectile_hit"):
		CombatEffect.enemy_hit(source, CounterDamage, source.global_position)
	elif member.duel and source.has_method(&"apply_rival_hit"):
		source.call(&"apply_rival_hit", member.player_slot, 1, false)
	CombatEffect.burst(member.get_parent(), member.global_position, Color("#ffe4a8"), 8, 39.0)


func _wave() -> void:
	wave_at(member, member.global_position, WaveRadius, SlowSeconds, true)

static func wave_from(member: Node) -> void:
	wave_at(member, member.global_position, WaveRadius, SlowSeconds)

static func wave_at(member: Node, center: Vector2, radius: float, duration: float, pull := false) -> void:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0, center)
	query.collision_mask = 2
	query.exclude = [member.get_rid()]
	var seen := {}
	for hit in member.get_world_2d().direct_space_state.intersect_shape(query, 48):
		var actor = hit.get("collider")
		if actor == null or seen.has(actor):
			continue
		seen[actor] = true
		if member.duel and actor is CharacterBody2D and actor != member and actor.has_method(&"apply_rival_slow"):
			if member.duel_team >= 0 and actor.duel_team == member.duel_team:
				continue
			var sight := PhysicsRayQueryParameters2D.create(center, actor.global_position, 1, [member.get_rid()])
			var blocking: Dictionary = member.get_world_2d().direct_space_state.intersect_ray(sight)
			if not blocking.is_empty() and blocking.get("collider") != actor:
				continue
			actor.call(&"apply_rival_slow", duration, center.x, pull)
			CombatEffect.burst(member.get_parent(), actor.global_position, Color("#83adff"), 6, 18.0)
			continue
		var body := actor as AnimatableBody2D
		if body == null or not body.has_method(&"apply_skill_slow"):
			continue
		var ray := PhysicsRayQueryParameters2D.create(center, body.global_position, 1, [member.get_rid()])
		var blocking_enemy: Dictionary = member.get_world_2d().direct_space_state.intersect_ray(ray)
		if not blocking_enemy.is_empty() and blocking_enemy.get("collider") != body:
			continue
		body.call(&"apply_skill_slow", duration)
		if not body.has_node("SlowGlint"):
			var glint := Aura.new()
			glint.name = "SlowGlint"
			glint.slowed = true
			glint.z_index = 3
			body.add_child(glint)
		CombatEffect.burst(member.get_parent(), body.global_position, Color("#83adff"), 4, 13.0)
		if body.has_node("HealthBar"):
			continue
		var direction := signf(body.global_position.x - center.x)
		var impulse := Vector2(38.0 * (direction if direction != 0 else float(member.facing)), 0)
		if body.call(&"_has_ground_ahead", impulse) and not body.test_move(body.global_transform, impulse):
			body.global_position += impulse

