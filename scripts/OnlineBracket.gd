extends RefCounted

var rounds: Array = []
var titles: PackedStringArray = []
var names: Dictionary = {}
var absent: Dictionary = {}
var champion := 0


func configure(players: Dictionary) -> void:
	var ids := players.keys()
	ids.sort()
	var seeds := [0, 1]
	if ids.size() > 4:
		seeds = [0, 7, 3, 4, 1, 6, 2, 5]
	elif ids.size() == 4:
		seeds = [0, 1, 2, 3]
	elif ids.size() > 2:
		seeds = [0, 3, 1, 2]
	titles = ["FINAL"]
	if seeds.size() >= 4:
		titles.insert(0, "SEMIFINALES")
	if seeds.size() == 8:
		titles.insert(0, "CUARTOS DE FINAL")
	for id in ids:
		names[id] = players[id][2]
	var first := []
	for seed in seeds:
		first.append(ids[seed] if seed < ids.size() else 0)
	rounds = [first]


func next_pair() -> Vector2i:
	while not rounds.is_empty():
		var round_slots: Array = rounds.back()
		var winners := []
		for index in range(0, round_slots.size(), 2):
			var a: int = round_slots[index]
			var b: int = round_slots[index + 1]
			var pair := Vector2i(a, b)
			if decisions.has(pair):
				winners.append(decisions[pair])
			elif not absent.has(a) and not absent.has(b) and a != 0 and b != 0:
				return pair
			else:
				winners.append(a if a != 0 and not absent.has(a) else b if not absent.has(b) else 0)
		if winners.size() == 1:
			champion = winners[0]
			return Vector2i.ZERO
		rounds.append(winners)
	return Vector2i.ZERO


var decisions: Dictionary = {}


func report(pair: Vector2i, winner: int) -> void:
	decisions[pair] = winner


func board() -> String:
	var lines := PackedStringArray()
	for round_index in rounds.size():
		var slots: Array = rounds[round_index]
		var matches := PackedStringArray()
		for index in range(0, slots.size(), 2):
			var pair := Vector2i(slots[index], slots[index + 1])
			var a: String = names.get(pair.x, "Pase")
			var b: String = names.get(pair.y, "Pase")
			var winner: int = decisions.get(pair, 0)
			var result: String = " → " + str(names[winner]) if winner != 0 else ""
			matches.append("%s vs. %s%s" % [a, b, result])
		lines.append("%s · %s" % [titles[round_index], "  |  ".join(matches)])
	if champion != 0:
		lines.append("CAMPEÓN · %s" % names[champion])
	return "\n".join(lines)
