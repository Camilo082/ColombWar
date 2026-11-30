extends RefCounted

const Definition := preload("res://scripts/WeaponDefinition.gd")
const BASE_COUNT := 4
const PISTOL := 7
const SUBFUSIL := 8
const HEAVY := 9
const MARKET_PRIMARY := [PISTOL, SUBFUSIL, 0, 1, 2, HEAVY, 3, 15, 16, 17, 18]
const ENERGY := 10
const ARC := 11
const CRYO := 12
const PLASMA := 13
const TRICOLOR := 14
# El orden conserva los valores guardados por Player.Weapon.
const MARKET_SECONDARY := [4, 5, 6, ENERGY, ARC, CRYO, PLASMA, TRICOLOR]
const PRICES := {0: 25, 1: 35, 2: 45, 3: 70, 4: 35, 5: 45, 6: 55, SUBFUSIL: 30, HEAVY: 65, ENERGY: 70, ARC: 80, CRYO: 90, PLASMA: 100, TRICOLOR: 110, 15: 76, 16: 92, 17: 54, 18: 96}
const REQUIRED_LEVEL := {0: 2, 1: 3, 2: 4, HEAVY: 5, ARC: 4, CRYO: 5, PLASMA: 5, TRICOLOR: 5, 3: 2, SUBFUSIL: 2, 15: 4, 16: 5, 17: 3, 18: 5}
const DETAILS := {
	15: "Tiro de alcance largo y recuperación lenta",
	16: "Pulso concentrado que atraviesa dos objetivos",
	17: "Ráfaga doble de alcance corto",
	18: "Carga de corto alcance y área amplia",

	PLASMA: "Pulso de plasma que atraviesa al primer enemigo",
	TRICOLOR: "Tres rayos en abanico por cartucho",
	ARC: "Descarga con hasta dos saltos entre enemigos",
	CRYO: "Ralentiza a los enemigos durante 2 s",
	ENERGY: "Pulso concentrado · +2 de daño por cartucho",
	SUBFUSIL: "Ráfaga controlada de tres tiros · Alcance medio",
	PISTOL: "Tiro sencillo · Munición ilimitada",
	0: "Tiro preciso · Munición ilimitada",
	1: "Cinco perdigones · Alcance corto",
	2: "Fuego automático rápido · Alcance medio",
	HEAVY: "Fuego automático pesado · +1 de daño por tiro",
	3: "Proyectil explosivo · Cadencia lenta",
	4: "Un proyectil con +1 de daño",
	5: "Tres proyectiles en abanico por cartucho",
	6: "Tiro automático de alta velocidad",
}
# Indices usados por los atlas, HUD, partidas y sincronización LAN.
const ENTRIES: Array[Definition] = [
	preload("res://assets/player/weapons/catalog/rifle.tres"),
	preload("res://assets/player/weapons/catalog/shotgun.tres"),
	preload("res://assets/player/weapons/catalog/machine.tres"),
	preload("res://assets/player/weapons/catalog/launcher.tres"),
	preload("res://assets/player/weapons/catalog/power.tres"),
	preload("res://assets/player/weapons/catalog/triple.tres"),
	preload("res://assets/player/weapons/catalog/rapid.tres"),
	preload("res://assets/player/weapons/catalog/pistol.tres"),
	preload("res://assets/player/weapons/catalog/smg.tres"),
	preload("res://assets/player/weapons/catalog/heavy.tres"),
	preload("res://assets/player/weapons/catalog/energy.tres"),
	preload("res://assets/player/weapons/catalog/arc.tres"),
	preload("res://assets/player/weapons/catalog/cryo.tres"),
	preload("res://assets/player/weapons/catalog/plasma.tres"),
	preload("res://assets/player/weapons/catalog/tricolor.tres"),
	preload("res://assets/player/weapons/catalog/rifle_precision.tres"),
	preload("res://assets/player/weapons/catalog/rifle_energia.tres"),
	preload("res://assets/player/weapons/catalog/subfusil_rojo.tres"),
	preload("res://assets/player/weapons/catalog/lanzador_verde.tres"),
]

static func restore_primary(value: int, fallback: int) -> int:
	if value in MARKET_PRIMARY:
		return value
	return fallback

static func primary_index(id: StringName) -> int:
	for index: int in MARKET_PRIMARY:
		if ENTRIES[index].id == id:
			return index
	return -1


static func secondary_index(id: StringName) -> int:
	for index: int in MARKET_SECONDARY:
		if ENTRIES[index].id == id:
			return index
	return -1

static func uses_compact_grip(index: int) -> bool:
	return index in [PISTOL, SUBFUSIL, 0, 1, 2, HEAVY, ENERGY, ARC, CRYO, PLASMA, TRICOLOR]
