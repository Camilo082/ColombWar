extends RefCounted

const TITLES := ["Normal", "Difícil", "Arcade extremo"]
const SUMMARIES := [
	"El ritmo original de la campaña, con las pausas y los patrones de cada región.",
	"Patrullas más rápidas y pausas más breves. Los jefes añaden un ataque en su fase final.",
	"Los jefes enlazan ataques desde la segunda fase. Cada golpe conserva su aviso.",
]
const REGIONS := [
	"Congreso · tiradores guardan distancia.",
	"Estación · embestidas más largas.",
	"Faroles · drones estabilizan la puntería.",
	"Túnel · avisos más espaciados.",
	"Caribe · pausas más breves.",
	"Café · los mecanismos protegen la transmisión.",
	"Llano · las descargas encadenadas se anuncian por separado.",
]

const WARNING := [0.90, 0.96, 0.92, 1.0, 0.95, 0.97, 0.96]
const RECOVERY := [0.92, 0.91, 0.88, 0.96, 0.85, 0.90, 0.87]
const SPACING := [0.19, 0.21, 0.20, 0.33, 0.24, 0.26, 0.26]


static func profile(level: int, tier: int) -> Dictionary:
	if tier == 0 or level < 1 or level > WARNING.size():
		return {"warning_scale": 1.0, "recovery_scale": 1.0, "attack_spacing": 0.15}
	var weight := 0.55 if tier == 1 else 1.0
	return {"warning_scale": lerpf(1.0, WARNING[level - 1], weight),
		"recovery_scale": lerpf(1.0, RECOVERY[level - 1], weight),
		"attack_spacing": lerpf(0.15, SPACING[level - 1], weight)}
