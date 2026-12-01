extends "res://scripts/TrapicheMecanico.gd"

const FRAME := Color("#353738")
const IRON := Color("#5b625d")
const RUST := Color("#855f4e")
const GILT := Color("#b69769")

var raised := 0.0
var wheel_phase := 0.0


func _miniboss_slug() -> String:
	return "" if summit else "coloso"


func _boss_name() -> String:
	return "Custodio del Pozo" if summit else "El Coloso del Llano"


func _process(delta: float) -> void:
	wheel_phase = fposmod(wheel_phase + delta * 2.3, TAU)
	raised = move_toward(raised, float(not dying and attack in [Attack.WARNING, Attack.FIRING, Attack.TRANSITION]),
		delta * 3.8)
	super(delta)


func _pattern() -> Array[int]:
	if phase == 1:
		return [Strike.RUPTURE] if use_burst else [Strike.BOLT]
	if summit:
		return [Strike.LOB, Strike.RUPTURE] if use_burst else [Strike.HIGH, Strike.BOLT]
	return [Strike.RUPTURE, Strike.HIGH] if use_burst else [Strike.BOLT]


func _on_warning(strike: int) -> void:
	super(strike)
	if strike == Strike.RUPTURE:
		boss_label.text = "Caída de la pluma · sal de la franja"


func _draw() -> void:
	if attack == Attack.WARNING and not strikes.is_empty() and strikes[0] == Strike.RUPTURE:
		var mark := Rect2(target_x - global_position.x - RANGE, 40, RANGE * 2, 5)
		draw_rect(mark, CORE)
		for tooth in range(1, 9):
			draw_rect(Rect2(mark.position + Vector2(tooth * 12, -4), Vector2(3, 4)), GILT)
	if visual_frames != null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(aim, 1))
	_plate(Rect2(-72, 18, 144, 28), FRAME)
	_plate(Rect2(-69, 21, 138, 21), IRON.darkened(0.32))
	for wheel in range(-54, 60, 18):
		draw_circle(Vector2(wheel, 32), 8, Color(FRAME, fade))
		draw_circle(Vector2(wheel, 32), 5, Color(IRON, fade))
		var spoke := Vector2.from_angle(wheel_phase) * 4
		draw_line(Vector2(wheel, 32) - spoke, Vector2(wheel, 32) + spoke, Color(GILT, fade), 1)
	_plate(Rect2(-63, -21, 125, 40), FRAME)
	_plate(Rect2(-60, -18, 118, 28), RUST.lightened(spark * 0.4))
	_plate(Rect2(-55, -17, 105, 3), IRON.lightened(0.44))
	_plate(Rect2(-49, -49, 36, 32), FRAME)
	_plate(Rect2(-43, -43, 22, 16), Color("#627775"))
	_plate(Rect2(-43, -43, 19, 2), GILT.darkened(0.25))
	for anchor in [-46, -29, 35, 49]:
		_plate(Rect2(anchor, 3, 3, 3), GILT)
	var hinge := Vector2(15, -16)
	var elbow := Vector2(38, -33 - raised * 35)
	var head := Vector2(71, -22 - raised * 37)
	if summit:
		head = Vector2(56, -40 - raised * 47)
		draw_line(Vector2(-57, -20), Vector2(-52, -72), Color(FRAME, fade), 9)
		_plate(Rect2(-62, -74, 21, 5), IRON)
	draw_polyline(PackedVector2Array([hinge, elbow, head]), Color(FRAME, fade), 15)
	draw_polyline(PackedVector2Array([hinge, elbow, head]), Color(IRON, fade), 8)
	var claw := head + Vector2(9, 15)
	draw_line(head, claw, Color(FRAME, fade), 10)
	_plate(Rect2(claw - Vector2(9, 0), Vector2(18, 6)), RUST)
	for edge in [-7, 4]:
		_plate(Rect2(claw + Vector2(edge, 5), Vector2(3, 7)), GILT)
	if shutters > 0.0:
		_plate(Rect2(-17, -13, 39, 26), FRAME)
		draw_rect(Rect2(-12, -8, 29, 16), Color(CORE, fade * shutters))
		for grille in 4:
			_plate(Rect2(-10 + grille * 7, -7, 3, 14), FRAME)
	draw_set_transform(Vector2.ZERO)


func _plate(rect: Rect2, tint: Color) -> void:
	draw_rect(rect, Color(tint, fade))
