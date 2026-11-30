extends Node2D

const WARN := 0.78
const JET := 0.38
const RECOVER := 2.10
const WIDTH := 38.0
const HEIGHT := 57.0

@export var offset := 0.0
var cycle := 0.0
var engaged := false
var spent := false


func _ready() -> void:
	cycle = offset


func _physics_process(delta: float) -> void:
	var crew := get_tree().get_nodes_in_group(&"crew")
	var nearby := crew.any(func(member: Node2D) -> bool:
		return absf(member.global_position.x - global_position.x) < 420.0)
	if not nearby and not engaged:
		return
	engaged = nearby
	if not nearby:
		cycle = offset
		queue_redraw()
		return
	cycle = fposmod(cycle + delta, WARN + JET + RECOVER)
	if cycle < WARN:
		spent = false
	elif cycle < WARN + JET and not spent:
		for member in crew:
			var gap: Vector2 = member.global_position - global_position
			if absf(gap.x) < WIDTH and gap.y + 18.0 > -_jet_height() and gap.y < 0.0:
				member.take_contact_damage()
				spent = true
	queue_redraw()


func _jet_height() -> float:
	return 18.0 + HEIGHT * sin((cycle - WARN) * PI / JET)


func _draw() -> void:
	draw_rect(Rect2(-23, -8, 46, 8), Color("#4f453d"))
	for x in range(-18, 20, 8):
		draw_rect(Rect2(x, -7, 3, 5), Color("#8d7358"))
	if not engaged:
		return
	if cycle < WARN:
		var glow := Color("#ca9557")
		glow.a = 0.30 + 0.66 * cycle / WARN
		draw_rect(Rect2(-WIDTH, -3, WIDTH * 2, 3), glow)
		for x in [-16, 0, 16]:
			draw_rect(Rect2(x, -9.0 - floorf(cycle * 16.0), 3, 7), glow)
	elif cycle < WARN + JET:
		var height := _jet_height()
		for lane in range(9):
			var x := (lane - 4) * 7.0
			var length := height - absf(x) * 0.65
			draw_rect(Rect2(x, -length, 5.0, length), Color(0.73, 0.80, 0.79, 0.36))
			draw_rect(Rect2(x + 1.0, -length + 7.0, 2.0, maxf(length - 13.0, 0.0)), Color("#bbc8bc"))
