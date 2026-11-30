extends Area2D

signal completed
signal next_requested
signal restart_requested
signal menu_requested

const SideMission = preload("res://scripts/SideMission.gd")
const Player = preload("res://scripts/Player.gd")
const Action := preload("res://scripts/ui/ArcadeButton.gd")
const CampaignRegions = preload("res://scripts/r9_extensos/Regions.gd")

@export var final_stage: bool = false
@export var next_stage_available: bool = false
@export var final_note: String = "Campaña completada"

@onready var overlay: CanvasLayer = $Overlay
@onready var results: Label = $Overlay/Results


func _ready() -> void:
	if not LanSession.playing:
		var shop := Action.new()
		shop.text = "Mercado"
		shop.symbol = Action.Symbol.SHOP
		overlay.add_child(shop)
		shop.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		shop.offset_left = -90
		shop.offset_right = 90
		shop.offset_top = 136
		shop.offset_bottom = 178
		shop.pressed.connect(func() -> void: Campaign.open_market(self))
	if final_stage:
		monitoring = false
		$Pole.hide()
		$Flag.hide()
		$Overlay/Message.text = "¡Victoria!"
		if not next_stage_available:
			$Overlay/NextButton.hide()
			$Overlay/RestartButton.offset_left = -226.0
			$Overlay/RestartButton.offset_right = -12.0
			$Overlay/MenuButton.offset_left = 12.0
			$Overlay/MenuButton.offset_right = 226.0


func _on_body_entered(body: Node2D) -> void:
	if not final_stage and body is Player and body.health > 0:
		finish()


func finish() -> void:
	if not overlay.visible:
		overlay.show()
		for path in ["RestartButton", "NextButton", "MenuButton"]:
			overlay.get_node(path).focus_mode = Control.FOCUS_ALL
		var primary: Button = $Overlay/NextButton if $Overlay/NextButton.visible else $Overlay/MenuButton
		primary.grab_focus()
		var entry := overlay.create_tween().set_parallel()
		for control in overlay.get_children():
			if control is Control:
				control.modulate.a = 0.66
				entry.tween_property(control, "modulate:a", 1.0, 0.16)
		completed.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_next_pressed() -> void:
	next_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()


func show_results(level: int, score: int, enemies_defeated: int) -> void:
	$Overlay/Message.text = "Ruta asegurada"
	results.text = "%s\n%d puntos · %d rivales abatidos" % [CampaignRegions.TITLES[level - 1], score, enemies_defeated]
	if final_stage and not next_stage_available and not final_note.is_empty():
		results.text += "\n" + final_note


func show_statistics(seconds: float, fired: int, hit: int, secondary: bool) -> void:
	var accuracy := roundi(100.0 * hit / fired) if fired > 0 else 0
	var grade := "S" if secondary and accuracy >= 65 else ("A" if secondary or accuracy >= 55 else ("B" if accuracy >= 30 else "C"))
	results.text += "\nTiempo %d:%02d · Precisión %d%% · Rango %s" % [floori(seconds / 60), int(seconds) % 60, accuracy, grade]


func show_objectives(medals: int, mission: SideMission, boss_reward: int, challenge_reward: int) -> void:
	var mission_status := "cumplido" if mission.achieved() else "sin completar"
	results.text += "\nMedallas recogidas %d · %s (%s)" % [medals, mission.title, mission_status]
	var rewards: Array[String] = []
	if medals >= 3:
		rewards.append("Medallas +200")
	if boss_reward > 0:
		rewards.append("Jefe +%d" % boss_reward)
	if challenge_reward > 0:
		rewards.append("Desafío +%d" % challenge_reward)
	results.text += "\nPremios: " + (" · ".join(rewards) if not rewards.is_empty() else "sin bonificaciones")
