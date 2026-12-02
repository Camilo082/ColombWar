extends RefCounted

const Bracket := preload("res://scripts/OnlineBracket.gd")
var profiles: Array[int] = []
var devices: Array[int] = []
var champion := -1
var bracket := Bracket.new()
var current := Vector2i.ZERO


func configure(new_profiles: Array[int], new_devices: Array[int], aliases: Array[String] = []) -> void:
	profiles = new_profiles.duplicate()
	devices = new_devices.duplicate()
	champion = -1
	bracket = Bracket.new()
	var participants := {}
	for slot in profiles.size():
		participants[slot + 1] = [profiles[slot], true, aliases[slot] if slot < aliases.size() else "J%d" % (slot + 1)]
	bracket.configure(participants)
	current = bracket.next_pair()


func pair() -> Vector2i:
	return current - Vector2i.ONE


func report(winning_slot: int) -> void:
	if current != Vector2i.ZERO and winning_slot in [0, 1]:
		bracket.report(current, current[winning_slot])
		current = bracket.next_pair()
		if current == Vector2i.ZERO:
			champion = bracket.champion - 1


func heading() -> String:
	if champion >= 0:
		return "CAMPEÓN · %s" % bracket.names[champion + 1]
	return bracket.titles[bracket.rounds.size() - 1]
