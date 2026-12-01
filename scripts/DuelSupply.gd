extends Area2D

enum Kind { AMMO, HEALTH, ENERGY, GRENADES, WEAPON }

const COLORS := [Color("#ffd478"), Color("#fa777c"), Color("#8feade"), Color("#b9cf7b"), Color("#c4a1f8")]
const LABELS := ["MUN", "VIDA", "ENERGÍA", "GRAN", "ARMA"]
var kind: Kind
var spent := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = 4
	var circle := CircleShape2D.new()
	circle.radius = 24.0
	var shape := CollisionShape2D.new()
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_collect)
	get_tree().create_timer(14.0, false).timeout.connect(queue_free)


func useful_to(member: Node) -> bool:
	if spent or member.health <= 0:
		return false
	match kind:
		Kind.AMMO: return member.hybrid.reserves[1] < member.hybrid.spec(1).reserve or member.hybrid.reserves[2] < member.hybrid.spec(2).reserve
		Kind.HEALTH: return member.health < member.max_health
		Kind.ENERGY: return member.combat_energy < 0.8
		Kind.GRENADES: return member.grenades == 0
		Kind.WEAPON: return member.duel_weapon_time <= 0.0
	return false


func _collect(body: Node2D) -> void:
	if not body.is_in_group(&"crew") or not get_parent().accepts_supply() or not useful_to(body):
		return
	match kind:
		Kind.AMMO: body.grant_campaign_ammo(6)
		Kind.HEALTH: body.heal_one_heart()
		Kind.ENERGY: body.combat_energy = minf(1.0, body.combat_energy + 0.45)
		Kind.GRENADES: body.grant_grenades(1)
		Kind.WEAPON: body.borrow_duel_weapon(8)
	spent = true
	Sound.play(&"supplies")
	queue_free()


func _draw() -> void:
	var tint: Color = COLORS[kind]
	draw_circle(Vector2.ZERO, 16.0, Color("#252332"))
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 16, tint, 2.0)
	var font := ThemeDB.fallback_font
	var label: String = LABELS[kind]
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(font, Vector2(-width / 2, 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, tint)
