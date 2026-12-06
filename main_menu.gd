@tool
extends Control

const NAVY := Color("071b2b")
const PANEL := Color("0d2b40")
const PANEL_HOVER := Color("16415a")
const AQUA := Color("65d6d0")
const CREAM := Color("f3f0e6")
const MUTED := Color("a7bec8")
const BUTTON_AUDIO := preload("res://assets/audio/button.mp3")

@export var menu_logo_texture: Texture2D

var message_dialog: AcceptDialog
var button_player: AudioStreamPlayer


func _ready() -> void:
	_build_menu()
	if not Engine.is_editor_hint():
		button_player = AudioStreamPlayer.new()
		button_player.name = "ButtonAudio"
		button_player.stream = BUTTON_AUDIO
		add_child(button_player)
		$Menu/Buttons/Play.grab_focus()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	# A quiet navigation grid keeps the screen nautical without needing artwork.
	var spacing := 48.0
	for x in range(0, int(size.x) + 1, int(spacing)):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.35, 0.72, 0.78, 0.07), 1.0)
	for y in range(0, int(size.y) + 1, int(spacing)):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.35, 0.72, 0.78, 0.07), 1.0)
	# Soft horizon stripes add a little depth while keeping the background simple.
	draw_rect(Rect2(0, size.y * 0.72, size.x, 1), Color(0.35, 0.72, 0.78, 0.14))
	draw_rect(Rect2(0, size.y * 0.74, size.x, 1), Color(0.35, 0.72, 0.78, 0.07))


func _build_menu() -> void:
	var content := VBoxContainer.new()
	content.name = "Menu"
	content.set_anchors_preset(Control.PRESET_CENTER)
	content.position = Vector2(-190, -320)
	content.size = Vector2(380, 640)
	content.add_theme_constant_override("separation", 18)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(content)

	var emblem := Label.new()
	emblem.text = "〰   ▲   〰"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_font_size_override("font_size", 25)
	emblem.add_theme_color_override("font_color", AQUA)
	content.add_child(emblem)

	var logo_image := TextureRect.new()
	logo_image.name = "LogoImage"
	logo_image.texture = menu_logo_texture
	logo_image.custom_minimum_size = Vector2(128, 128)
	logo_image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(logo_image)

	var logo := Label.new()
	logo.text = "BATTLESHIP"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 48)
	logo.add_theme_color_override("font_color", CREAM)
	logo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	logo.add_theme_constant_override("shadow_offset_x", 2)
	logo.add_theme_constant_override("shadow_offset_y", 3)
	content.add_child(logo)

	var subtitle := Label.new()
	subtitle.text = "A CLASSIC NAVAL STRATEGY GAME"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", MUTED)
	content.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 24
	content.add_child(spacer)

	var buttons := VBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 12)
	content.add_child(buttons)

	var play := _make_button("PLAY", true)
	play.name = "Play"
	play.pressed.connect(_on_play_pressed)
	buttons.add_child(play)

	var how_to := _make_button("HOW TO PLAY")
	how_to.pressed.connect(_on_how_to_play_pressed)
	buttons.add_child(how_to)

	var credits := _make_button("CREDITS")
	credits.pressed.connect(_on_credits_pressed)
	buttons.add_child(credits)

	var quit := _make_button("QUIT")
	quit.pressed.connect(_on_quit_pressed)
	buttons.add_child(quit)

	var footer := Label.new()
	footer.text = "TAKE YOUR POSITION  •  PLAN YOUR ATTACK"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(MUTED, 0.8))
	content.add_child(footer)

	message_dialog = AcceptDialog.new()
	message_dialog.title = "BATTLESHIP"
	message_dialog.ok_button_text = "GOT IT"
	add_child(message_dialog)
	message_dialog.get_ok_button().pressed.connect(_play_button)


func _make_button(label_text: String, primary := false) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(300, 54)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", NAVY if primary else CREAM)
	button.add_theme_color_override("font_hover_color", NAVY if primary else AQUA)
	button.add_theme_color_override("font_pressed_color", NAVY)
	button.add_theme_stylebox_override("normal", _button_style(AQUA if primary else PANEL, Color(0.4, 0.85, 0.82, 0.8)))
	button.add_theme_stylebox_override("hover", _button_style(Color("8ce7df") if primary else PANEL_HOVER, AQUA))
	button.add_theme_stylebox_override("pressed", _button_style(Color("54bdb8") if primary else Color("12364b"), AQUA))
	button.add_theme_stylebox_override("focus", _button_style(Color(0.2, 0.6, 0.62, 0.35), CREAM))
	button.pressed.connect(_play_button)
	return button


func _play_button() -> void:
	if is_instance_valid(button_player):
		button_player.play()


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _on_play_pressed() -> void:
	if Engine.is_editor_hint():
		return
	get_tree().change_scene_to_file("res://game.tscn")


func _on_how_to_play_pressed() -> void:
	if Engine.is_editor_hint():
		return
	message_dialog.dialog_text = "Drag each ship from the list onto your grid. Use Rotate to switch its direction. When your fleet is ready, start the battle and take turns firing at the computer's grid."
	message_dialog.popup_centered()


func _on_credits_pressed() -> void:
	if Engine.is_editor_hint():
		return
	message_dialog.dialog_text = "TEAM: Tim Mawar 1998\n\nMEMBERS\nRazy De Averroes\nRayhan Raza Khayr Raashid\nZienard Rafif Naryama\nDaffa Nur Ra’uf"
	message_dialog.popup_centered()


func _on_quit_pressed() -> void:
	if Engine.is_editor_hint():
		return
	get_tree().quit()
