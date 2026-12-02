extends Node

const ROSTER := preload("res://scripts/Roster.gd")
const THEME := preload("res://assets/ui/arcade/ArcadeTheme.tres")
const COMPONENT := preload("res://scripts/ui/ArcadeButton.gd")
const SELECTOR := preload("res://scenes/CharacterSelect.tscn")
const LAN_LOBBY := preload("res://scenes/LanLobby.tscn")
const DUEL := preload("res://scenes/DuelArena.tscn")

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	failures += int(not condition)


func _run() -> void:
	Campaign.requested_crew = 1
	Campaign.requested_profile = 0
	Campaign.viewing_roster = true
	var gallery := SELECTOR.instantiate()
	add_child(gallery)
	await get_tree().process_frame
	_check(gallery.theme == THEME and gallery.cards.size() == 5, "Galería con todos los perfiles registrados")
	_check_button(gallery.cards[0], "Ficha de personaje")
	_check(gallery.master_showcase.visible and gallery.master_showcase.texture == ROSTER.master_art(0)
		and not gallery.showcase.visible, "La galería usa el diseño maestro original en reposo")
	_check(gallery.cards[0].has_focus() and gallery.cards[0].button_pressed, "La ficha inicial conserva foco y selección")
	_check(gallery.showcase.sprite_frames == preload("res://scripts/Roster.gd").profile(0).frames and gallery.showcase.animation == &"idle"
		and gallery.showcase.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "La vista central usa las animaciones originales con Nearest")
	_key(KEY_RIGHT)
	_check(gallery.selected == 1 and gallery.cards[1].has_focus() and gallery.cards[1].button_pressed
		and not gallery.cards[0].button_pressed, "Las flechas mueven el foco y actualizan la selección")
	_key(KEY_DOWN)
	var confirm := get_viewport().gui_get_focus_owner() as Button
	_check(confirm != null and confirm.text == "CONFIRMAR", "La flecha abajo llega a Confirmar")
	_check_button(confirm, "Confirmación de personaje")
	_key(KEY_UP)
	_check(gallery.cards[1].has_focus(), "Volver desde Confirmar recupera la ficha activa")
	_click(gallery.cards[1].get_global_rect().get_center())
	_check(gallery.cards[1].button_pressed and gallery.selected == 1, "Volver a pulsar la ficha conserva su selección")
	var portrait: TextureRect = gallery.portraits[0]
	_click(portrait.get_global_rect().get_center())
	_check(gallery.cards[0].has_focus() and gallery.cards[0].button_pressed, "El retrato sigue seleccionando la ficha")
	_check(gallery.showcase.sprite_frames == preload("res://scripts/Roster.gd").profile(0).frames, "El retrato actualiza el personaje de cuerpo completo")
	var next_arrow: Button = gallery.carousel.get_child(gallery.carousel.get_child_count() - 1)
	_click(next_arrow.get_global_rect().get_center())
	_check(gallery.selected == 1 and gallery.showcase.sprite_frames == preload("res://scripts/Roster.gd").profile(1).frames, "La flecha del carrusel abre la animación original de Petro")
	gallery.preview_button.grab_focus()
	var preview: Button = gallery.preview_button
	var caption := preview.get_theme_font("font").get_string_size(preview.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		preview.get_theme_font_size("font_size"))
	_check(caption.x + preview.icon.get_width() + preview.get_theme_constant("h_separation")
		+ preview.get_theme_stylebox("normal").get_minimum_size().x <= preview.size.x,
		"El texto de Ver habilidad cabe completo")
	_joy(JOY_BUTTON_A)
	await get_tree().create_timer(0.4).timeout
	var demo: Node = gallery.ability_demo.find_child("DemoFighter", true, false) if gallery.ability_demo else null
	_check(demo != null and demo.ability_left > 0.0 and not gallery.master_showcase.visible,
		"El mando simulado activa la habilidad de Petro en el jugador real")
	await get_tree().create_timer(2.9).timeout
	_check(gallery.showcase.animation == &"idle" and gallery.master_showcase.visible and not gallery.showcase.visible,
		"La vista vuelve al diseño maestro al terminar la habilidad")
	for index in gallery.profile_ids.size():
		gallery._select(index)
		for ultimate in [false, true]:
			gallery._preview_ability(ultimate)
			await get_tree().create_timer(0.4).timeout
			demo = gallery.ability_demo.find_child("DemoFighter", true, false) if gallery.ability_demo else null
			_check(demo != null and demo.profile_index == gallery.profile_ids[index]
				and (demo.ability_left > 0.0 or demo.firmes_left > 0.0),
				"Demostración %s · %s" % [gallery.profile_ids[index], "definitiva" if ultimate else "especial"])
	gallery._select(1)
	for resolution in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080), Vector2i(2560,1080)]:
		get_window().size = resolution
		await get_tree().create_timer(0.15).timeout
		var area: Rect2 = gallery.get_viewport_rect()
		var integer_zoom: float = gallery.showcase.scale.x * gallery.get_viewport().get_stretch_transform().get_scale().x
		_check(area.encloses(gallery.stats_panel.get_global_rect()) and area.encloses(gallery.carousel.get_global_rect())
			and is_equal_approx(integer_zoom, roundf(integer_zoom)), "Selector sin recortes y zoom entero a %s (%s, %s, %.2f)" % [
				resolution, gallery.stats_panel.get_global_rect(), area, integer_zoom])
	get_window().size = Vector2i(1280,720)
	if DisplayServer.get_name() != "headless":
		await _capture("selector-premium")
		get_window().mode = Window.MODE_MAXIMIZED
		await get_tree().create_timer(0.18).timeout
		gallery._select(2)
		var viewport_area: Rect2 = gallery.get_viewport_rect()
		_check(viewport_area.encloses(gallery.stats_panel.get_global_rect()) and viewport_area.encloses(gallery.carousel.get_global_rect()), "Selector maximizado dentro de pantalla")
		await _capture("selector-premium-maximizado")
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1280,720)
	gallery.queue_free()
	await get_tree().process_frame

	Campaign.viewing_roster = false
	Campaign.requested_crew = 2
	Campaign.duel_requested = true
	var selector := SELECTOR.instantiate()
	add_child(selector)
	await get_tree().process_frame
	_check(selector.cards.size() == 5 and is_instance_valid(selector.round_time), "Selector de duelo con todos los perfiles y el tiempo")
	for slot in range(5):
		selector._select(slot)
		await get_tree().process_frame
		var master: Texture2D = ROSTER.master_art(selector.profile_ids[slot])
		_check(selector.master_showcase.visible == (master != null) and selector.showcase.visible == (master == null),
			"Presentación correcta de %s" % ROSTER.profile(selector.profile_ids[slot]).title)
	selector._select(0)
	await get_tree().process_frame
	_joy(JOY_BUTTON_DPAD_RIGHT)
	_check(selector.cards[1].has_focus(), "La cruceta mueve el foco en el selector de duelo")
	_key(KEY_ENTER)
	_check(selector.chosen == [1] and selector.cards[0].has_focus(), "Enter elige J1 y devuelve el foco a J2")
	await get_tree().process_frame
	var selector_bounds: Rect2 = selector.get_viewport_rect()
	var cards_bounds: Rect2 = selector.carousel.get_global_rect()
	_check(selector_bounds.encloses(cards_bounds), "Todas las fichas quedan dentro de la pantalla (%s en %s)" % [
		cards_bounds, selector_bounds])
	if DisplayServer.get_name() != "headless":
		await _capture("arcade-selector")
	selector.queue_free()
	await get_tree().process_frame

	var lobby := LAN_LOBBY.instantiate()
	add_child(lobby)
	await get_tree().process_frame
	_check(lobby.address.text.is_empty() and lobby.address.virtual_keyboard_type == LineEdit.KEYBOARD_TYPE_URL,
		"La IP LAN se ingresa manualmente con teclado móvil y no apunta al propio dispositivo")
	_check(lobby.theme == THEME and lobby.choice.get_theme_stylebox("normal") == THEME.get_stylebox("normal", "OptionButton")
		and lobby.ready_button.get_theme_stylebox("focus") == THEME.get_stylebox("focus", "CheckButton"), "Tema compartido en la sala y los controles de LAN")
	_check_button(lobby.play_button, "Inicio de misión LAN")
	_check(lobby.choice.disabled and lobby.ready_button.disabled and lobby.play_button.disabled and not lobby.map_select.visible,
		"La sala mantiene las restricciones sin conexión")
	lobby.port.show()
	await get_tree().process_frame
	var port_field: LineEdit = lobby.port.get_line_edit()
	var port_text_width := port_field.get_theme_font("font").get_string_size("65535",
		HORIZONTAL_ALIGNMENT_LEFT, -1, port_field.get_theme_font_size("font_size")).x
	var port_field_width := port_field.size.x - port_field.get_theme_stylebox("normal").get_minimum_size().x
	_check(port_field_width >= port_text_width, "El campo de puerto muestra los cinco dígitos (%.0f de %.0f px)" % [
		port_text_width, port_field_width])
	var lobby_focus := get_viewport().gui_get_focus_owner() as Button
	_check(lobby_focus != null and lobby_focus.text == "Crear sala", "La sala permite empezar con teclado o mando")
	if DisplayServer.get_name() != "headless":
		await _capture("arcade-lan")
	lobby.queue_free()
	await get_tree().process_frame

	var arena := DUEL.instantiate()
	add_child(arena)
	arena._finish(0)
	await get_tree().process_frame
	var retry := get_viewport().gui_get_focus_owner() as Button
	_check(retry != null and retry.text == "REVANCHA", "El resultado de duelo enfoca Revancha")
	_check_button(retry, "Revancha")
	_key(KEY_DOWN)
	var characters := get_viewport().gui_get_focus_owner() as Button
	_check(characters != null and characters.text == "PERSONAJES", "El resultado permite volver a Personajes")
	_check_button(characters, "Personajes del resultado")
	if DisplayServer.get_name() != "headless":
		await _capture("arcade-duelo")
	arena.queue_free()
	await get_tree().process_frame
	print("MENUS_PARTIDA ", failures)
	get_tree().quit(int(failures > 0))


func _check_button(button: Button, description: String) -> void:
	_check(button != null and button.get_script() == COMPONENT and button.theme == THEME, description)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	get_viewport().push_input(event, true)
	event.pressed = false
	get_viewport().push_input(event, true)


func _joy(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	get_viewport().push_input(event, true)
	event.pressed = false
	get_viewport().push_input(event, true)


func _click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = true
	get_viewport().push_input(event, true)
	event.pressed = false
	get_viewport().push_input(event, true)


func _capture(name: String) -> void:
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.prototype-verification/%s.png" % name)
