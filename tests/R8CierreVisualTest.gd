extends SceneTree
const Resolver = preload("res://scripts/R8CierreVisual.gd")
func _initialize() -> void:
	var resolver = Resolver.new()
	var index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r8_cierre/indice.json"))
	var fails := 0
	var composites := 0
	var alternatives := 0
	for character in index:
		for clip in index[character]:
			if not resolver.resolve(character, clip).is_empty() or not resolver.resolve_equipped(character, clip, "rifle_dorado").is_empty():
				fails += 1
			if not resolver.resolve(character, clip, false, true).is_empty():
				fails += 1
			var selected = resolver.resolve(character, clip, true, true)
			if selected.is_empty() or resolver.sample(selected, 0.0) == null or resolver.sample(selected, 1.0) == null:
				fails += 1
			else:
				composites += 1
			var alt = resolver.resolve(character, clip, false, false, true, true)
			if index[character][clip]["alternativa"] != null:
				if alt.is_empty() or resolver.sample(alt, 0.5) == null:
					fails += 1
				else:
					alternatives += 1
			elif not alt.is_empty():
				fails += 1
	# Un respaldo solo se puede habilitar para el ID explícitamente cotejado.
	resolver._index["duque"]["r_land"]["arma_aprobada"] = "original_r7_prueba"
	if resolver.resolve_equipped("duque", "r_land", "original_r7_prueba").is_empty():
		fails += 1
	if not resolver.resolve_equipped("duque", "r_land", "rifle_dorado").is_empty():
		fails += 1
	if composites != 12 or alternatives != 8:
		fails += 1
	print("R8_CIERRE_VISUAL: ", composites, " compuestos, ", alternatives, " alternativas; FAILS ", fails)
	quit(0 if fails == 0 else 1)
