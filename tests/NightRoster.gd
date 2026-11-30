extends Node

const ROSTER := preload("res://scripts/Roster.gd")

func _ready() -> void:
	if ROSTER.PROFILES.size() != 5 or ROSTER.profile(3).title != "Abelardo":
		push_error("El elenco debe tener cinco perfiles y el ID retirado debe cargar a Abelardo")
		get_tree().quit(1)
		return
	if ROSTER.profile(4).title != "Duque" or ROSTER.profile(5).title != "Cepeda":
		push_error("Faltan los dos perfiles jugables")
		get_tree().quit(1)
		return
	for slot in [4, 5]:
		var profile = ROSTER.profile(slot)
		assert(ROSTER.valid_frames(profile.frames))
		assert(profile.frames.get_animation_names().size() == 18)
		assert(ROSTER.portrait(slot).get_width() >= 80)
	print("FIGURAS 0")
	get_tree().quit()



