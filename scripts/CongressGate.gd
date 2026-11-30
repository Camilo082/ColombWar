extends Node2D

@export var sentries: PackedStringArray
@export var plaque: String

@onready var stage := get_parent()
@onready var grille: Sprite2D = $Grille
@onready var barrier: CollisionShape2D = $Barrier/CollisionShape2D
@onready var caption: Label = $Caption


func _ready() -> void:
	grille.region_rect = Rect2(Vector2.ZERO, grille.texture.get_size())
	grille.scale = Vector2.ONE * 444.0 / grille.texture.get_height()
	grille.position.x = -grille.texture.get_width() * grille.scale.x * 0.5


func _process(_delta: float) -> void:
	var remaining := 0
	for sentry_name in sentries:
		if stage.has_node(NodePath(sentry_name)):
			remaining += 1
	if remaining == 0:
		set_process(false)
		caption.hide()
		var slide := create_tween()
		slide.tween_method(_raise_grille, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
		slide.tween_callback(queue_free)
		return

	caption.visible = stage.crew.any(func(member: Node2D) -> bool:
		return absf(member.global_position.x - global_position.x) < 190.0)
	if caption.visible:
		caption.text = "%s · %d" % [plaque, remaining]


func _raise_grille(progress: float) -> void:
	var height := float(grille.texture.get_height())
	var raised := floorf(height * progress)
	grille.region_rect.position.y = raised
	grille.region_rect.size.y = height - raised
	if progress >= 1.0:
		barrier.set_deferred("disabled", true)
