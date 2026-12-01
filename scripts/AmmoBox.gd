extends Area2D

signal ammo_collected(rounds: int)

const Player = preload("res://scripts/Player.gd")
const CombatEffect = preload("res://scripts/CombatEffect.gd")
const MissionPickupArt = preload("res://scripts/MissionPickupArt.gd")
@export_range(1, 20) var rounds: int = 10
@export_enum("Potente:1", "Triple:2", "Rápida:3") var weapon: int = Player.Weapon.POWER
@export var refill_campaign_loadout := false

var collected: bool = false


func _ready() -> void:
	$Case.hide()
	MissionPickupArt.mount(self, 3, 1.85)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null or player.health <= 0 or collected:
		return

	var uses_reserves := player.campaign_hybrid or (refill_campaign_loadout and player.hybrid_combat())
	var added := player.grant_campaign_ammo(rounds) if uses_reserves else player.grant_special_ammo(rounds, weapon)
	if added == 0:
		return

	collected = true
	set_deferred("monitoring", false)
	ammo_collected.emit(added)
	Sound.play(&"supplies")

	modulate = Color(1.55, 1.55, 1.55)
	CombatEffect.burst(get_parent(), global_position, Color(0.58, 1.0, 0.78), 5, 16.0)
	var pickup_animation := create_tween()
	pickup_animation.tween_interval(0.08)
	pickup_animation.tween_property(self, "modulate:a", 0.0, 0.20)
	pickup_animation.tween_callback(queue_free)
