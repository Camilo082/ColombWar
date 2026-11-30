extends SceneTree
const Loadout := preload("res://scripts/HybridLoadout.gd")
const Art := preload("res://scripts/DuelMasterArt.gd")
var fails := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	fails += int(not ok)
func run() -> void:
	var kit := Loadout.new()
	check(not kit.armed() and not kit.spend(), "Sin disparos desarmado")
	kit.cycle()
	check(kit.mode == Loadout.PRIMARY and kit.spend(), "Rifle equipado")
	check(kit.magazines[1] == 5 and not kit.spend(), "Consumo y cadencia")
	kit.tick(1.0)
	check(kit.start_reload(), "Recarga rifle")
	kit.cycle()
	check(kit.mode == Loadout.PRIMARY, "No cambia durante recarga")
	kit.tick(1.0)
	check(kit.magazines[1] == 6 and kit.reserves[1] == 17, "Conservacion municion")
	kit.cycle()
	check(kit.mode == Loadout.SECONDARY and kit.spend() and kit.magazines[2] == 7, "Pistola independiente")
	check(kit.start_reload(), "Recarga pistola")
	kit.cancel_reload()
	check(kit.magazines[2] == 7 and kit.reserves[2] == 24, "Interrumpir no duplica municion")
	var copy := Loadout.new()
	copy.restore(kit.snapshot())
	check(copy.snapshot() == kit.snapshot(), "Estado de red")
	kit.cycle()
	check(kit.mode == Loadout.BLADE and not kit.spend(), "Cuchillo sin proyectil")
	kit.cycle()
	check(kit.mode == Loadout.HANDS, "Vuelve a puños")
	for id in [0, 1, 2, 4, 5]:
		var frames := Art.frames_for(id)
		for clip in [&"idle", &"light_1", &"r_idle", &"r_run", &"r_shoot", &"r_air_shoot", &"r_reload", &"p_idle", &"p_shoot", &"p_reload", &"knife_1", &"knife_2", &"knife_3", &"knife_heavy"]:
			check(frames.has_animation(clip), "%d: %s" % [id, clip])
			if frames.has_animation(clip):
				for i in range(frames.get_frame_count(clip)):
					check(frames.get_frame_texture(clip, i).get_size() == Vector2(256, 256), "Celda %s" % clip)
	print("HIBRIDO_R7_FAILS ", fails)
	quit(int(fails > 0))
