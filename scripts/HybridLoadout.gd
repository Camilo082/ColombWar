extends RefCounted
# R7: piloto competitivo. IDs del catálogo existente, no modifica guardados.
const HANDS := 0
const PRIMARY := 1
const SECONDARY := 2
const BLADE := 3
const ICONS := {
	0: preload("res://assets/r8_modular/weapons/principales/rifle_dorado.png"),
	7: preload("res://assets/r8_modular/weapons/secundarias/pistola.png"),
}
const DATA := {
	PRIMARY: {"id": 0, "title": "RIFLE", "capacity": 6, "reserve": 18, "reload": 0.85, "cadence": 0.38, "damage": 0.6},
	SECONDARY: {"id": 7, "title": "PISTOLA", "capacity": 8, "reserve": 24, "reload": 0.70, "cadence": 0.29, "damage": 0.4},
}
var mode: int = HANDS
var magazines: Array[int] = [0, 6, 8]
var reserves: Array[int] = [0, 18, 24]
var reload_left := 0.0
var cooldown := 0.0

static func slot_for_catalog(index: int) -> int:
	for slot: int in DATA:
		if DATA[slot].id == index:
			return slot
	return HANDS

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
	cooldown = float(DATA[mode]["cadence"])
	return true

func start_reload() -> bool:
	if not armed() or reload_left > 0.0 or reserves[mode] <= 0 or magazines[mode] >= int(DATA[mode]["capacity"]):
		return false
	reload_left = float(DATA[mode]["reload"])
	return true

func cancel_reload() -> void:
	reload_left = 0.0

func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if reload_left <= 0.0:
		return
	reload_left = maxf(0.0, reload_left - delta)
	if reload_left <= 0.0 and armed():
		var amount := mini(reserves[mode], int(DATA[mode]["capacity"]) - magazines[mode])
		magazines[mode] += amount
		reserves[mode] -= amount

func status() -> String:
	if mode == BLADE:
		return "CUCHILLO"
	if not armed():
		return "PUÑOS"
	return "%s %d/%d%s" % [DATA[mode]["title"], magazines[mode], reserves[mode], " REC." if reload_left > 0.0 else ""]

func snapshot() -> Array:
	return [mode, magazines.duplicate(), reserves.duplicate(), reload_left, cooldown]

func restore(packet: Array) -> void:
	if packet.size() != 5 or not packet[1] is Array or not packet[2] is Array or packet[1].size() != 3 or packet[2].size() != 3:
		return
	mode = clampi(int(packet[0]), HANDS, BLADE)
	for slot in [PRIMARY, SECONDARY]:
		magazines[slot] = clampi(int(packet[1][slot]), 0, int(DATA[slot]["capacity"]))
		reserves[slot] = clampi(int(packet[2][slot]), 0, int(DATA[slot]["reserve"]))
	reload_left = clampf(float(packet[3]), 0.0, 1.0)
	cooldown = clampf(float(packet[4]), 0.0, 1.0)
