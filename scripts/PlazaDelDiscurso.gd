extends Node2D

const STONE := preload("res://assets/levels/caribe/stone.png")
const BALCONY := preload("res://assets/levels/caribe/balcony.png")
const FLAG := preload("res://assets/levels/congreso_art/pieces/flag.png")
const BACKDROP := preload("res://assets/levels/caribe/plaza_discurso.png")

var entered := false
var combat_ready := false
var skippable := false
var intro_left := 0.0
var clock := 0.0
var dusk := 0.0
var blackout := 0.0
var card: Label
var curtain: ColorRect
var overlay: CanvasLayer
var stage: Node2D
var reveal_at := 1.3

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage = get_parent()
	for shelf in [$BalconIzquierdo,$BalconDerecho]:
		var visual := Sprite2D.new()
		visual.texture = BALCONY
		visual.centered = false
		visual.position = Vector2(-74,-8)
		visual.scale = Vector2(148,64)/BALCONY.get_size()
		shelf.add_child(visual)

func _process(delta: float) -> void:
	clock += delta
	if not entered:
		var party: Array[Node] = get_tree().get_nodes_in_group(&"crew")
		if not party.is_empty() and party.all(func(member): return member.health <= 0 or member.global_position.x >= global_position.x - 110.0):
			_enter()
	else:
		if intro_left > 0.0:
			intro_left = maxf(0, intro_left - delta)
			card.modulate.a = smoothstep(0.45, 1.32, intro_left)
			curtain.color.a = clampf((intro_left - reveal_at) / maxf(reveal_at,0.25),0.0,1.0)
			if intro_left == 0.0:
				_finish_intro()
		var boss = stage.finish_enemy
		if combat_ready and is_instance_valid(boss):
			blackout = move_toward(blackout, float(boss.dying), delta * 1.35)
			dusk = move_toward(dusk, float(boss.phase-1)*0.5, delta * 0.27)
	queue_redraw()

func _enter() -> void:
	entered = true
	skippable = Campaign.plaza_intro_seen
	var condensed: bool = skippable and DisplayPreferences.values.skip_cinematics
	reveal_at = 0.30 if condensed else 1.3
	intro_left = 0.65 if condensed else 2.65
	overlay = CanvasLayer.new()
	overlay.layer = 20
	add_child(overlay)
	curtain = ColorRect.new()
	curtain.color = Color(0.10,0.07,0.13,1.0)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card = Label.new()
	card.text = "LA PLAZA DEL DISCURSO\nPolo Polo · El Megáfono Supremo"
	if skippable:
		card.text += "\nEspacio para omitir"
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_theme_font_size_override("font_size",28)
	card.add_theme_color_override("font_outline_color",Color("#231322"))
	card.add_theme_constant_override("outline_size",8)
	curtain.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.visible = not condensed
	# The camera only switches worlds with the cut covered by the curtain.
	for member in stage.crew:
		if member.global_position.x < global_position.x + 104.0:
			member.global_position = Vector2(global_position.x + 220.0 + member.player_slot * 35,420)
			member.velocity = Vector2.ZERO
	var camera = stage.get_node("LevelCamera")
	camera.limit_left = roundi(global_position.x)
	camera.limit_right = roundi(global_position.x) + 1200
	camera._snap_to_target()
	camera.force_update_scroll()
	$GateLeft/CollisionShape2D.set_deferred("disabled",false)
	Sound.play(&"duel_ready")

func _input(event: InputEvent) -> void:
	if skippable and intro_left > 0.0 and event.is_action_pressed(&"jump"):
		get_viewport().set_input_as_handled()
		_finish_intro()

func _finish_intro() -> void:
	intro_left = 0.0
	combat_ready = true
	Campaign.plaza_intro_seen = true
	stage.get_node("CheckpointArena").activate(stage.player)
	if is_instance_valid(overlay):
		overlay.queue_free()
	stage.save_checkpoint()

func _draw() -> void:
	var scale_factor := 1200.0 / BACKDROP.get_width()
	var extent := BACKDROP.get_size() * scale_factor
	draw_texture_rect(BACKDROP,Rect2(0,444.0-extent.y*0.745,extent.x,extent.y),false,
		Color("#89838d").lerp(Color("#50485f"),dusk*0.62).darkened(blackout * 0.20))
	for tile in 12:
		draw_texture_rect(STONE,Rect2(tile*100,444,100,21),false,Color("#b3a092"))
	for pos in [Vector2(117,123),Vector2(1044,123)]:
		for band in 10:
			var source_y := float(FLAG.get_height()) * band / 10.0
			var sway := sin(clock*3.1+band*0.38)*band*0.38
			draw_texture_rect_region(FLAG,Rect2(pos.x+sway,pos.y+band*7,46,7.1),
				Rect2(0,source_y,FLAG.get_width(),FLAG.get_height()/10.0))
	if entered:
		var gate_tile := Rect2(740,205,48,455)
		for x in [0.0,1174.0]:
			draw_texture_rect_region(BACKDROP,Rect2(x,122,26,322),gate_tile,Color("#70647d"))
		for origin in [Vector2(215,100),Vector2(971,117)]:
			var alpha := 0.09 + dusk*0.1
			draw_colored_polygon(PackedVector2Array([origin,origin+Vector2(-72,340),origin+Vector2(84,340)]),
				Color(1.0,0.82,0.57,alpha))
		if combat_ready:
			for x in [190.0,907.0]:
				var wave := PackedVector2Array()
				for sample in 29:
					var height := sin(clock*5.0+sample*0.96)*sin(sample*0.31)*12.0
					wave.append(Vector2(x+sample*3.5,222+height))
				draw_polyline(wave,Color(1.0,0.70-dusk*0.28,0.46,0.75 * (1.0 - blackout)),2.0)
