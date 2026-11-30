extends RefCounted

const MATCHES := [Vector2i(0, 1), Vector2i(2, 3)]
var profiles: Array[int] = []
var devices: Array[int] = []
var winners: Array[int] = []
var champion := -1


func configure(new_profiles: Array[int], new_devices: Array[int]) -> void:
	profiles = new_profiles.duplicate()
	devices = new_devices.duplicate()
	winners.clear()
	champion = -1


func pair() -> Vector2i:
	if winners.size() < MATCHES.size():
		return MATCHES[winners.size()]
	return Vector2i(winners[0], winners[1])


func report(winning_slot: int) -> void:
	var participants := pair()
	var winner := participants.x if winning_slot == 0 else participants.y
	if winners.size() < MATCHES.size():
		winners.append(winner)
	else:
		champion = winner


func heading() -> String:
	if champion >= 0:
		return "CAMPEÓN DEL TORNEO"
	if winners.size() < 2:
		return "SEMIFINAL %d" % (winners.size() + 1)
	return "FINAL"
