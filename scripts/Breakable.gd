extends StaticBody2D

signal broken

const CombatArea = preload("res://scripts/CombatArea.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")

@export var explosive := false
var broken_once := false
var impact_flash: Tween
@export var hit_points: int = 2
@export var drop_scene: PackedScene
@export var pickup_kind: int = 0


func take_projectile_hit(damage: int) -> void:
	if damage <= 0 or broken_once or is_queued_for_deletion():
		return
	hit_points -= damage
	CombatEffect.burst(get_parent(), global_position, Color("#eeb77d"), 3, 12.0)
	if hit_points > 0:
		if impact_flash != null:
			impact_flash.kill()
		modulate = Color(1.45, 1.26, 1.06)
		impact_flash = create_tween()
		impact_flash.tween_property(self, "modulate", Color.WHITE, 0.16)
		return

	broken_once = true
	_finish_break.call_deferred()


func _finish_break() -> void:
	if explosive:
		CombatArea.damage(get_world_2d().direct_space_state, global_position, 92.0, 3, [get_rid()])
		CombatEffect.explosion(get_parent(), global_position, 92.0)
	else:
		CombatEffect.burst(get_parent(), global_position, Color(0.88, 0.67, 0.40), 8, 30.0)
	broken.emit()
	restore_drop()
	queue_free()


func restore_drop() -> void:
	if drop_scene == null:
		return
	var stage := get_parent()
	var drop_name := "%sDrop" % name
	if stage.removed_objects.has(drop_name) or stage.has_node(NodePath(drop_name)):
		return
	var drop := drop_scene.instantiate() as Area2D
	drop.name = drop_name
	if drop.get("kind") != null:
		drop.set("kind", pickup_kind)
	drop.position = position
	stage.add_child(drop)
	stage.register_pickup(drop)
