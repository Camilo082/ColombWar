extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var stage := preload("res://scenes/Main.tscn").instantiate()
	add_child(stage)
	var hero = stage.player
	hero.global_position = Vector2(4710, 191)
	hero.controls.remote = true
	for tick in 30:
		await get_tree().physics_frame
	assert(hero.is_on_floor())
	var balcony: float = hero.position.y
	hero.controls.receive(0.0, 1.0, 1, 1)
	for tick in 13:
		await get_tree().physics_frame
	assert(hero.position.y > balcony + 20 and not hero.is_on_floor())
	print("RESERVA_DESCENSO 0")
	get_tree().quit()
