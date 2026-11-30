extends RefCounted

const TITLES := ["Plaza del Ocaso", "Los Faroles", "Beneficio Cafetero"]
const REGIONS := ["PLAZA COLONIAL ANDINA", "LADERAS DE ANTIOQUIA", "REINO DEL CAFÉ"]
const BRIEFINGS := [
	"Una pasarela central y dos puestos de cobertura. Domina el centro de la plaza.",
	"Dos terrazas enfrentadas sobre la ciudad. Cambia de altura para controlar los flancos.",
	"Un andén bajo y una pasarela elevada flanquean el patio de carga.",
]


static func configure(street: Node2D, stage: int) -> void:
	var faroles := stage == 1
	var coffee := stage == 2
	var first := street.get_node("Catwalk") as StaticBody2D
	var second := street.get_node("SideWalk") as StaticBody2D
	var collider := first.get_node("CollisionShape2D") as CollisionShape2D
	var shape := collider.shape as RectangleShape2D
	shape.size.x = 208 if coffee else (154 if faroles else 264)
	collider.position.x = shape.size.x * 0.5
	first.position = Vector2(475, 377) if coffee else (Vector2(483, 341) if faroles else Vector2(588, 372))
	second.position = Vector2(765, 303) if coffee else (Vector2(803, 341) if faroles else Vector2(902, 327))
	second.get_node("CollisionShape2D").disabled = false
	street.get_node("LeftObstacle").position.x = 532 if faroles else 338
	street.get_node("RightObstacle").position.x = 850 if faroles else 1044
