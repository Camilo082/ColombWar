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
	print("TORNEO 0")
	get_tree().quit()
