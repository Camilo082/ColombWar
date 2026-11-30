extends RefCounted
# R7: piloto competitivo. IDs del catálogo existente, no modifica guardados.
const HANDS := 0
const PRIMARY := 1
const SECONDARY := 2
const BLADE := 3
const EXTRA := {
	3: {"id": 3, "title": "LANZACOHETES", "capacity": 2, "reserve": 6, "reload": 1.28, "cadence": 0.88, "damage": 1.0, "speed": 420.0, "flight": 0.64, "art": "lanzacohetes", "barrel": Vector2(324, 48), "recovery": 0.35, "mobility": 0.75, "explosive": 43.0},
	9: {"id": 9, "title": "ROTATORIA", "capacity": 22, "reserve": 44, "reload": 1.20, "cadence": 0.15, "damage": 0.4, "speed": 650.0, "flight": 0.39, "art": "rotatoria", "barrel": Vector2(334, 55), "recovery": 0.14, "automatic": true, "mobility": 0.82, "ink": Color("#ffd074")},
	2: {"id": 2, "title": "AMETRALLADORA", "capacity": 16, "reserve": 32, "reload": 1.18, "cadence": 0.24, "damage": 0.4, "speed": 760.0, "flight": 0.47, "art": "ametralladora_ligera", "barrel": Vector2(309, 41), "recovery": 0.16, "automatic": true},
	1: {"id": 1, "title": "ESCOPETA", "capacity": 4, "reserve": 12, "reload": 1.05, "cadence": 0.68, "damage": 0.4, "speed": 600.0, "flight": 0.32, "spread": [-0.15, 0.0, 0.15], "art": "escopeta", "barrel": Vector2(323, 24), "recovery": 0.32},
	8: {"id": 8, "title": "SUBFUSIL", "capacity": 12, "reserve": 36, "reload": 0.95, "cadence": 0.17, "damage": 0.4, "speed": 720.0, "flight": 0.39, "spread": [0.0], "art": "subfusil_oliva", "barrel": Vector2(230, 59), "recovery": 0.13},
}
const SIDEARMS := {
	12: {"id": 12, "title": "CRIO", "capacity": 6, "reserve": 18, "reload": 0.90, "cadence": 0.42, "damage": 0.4, "speed": 530.0, "flight": 0.49, "art": "compacta", "barrel": Vector2(154, 32), "recovery": 0.24, "ink": Color("#b9eaff"), "slow": 2.0},
	10: {"id": 10, "title": "ENERGÍA", "capacity": 5, "reserve": 15, "reload": 0.94, "cadence": 0.49, "damage": 0.8, "speed": 690.0, "flight": 0.55, "art": "pistola_energia", "barrel": Vector2(184, 37), "recovery": 0.24, "ink": Color("#7fe3ff"), "pierce": 1},
	14: {"id": 14, "title": "TRICOLOR", "capacity": 6, "reserve": 18, "reload": 1.08, "cadence": 0.52, "damage": 0.4, "speed": 580.0, "flight": 0.35, "art": "pistola_triple", "barrel": Vector2(198, 32), "recovery": 0.27, "ink": Color("#ffcd65"), "spread": [-0.16, 0.0, 0.16]},
}
const ICONS := {
	3: preload("res://assets/r8_modular/weapons/principales/lanzacohetes.png"),
	12: preload("res://assets/r8_modular/weapons/secundarias/compacta.png"),
	10: preload("res://assets/r8_modular/weapons/secundarias/pistola_energia.png"),
	14: preload("res://assets/r8_modular/weapons/secundarias/pistola_triple.png"),
	9: preload("res://assets/r8_modular/weapons/principales/rotatoria.png"),
	2: preload("res://assets/r8_modular/weapons/principales/ametralladora_ligera.png"),
	1: preload("res://assets/r8_modular/weapons/principales/escopeta.png"),
	8: preload("res://assets/r8_modular/weapons/principales/subfusil_oliva.png"),
	0: preload("res://assets/r8_modular/weapons/principales/rifle_dorado.png"),
	7: preload("res://assets/r8_modular/weapons/secundarias/pistola.png"),
}
const DATA := {
	PRIMARY: {"id": 0, "title": "RIFLE", "capacity": 6, "reserve": 18, "reload": 0.85, "cadence": 0.38, "damage": 0.6},
	SECONDARY: {"id": 7, "title": "PISTOLA", "capacity": 8, "reserve": 24, "reload": 0.70, "cadence": 0.29, "damage": 0.4},
}
var principal := 0
var secondary := 7
var mode: int = HANDS
var magazines: Array[int] = [0, 6, 8]
var reserves: Array[int] = [0, 18, 24]
var reload_left := 0.0
var cooldown := 0.0

static func slot_for_catalog(index: int) -> int:
	if EXTRA.has(index):
		return PRIMARY
	if SIDEARMS.has(index):
		return SECONDARY
	for slot: int in DATA:
		if DATA[slot].id == index:
			return slot
	return HANDS

func set_principal(index: int) -> void:
	var chosen := index if EXTRA.has(index) else 0
	if principal == chosen:
		return
	principal = chosen
	magazines[PRIMARY] = int(spec(PRIMARY).capacity)
	reserves[PRIMARY] = int(spec(PRIMARY).reserve)
	cancel_reload()
	cooldown = 0.0

func set_secondary(index: int) -> void:
	var chosen := index if SIDEARMS.has(index) else 7
	if secondary == chosen:
		return
	secondary = chosen
	magazines[SECONDARY] = int(spec(SECONDARY).capacity)
	reserves[SECONDARY] = int(spec(SECONDARY).reserve)
	if mode == SECONDARY:
		cancel_reload()

static func catalog_spec(index: int) -> Dictionary:
	return EXTRA.get(index, SIDEARMS.get(index, DATA.get(slot_for_catalog(index), {})))

func spec(slot: int) -> Dictionary:
	return catalog_spec(principal if slot == PRIMARY else secondary)

func armed() -> bool:
	return mode in [PRIMARY, SECONDARY]

func cycle() -> void:
	if reload_left > 0.0:
		return
	mode = (mode + 1) % 4

func can_fire() -> bool:
	return armed() and reload_left <= 0.0 and cooldown <= 0.0 and magazines[mode] > 0

func spend() -> bool:
	if not can_fire():
		return false
	magazines[mode] -= 1
	cooldown = float(spec(mode)["cadence"])
	return true

func start_reload() -> bool:
	if not armed() or reload_left > 0.0 or reserves[mode] <= 0 or magazines[mode] >= int(spec(mode)["capacity"]):
		return false
	reload_left = float(spec(mode)["reload"])
	return true

func cancel_reload() -> void:
	reload_left = 0.0

func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if reload_left <= 0.0:
		return
	reload_left = maxf(0.0, reload_left - delta)
	if reload_left <= 0.0 and armed():
		var amount := mini(reserves[mode], int(spec(mode)["capacity"]) - magazines[mode])
		magazines[mode] += amount
		reserves[mode] -= amount

func status() -> String:
	if mode == BLADE:
		return "CUCHILLO"
	if not armed():
		return "PUÑOS"
	return "%s %d/%d%s" % [spec(mode)["title"], magazines[mode], reserves[mode], " REC." if reload_left > 0.0 else ""]

func snapshot() -> Array:
	return [mode, magazines.duplicate(), reserves.duplicate(), reload_left, cooldown, principal, secondary]

func restore(packet: Array) -> void:
	if packet.size() not in [5, 6, 7] or not packet[1] is Array or not packet[2] is Array or packet[1].size() != 3 or packet[2].size() != 3:
		return
	if packet.size() >= 6:
		set_principal(int(packet[5]))
	if packet.size() >= 7:
		set_secondary(int(packet[6]))
	mode = clampi(int(packet[0]), HANDS, BLADE)
	for slot in [PRIMARY, SECONDARY]:
		magazines[slot] = clampi(int(packet[1][slot]), 0, int(spec(slot)["capacity"]))
		reserves[slot] = clampi(int(packet[2][slot]), 0, int(spec(slot)["reserve"]))
	reload_left = clampf(float(packet[3]), 0.0, 1.28)
	cooldown = clampf(float(packet[4]), 0.0, 1.0)
