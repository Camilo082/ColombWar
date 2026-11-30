extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var renderer := preload("res://scripts/R8ModularArt.gd").new()
	root.add_child(renderer)
	var data := renderer.catalog
	var failures := 0
	var candidates := 0
	var pending := 0
	var draws := 0
	var recovered_draws := 0
	for weapon in data.weapons.values():
		if not ResourceLoader.exists("res://" + str(weapon.texture)):
			failures += 1
	for fighter in data.characters:
		var clips: Dictionary = data.characters[fighter].clips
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
	if data.weapons.size() != 38 or candidates != 156 or pending != 29:
		failures += 1
	print("Composiciones con poses recuperadas ", recovered_draws)
	if recovered_draws == 0:
		failures += 1
	print("R8_RECURSOS_FAILS ",failures)
	quit(int(failures > 0))
