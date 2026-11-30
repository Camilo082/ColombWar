extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var renderer := preload("res://scripts/R8ModularArt.gd").new()
	root.add_child(renderer)
	var data := renderer.catalog
	var kit = load("res://scripts/HybridLoadout.gd")
	var approved_guns := {}
	for weapon: Dictionary in kit.EXTRA.values() + kit.SIDEARMS.values():
		approved_guns[weapon.art] = "r_" if weapon.id in kit.EXTRA else "p_"
	approved_guns["rifle_dorado"] = "r_"
	approved_guns["pistola"] = "p_"
	var failures := 0
	var candidates := 0
	var pending := 0
	var checked_guns := 0
	var draws := 0
	var recovered_draws := 0
	for weapon in data.weapons.values():
		if not ResourceLoader.exists("res://" + str(weapon.texture)):
			failures += 1
	for fighter in data.characters:
		var clips: Dictionary = data.characters[fighter].clips
		for weapon: String in approved_guns:
			var prefix: String = approved_guns[weapon]
			var idle_ok := false
			for frame in clips[prefix + "idle"].frames.size():
				idle_ok = renderer.show_candidate(fighter, prefix + "idle", frame, weapon) or idle_ok
			if not idle_ok or not renderer.show_candidate(fighter, prefix + "shoot", 1, weapon):
				print("FAIL agarre de ", weapon, " en ", fighter)
				failures += 1
			else:
				checked_guns += 1
		for blade: String in kit.BLADES:
			if not renderer.show_candidate(fighter, "blanca_idle", 0, blade):
				print("FAIL agarre de ", blade, " en ", fighter)
				failures += 1
		for clip: String in clips:
			var sequence: Dictionary = clips[clip]
			var weapon := "cuchillo" if clip.begins_with("blanca_") else ("rifle_dorado" if clip.begins_with("r_") else "pistola")
			if sequence.status != "candidata_revision":
				pending += 1
				if renderer.show_candidate(fighter,clip,0,weapon):
					failures += 1
				continue
			candidates += 1
			for i in range(sequence.frames.size()):
				for left in [false,true]:
					var frame: Dictionary = data.characters[fighter].frames.get(sequence.frames[i], {})
					var recovered: bool = str(frame.get("status", "")).begins_with("recuperado_atlas")
					if renderer.show_candidate(fighter,clip,i,weapon,left):
						draws += 1
						recovered_draws += int(recovered)
					else:
						print("Falta anclaje compatible ",fighter," ",clip," ",i)
						failures += int(recovered)
	print("Texturas ",data.weapons.size()," clips candidatos ",candidates," incompletos ",pending," composiciones aceptadas ",draws)
	if data.weapons.size() != 38 or candidates != 178 or pending != 12:
		failures += 1
	print("Composiciones con poses recuperadas ", recovered_draws)
	if recovered_draws == 0:
		failures += 1
	print("Armas de fuego verificadas por personaje ", checked_guns)
	print("R8_RECURSOS_FAILS ",failures)
	quit(int(failures > 0))
