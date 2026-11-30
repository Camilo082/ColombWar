extends Area2D

signal collected

const Player = preload("res://scripts/Player.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")
const MissionPickupArt = preload("res://scripts/MissionPickupArt.gd")

enum Kind { MEDAL, MEDKIT, GRENADES }

@export var kind: Kind = Kind.MEDAL

var taken: bool = false

@onready var medal: Node2D = $Medal
@onready var medkit: Node2D = $Medkit


func _ready() -> void:
	medal.visible = kind == Kind.MEDAL
	medkit.visible = kind == Kind.MEDKIT
	$Grenades.visible = kind == Kind.GRENADES
	MissionPickupArt.mount(medal if kind == Kind.MEDAL else (medkit if kind == Kind.MEDKIT else $Grenades), kind, 1.25)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null or player.health <= 0 or taken:
		return
	if kind == Kind.MEDKIT and not player.heal_one_heart():
		return
	if kind == Kind.GRENADES and player.grant_grenades(3) == 0:
		return

	taken = true
	set_deferred("monitoring", false)
	collected.emit()
	Sound.play([&"medal", &"health", &"supplies"][kind])
	var art: Node2D = medkit if kind == Kind.MEDKIT else ($Grenades if kind == Kind.GRENADES else medal)
	var color := Color(1.0, 0.78, 0.37) if kind == Kind.MEDAL else Color(0.66, 1.0, 0.69)
	CombatEffect.burst(get_parent(), global_position, color, 5, 15.0)
	var animation := create_tween().set_parallel()
	animation.tween_property(art, "position:y", art.position.y - 18.0, 0.20)
	animation.tween_property(art, "modulate:a", 0.0, 0.20)
	animation.chain().tween_callback(queue_free)
