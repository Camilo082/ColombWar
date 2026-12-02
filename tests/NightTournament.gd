extends Node

func _ready() -> void:
	var bracket = load("res://scripts/LocalTournament.gd").new()
	var fighters: Array[int] = [0, 4, 5, 2]
	var devices: Array[int] = [-1, -2, -1, -2]
	bracket.configure(fighters, devices)
	assert(bracket.pair() == Vector2i(0, 1))
	bracket.report(1)
	assert(bracket.pair() == Vector2i(2, 3))
	bracket.report(0)
	assert(bracket.pair() == Vector2i(1, 2))
	bracket.report(1)
	assert(bracket.champion == 2)
	for count in range(2, 9):
		var online = preload("res://scripts/OnlineBracket.gd").new()
		var participants := {}
		for id in range(1, count + 1):
			participants[id] = [0, true, "J%d" % id]
		online.configure(participants)
		var played := 0
		var pair: Vector2i = online.next_pair()
		while pair != Vector2i.ZERO and played < count:
			online.report(pair, pair.x)
			played += 1
			pair = online.next_pair()
		assert(played == count - 1 and online.champion == 1)
		assert(online.board().contains("CAMPEÓN · J1"))
	print("TORNEO 0")
	get_tree().quit()
