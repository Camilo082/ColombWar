extends Resource

@export var id: StringName
@export var title: String
@export var texture: Texture2D
@export var shot_cue: StringName
@export_range(0.0, 2.0, 0.001) var cooldown: float
@export var automatic: bool
