extends RefCounted

enum Event { ENEMY, PROP, LIFE_LOST }

const DEFINITIONS := {
	1: [Event.ENEMY, "Enemigos", 3, 1000],
	2: [Event.LIFE_LOST, "Sin perder vidas", 1, 1000],
	3: [Event.PROP, "Objetos rotos", 3, 1000],
	4: [Event.PROP, "Objetos rotos", 2, 1000],
	5: [Event.PROP, "Puestos liberados", 3, 1000],
	6: [Event.PROP, "Alijos de la finca", 3, 1000],
	7: [Event.PROP, "Alijos del hato", 3, 1000],
}

var event: Event
var title: String
var target: int
var reward: int
var progress := 0


func _init(level: int, restored: int, life_lost: bool) -> void:
	var definition: Array = DEFINITIONS[level]
	event = definition[0]
	title = definition[1]
	target = definition[2]
	reward = definition[3]
	progress = clampi(restored, 0, target)
	if event == Event.LIFE_LOST and life_lost:
		progress = target


func record(action: Event) -> void:
	if event == action:
		progress = mini(progress + 1, target)


func achieved() -> bool:
	return progress == 0 if event == Event.LIFE_LOST else progress >= target


func status() -> String:
	if event == Event.LIFE_LOST:
		return "Sin perder vidas · " + ("En curso" if achieved() else "Fallida")
	return "%s %d/%d%s" % [title, progress, target, " ✓" if achieved() else ""]
