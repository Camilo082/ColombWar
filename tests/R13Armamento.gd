extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var kit := load("res://scripts/HybridLoadout.gd")
	if not kit.new().has_method("set_campaign"):
		print("FAIL perfiles de munición")
		quit(1)
		return
	var loadout = kit.new()
	loadout.set_campaign(true)
	var failures := 0
	for id in [0, 1, 2, 7, 8, 13, 15, 18]:
		var campaign: Dictionary = kit.catalog_spec(id, true)
		var versus: Dictionary = kit.catalog_spec(id)
		failures += int(campaign.capacity <= versus.capacity or campaign.reserve <= versus.reserve)
		failures += int(not kit.ACTIVE_FIREARMS.has(id))
	failures += int(kit.ACTIVE_FIREARMS.has(14) or kit.catalog_spec(14).is_empty())
	loadout.set_secondary(14)
	loadout.restore([2, [0, 3, 2], [0, 7, 4], 0, 0, 0, 14, "sable"])
	failures += int(loadout.secondary != 14 or loadout.magazines[2] != 2 or loadout.reserves[2] != 4 or loadout.blade != "sable")
	loadout.set_secondary(7)
	loadout.mode = 2
	loadout.magazines[2] = 0
	loadout.reserves[2] = 20
	failures += int(not loadout.start_reload())
	loadout.tick(5.0)
	failures += int(loadout.magazines[2] != 15 or loadout.reserves[2] != 5)
	print("R13_ARMAMENTO_FAILS ", failures)
	quit(int(failures != 0))