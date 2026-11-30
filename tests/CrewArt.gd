extends Node2D
const Roster = preload("res://scripts/Roster.gd")

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var failed := false
	var menu := preload("res://scenes/MainMenu.tscn").instantiate()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(menu)
	await get_tree().process_frame
	failed = failed or menu.size.x < 960 or menu.size.y < 540
	var buttons = menu.main_buttons
	failed = failed or buttons.get_child_count() != 5 or buttons.get_child(0).text != "VERSUS" or buttons.get_child(1).text != "JUGAR"
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/edition4/menu-clasico.png")
	menu.get_node("Home/Panel/Buttons/Options").pressed.emit()
	failed = failed or not menu.options_page.visible or not menu.get_node("Shade").visible
	menu._on_back_pressed()
	failed = failed or not menu.main_page.visible or menu.get_node("Shade").visible
	menu.queue_free()
	await get_tree().process_frame
	for i in 3:
		var player = preload("res://scenes/Player.tscn").instantiate()
		player.position = Vector2(180 + 210 * i,240)
		add_child(player)
		player.set_physics_process(false)
		player.set_profile(i,false)
		var frames: SpriteFrames = player.sprite.sprite_frames
		var tex := frames.get_frame_texture(&"idle",0)
		var path: String = tex.atlas.resource_path if tex is AtlasTexture else tex.resource_path
		failed = failed or path.contains("/arcade/") or not frames.has_animation(&"shoot")
		print(player.profile.title, " · ",path)
		player.sprite.play(&"idle")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.prototype-verification/edition4/protagonistas-clasicos.png")
	print("CLASICOS ",int(failed))
	get_tree().quit(int(failed))
