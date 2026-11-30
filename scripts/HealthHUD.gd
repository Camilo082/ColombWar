extends CanvasLayer

@onready var hearts: Node2D = $Hearts


func set_health(health: int) -> void:
	for index in range(hearts.get_child_count()):
		var heart := hearts.get_child(index) as Polygon2D
		heart.visible = index < health
