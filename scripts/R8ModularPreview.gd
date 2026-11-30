extends Node2D
const Renderer = preload("res://scripts/R8ModularArt.gd")
const CHARACTERS := ["duque", "cepeda", "petro", "uribe", "abelardo"]
const OPTIONS := [["rifle_dorado", "r_walk"], ["escopeta", "r_walk"], ["subfusil_rojo", "r_idle"], ["pistola", "p_idle"], ["pistola_energia", "p_idle"], ["cuchillo", "blanca_idle"], ["sable", "blanca_idle"]]
var actors: Array = []
var selection := 0
var elapsed := 0.0
var face_left := false
var status: Label
func _ready() -> void:
	status = Label.new()
	status.position = Vector2(15, 12)
	add_child(status)
	for i in range(CHARACTERS.size()):
		var actor = Renderer.new()
		add_child(actor)
		actor.position = Vector2(100 + i * 185, 275)
		actor.scale = Vector2(0.75, 0.75)
		actors.append(actor)
		var label := Label.new()
		label.position = Vector2(54 + i * 185, 295)
		label.text = CHARACTERS[i]
		add_child(label)
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_RIGHT:
			selection = (selection + 1) % OPTIONS.size()
		elif event.keycode == KEY_LEFT:
			selection = posmod(selection - 1, OPTIONS.size())
		elif event.keycode == KEY_F:
			face_left = not face_left
func _process(delta: float) -> void:
	elapsed += delta
	var option: Array = OPTIONS[selection]
	var unavailable: PackedStringArray = []
	for i in range(actors.size()):
		var actor = actors[i]
		var c: String = CHARACTERS[i]
		var clip: Dictionary = actor.catalog.get("characters", {}).get(c, {}).get("clips", {}).get(option[1], {})
		var count: int = clip.get("frames", []).size()
		if count == 0:
			continue
		var fps := float(clip.get("fps", 8.0))
		if not actor.show_candidate(c, option[1], int(elapsed * fps) % count, option[0], face_left):
			unavailable.append(c)
	status.text = "R8 - SOLO REVISION | Izquierda/derecha: arma | F: espejo\n%s / %s | Sin clip completo: %s" % [option[0], option[1], ", ".join(unavailable)]
