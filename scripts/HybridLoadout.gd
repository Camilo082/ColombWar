extends RefCounted
# R7: piloto competitivo. IDs del catálogo existente, no modifica guardados.
const HANDS := 0
const PRIMARY := 1
const SECONDARY := 2
const BLADE := 3
const KNIFE := "cuchillo"
# Nombre, alcance adicional, multiplicador de daño, duración y precio.
const BLADES := {
	"cuchillo": ["Cuchillo", 0.0, 1.0, 1.0, 0],
	"hoja_curva": ["Hoja curva", 3.0, 1.05, 0.94, 32],
	"sable": ["Sable", 15.0, 1.05, 1.12, 58],
	"machete_dorado": ["Machete dorado", 12.0, 1.18, 1.16, 74],
	"machete_madera": ["Machete de madera", 11.0, 0.90, 1.05, 28],
	"sable_energia": ["Sable de energía", 17.0, 1.22, 1.24, 105],
	"garrote": ["Garrote", 7.0, 1.16, 1.25, 34],
	"baston": ["Bastón", 19.0, 0.82, 1.14, 38],
	"hacha_madera": ["Hacha de madera", 5.0, 1.10, 1.28, 39],
	"hacha_roja": ["Hacha roja", 8.0, 1.38, 1.38, 67],
	"martillo": ["Martillo", 6.0, 1.55, 1.58, 82],
	"mangual": ["Mangual", 23.0, 1.18, 1.47, 90],
}
const EXTRA := {
	15: {"id": 15, "title": "PRECISIÓN", "capacity": 3, "reserve": 9, "reload": 1.22, "cadence": 0.69, "damage": 1.2, "speed": 890.0, "flight": 0.70, "art": "rifle_precision", "barrel": Vector2(335, 51), "recovery": 0.32, "mobility": 0.88},
	16: {"id": 16, "title": "FUSIL ENERGÍA", "capacity": 4, "reserve": 12, "reload": 1.16, "cadence": 0.53, "damage": 0.65, "speed": 725.0, "flight": 0.64, "art": "rifle_energia", "barrel": Vector2(281, 57), "recovery": 0.28, "pierce": 2, "ink": Color("#8be7ff")},
	17: {"id": 17, "title": "SUBFUSIL ROJO", "capacity": 10, "reserve": 30, "reload": 0.83, "cadence": 0.31, "damage": 0.35, "speed": 670.0, "flight": 0.33, "art": "subfusil_rojo", "barrel": Vector2(232, 38), "recovery": 0.18, "automatic": true, "spread": [-0.07, 0.07], "ink": Color("#ff9e72")},
	18: {"id": 18, "title": "LANZADOR VERDE", "capacity": 1, "reserve": 5, "reload": 1.24, "cadence": 0.95, "damage": 0.9, "speed": 365.0, "flight": 0.50, "art": "lanzador_verde", "barrel": Vector2(271, 44), "recovery": 0.35, "mobility": 0.73, "explosive": 58.0, "ink": Color("#bce48c")},
	3: {"id": 3, "title": "LANZACOHETES", "capacity": 2, "reserve": 6, "reload": 1.28, "cadence": 0.88, "damage": 1.0, "speed": 420.0, "flight": 0.64, "art": "lanzacohetes", "barrel": Vector2(324, 48), "recovery": 0.35, "mobility": 0.75, "explosive": 43.0},
	9: {"id": 9, "title": "ROTATORIA", "capacity": 22, "reserve": 44, "reload": 1.20, "cadence": 0.15, "damage": 0.4, "speed": 650.0, "flight": 0.39, "art": "rotatoria", "barrel": Vector2(334, 55), "recovery": 0.14, "automatic": true, "mobility": 0.82, "ink": Color("#ffd074")},
	2: {"id": 2, "title": "AMETRALLADORA", "capacity": 16, "reserve": 32, "reload": 1.18, "cadence": 0.24, "damage": 0.4, "speed": 760.0, "flight": 0.47, "art": "ametralladora_ligera", "barrel": Vector2(309, 41), "recovery": 0.16, "automatic": true},
	1: {"id": 1, "title": "ESCOPETA", "capacity": 4, "reserve": 12, "reload": 1.05, "cadence": 0.68, "damage": 0.4, "speed": 600.0, "flight": 0.32, "spread": [-0.15, 0.0, 0.15], "art": "escopeta", "barrel": Vector2(323, 24), "recovery": 0.32},
	8: {"id": 8, "title": "SUBFUSIL", "capacity": 12, "reserve": 36, "reload": 0.95, "cadence": 0.17, "damage": 0.4, "speed": 720.0, "flight": 0.39, "spread": [0.0], "art": "subfusil_oliva", "barrel": Vector2(230, 59), "recovery": 0.13},
}
const SIDEARMS := {
	11: {"id": 11, "title": "ARCO", "capacity": 5, "reserve": 15, "reload": 0.91, "cadence": 0.53, "damage": 0.55, "speed": 620.0, "flight": 0.50, "art": "pistola_dorada", "barrel": Vector2(165, 28), "recovery": 0.24, "chain": 2, "ink": Color("#ffe178")},
	13: {"id": 13, "title": "PLASMA", "capacity": 4, "reserve": 12, "reload": 1.05, "cadence": 0.61, "damage": 0.75, "speed": 540.0, "flight": 0.52, "art": "revolver", "barrel": Vector2(211, 30), "recovery": 0.27, "pierce": 1, "plasma": true, "ink": Color("#dd8cff")},
	12: {"id": 12, "title": "CRIO", "capacity": 6, "reserve": 18, "reload": 0.90, "cadence": 0.42, "damage": 0.4, "speed": 530.0, "flight": 0.49, "art": "compacta", "barrel": Vector2(154, 32), "recovery": 0.24, "ink": Color("#b9eaff"), "slow": 2.0},
	10: {"id": 10, "title": "ENERGÍA", "capacity": 5, "reserve": 15, "reload": 0.94, "cadence": 0.49, "damage": 0.8, "speed": 690.0, "flight": 0.55, "art": "pistola_energia", "barrel": Vector2(184, 37), "recovery": 0.24, "ink": Color("#7fe3ff"), "pierce": 1},
	14: {"id": 14, "title": "TRICOLOR", "capacity": 6, "reserve": 18, "reload": 1.08, "cadence": 0.52, "damage": 0.4, "speed": 580.0, "flight": 0.35, "art": "pistola_triple", "barrel": Vector2(198, 32), "recovery": 0.27, "ink": Color("#ffcd65"), "spread": [-0.16, 0.0, 0.16]},
}
const ICONS := {
	15: preload("res://assets/r8_modular/weapons/principales/rifle_precision.png"),
	16: preload("res://assets/r8_modular/weapons/principales/rifle_energia.png"),
	17: preload("res://assets/r8_modular/weapons/principales/subfusil_rojo.png"),
	18: preload("res://assets/r8_modular/weapons/principales/lanzador_verde.png"),
	11: preload("res://assets/r8_modular/weapons/secundarias/pistola_dorada.png"),
	13: preload("res://assets/r8_modular/weapons/secundarias/revolver.png"),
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
	PRIMARY: {"id": 0, "title": "RIFLE", "capacity": 6, "reserve": 18, "reload": 0.85, "cadence": 0.38, "damage": 0.6, "speed": 680.0, "flight": 0.55},
	SECONDARY: {"id": 7, "title": "PISTOLA", "capacity": 8, "reserve": 24, "reload": 0.70, "cadence": 0.29, "damage": 0.4, "speed": 560.0, "flight": 0.39},
}
const ACTIVE_FIREARMS := [0, 1, 2, 7, 8, 13, 15, 18]
const CAMPAIGN_AMMO := {
	0: Vector2i(30, 180), 1: Vector2i(8, 64), 2: Vector2i(60, 240),
	7: Vector2i(15, 120), 8: Vector2i(35, 210), 13: Vector2i(6, 60),
	15: Vector2i(5, 40), 18: Vector2i(4, 20),
}
const CAMPAIGN_IMPACT := {0: 1.35, 1: 1.26, 2: 1.32, 7: 1.35, 8: 1.34, 13: 1.38, 15: 1.19}
const ACTIVE_TITLES := {0: "FUSIL DE ASALTO", 13: "REVÓLVER", 15: "RIFLE DE PRECISIÓN", 18: "LANZADOR"}
const VERSUS_BALANCE := {
	0: {"capacity": 18, "reserve": 54, "damage": 0.57, "cadence": 0.35},
	1: {"capacity": 6, "reserve": 24, "damage": 0.42, "flight": 0.31, "falloff_start": 86.0, "recovery": 0.38},
	2: {"capacity": 36, "reserve": 108, "damage": 0.34, "recovery": 0.20, "mobility": 0.84},
	7: {"capacity": 12, "reserve": 36},
	8: {"capacity": 24, "reserve": 72, "damage": 0.29, "cadence": 0.14, "flight": 0.29, "automatic": true},
	13: {"capacity": 5, "reserve": 24, "damage": 0.83, "recovery": 0.30},
	15: {"capacity": 4, "reserve": 16, "damage": 1.30, "recovery": 0.43},
	18: {"capacity": 2, "reserve": 8, "recovery": 0.46},
}
static var campaign_specs: Dictionary = {}
static var versus_specs: Dictionary = {}
var campaign_ammo := false
var melee_only := false
var blade := KNIFE
var principal := 0
var secondary := 7
var mode: int = HANDS
var magazines: Array[int] = [0, 0, 0]
var reserves: Array[int] = [0, 0, 0]
var reload_left := 0.0
var cooldown := 0.0

func _init() -> void:
	reset_after_respawn(true)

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

static func catalog_spec(index: int, campaign := false) -> Dictionary:
	var base: Dictionary = EXTRA.get(index, SIDEARMS.get(index, DATA.get(slot_for_catalog(index), {})))
	if not ACTIVE_FIREARMS.has(index):
		return base
	var cache := campaign_specs if campaign else versus_specs
	if not cache.has(index):
		var adjusted := base.duplicate()
		adjusted["title"] = ACTIVE_TITLES.get(index, base.title)
		if campaign:
			var counts: Vector2i = CAMPAIGN_AMMO[index]
			adjusted["capacity"] = counts.x
			adjusted["reserve"] = counts.y
			adjusted["light_target_bonus"] = CAMPAIGN_IMPACT.get(index, 1.0)
		elif VERSUS_BALANCE.has(index):
			adjusted.merge(VERSUS_BALANCE[index], true)
		cache[index] = adjusted
	return cache[index]

func spec(slot: int) -> Dictionary:
	return catalog_spec(principal if slot == PRIMARY else secondary, campaign_ammo)

func set_campaign(enabled: bool) -> void:
	if enabled != campaign_ammo:
		campaign_ammo = enabled
		reset_after_respawn(true)

func set_blade(id: String) -> void:
	blade = id if BLADES.has(id) else KNIFE

func blade_spec() -> Array:
	return BLADES[blade]

func armed() -> bool:
	return mode in [PRIMARY, SECONDARY]

func cycle() -> void:
	if reload_left > 0.0:
		return
	mode = (BLADE if mode == HANDS else HANDS) if melee_only else (mode + 1) % 4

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

func reset_after_respawn(refill: bool) -> void:
	cancel_reload()
	cooldown = 0.0
	if refill:
		for slot in [PRIMARY, SECONDARY]:
			magazines[slot] = int(spec(slot).capacity)
			reserves[slot] = int(spec(slot).reserve)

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
		return str(blade_spec()[0]).to_upper()
	if not armed():
		return "PUÑOS"
	return "%s %d/%d%s" % [spec(mode)["title"], magazines[mode], reserves[mode], " REC." if reload_left > 0.0 else ""]

func snapshot() -> Array:
	return [mode, magazines.duplicate(), reserves.duplicate(), reload_left, cooldown, principal, secondary, blade]

func restore(packet: Array) -> void:
	if packet.size() not in [5, 6, 7, 8] or not packet[1] is Array or not packet[2] is Array or packet[1].size() != 3 or packet[2].size() != 3:
		return
	if packet.size() >= 6:
		set_principal(int(packet[5]))
	if packet.size() >= 7:
		set_secondary(int(packet[6]))
	if packet.size() >= 8:
		set_blade(str(packet[7]))
	mode = clampi(int(packet[0]), HANDS, BLADE)
	for slot in [PRIMARY, SECONDARY]:
		magazines[slot] = clampi(int(packet[1][slot]), 0, int(spec(slot)["capacity"]))
		reserves[slot] = clampi(int(packet[2][slot]), 0, int(spec(slot)["reserve"]))
	reload_left = clampf(float(packet[3]), 0.0, 1.28)
	cooldown = clampf(float(packet[4]), 0.0, 1.0)
