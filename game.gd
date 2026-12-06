@tool
extends Control

const NAVY := Color("071b2b")
const PANEL := Color("0d2b40")
const CELL := Color("12364b")
const CELL_HOVER := Color("1b4b62")
const AQUA := Color("65d6d0")
const CREAM := Color("f3f0e6")
const MUTED := Color("a7bec8")
const HIT := Color("ff806f")
const BOARD_SIZE := 10
const SHIP_LENGTHS := [5, 4, 3, 3, 2]
const SHIP_NAMES := ["Carrier", "Battleship", "Cruiser", "Submarine", "Destroyer"]
const CLICK_AUDIO := preload("res://assets/audio/click.wav")
const BUTTON_AUDIO := preload("res://assets/audio/button.mp3")
const INVALID_AUDIO := preload("res://assets/audio/invalid.wav")
const WIN_AUDIO := preload("res://assets/audio/win.wav")
const LOSE_AUDIO := preload("res://assets/audio/lose.wav")

# Optional horizontal sprites, ordered to match SHIP_NAMES. Drag/drop controls remain underneath the artwork.
@export_category("Ship Artwork")
@export var ship_textures: Array[Texture2D] = []

var player_board: Array = []
var enemy_board: Array = []
var player_shots: Array = []
var player_buttons: Array = []
var enemy_buttons: Array = []
var available_attacks: Array[Vector2i] = []
var placed_ships := [false, false, false, false, false]
var ship_horizontal := [true, true, true, true, true]
var ship_anchors: Array[Vector2i] = []
var ship_tokens: Array = []
var rotate_buttons: Array = []
var ship_art: Array[TextureRect] = []
var trimmed_ship_textures: Array[Texture2D] = []
var vertical_ship_textures: Array[Texture2D] = []
var pending_placement: Dictionary = {}
var player_hits := 0
var enemy_hits := 0
var computer_turn := false
var game_over := false
var main_layout: VBoxContainer
var status_label: Label
var player_score_label: Label
var enemy_score_label: Label
var result_dialog: AcceptDialog
var override_dialog: ConfirmationDialog
var audio_players: Dictionary = {}


func _ready() -> void:
	_prepare_ship_textures()
	if Engine.is_editor_hint():
		player_board = _make_board(-1)
		for ship_id in range(SHIP_LENGTHS.size()):
			ship_anchors.append(Vector2i(0, ship_id * 2))
			ship_horizontal[ship_id] = true
			placed_ships[ship_id] = true
			for offset in range(SHIP_LENGTHS[ship_id]):
				player_board[ship_id * 2][offset] = ship_id
		_build_placement_screen()
		_create_ship_art()
		call_deferred("_sync_ship_controls")
		_refresh_ship_art_after_layout()
		return
	_setup_audio_players()
	randomize()
	player_board = _make_board(-1)
	enemy_board = _make_board(-1)
	player_shots = _make_board(false)
	for ship_id in range(SHIP_LENGTHS.size()):
		ship_anchors.append(Vector2i(-1, -1))
	_place_random_fleet(enemy_board)
	for row in range(BOARD_SIZE):
		for column in range(BOARD_SIZE):
			available_attacks.append(Vector2i(column, row))
	_build_placement_screen()
	_setup_override_dialog()
	_create_ship_art()
	_refresh_ship_art_after_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not ship_art.is_empty():
		_refresh_ship_art_after_layout()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	for x in range(0, int(size.x) + 1, 48):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.35, 0.72, 0.78, 0.045), 1.0)
	for y in range(0, int(size.y) + 1, 48):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.35, 0.72, 0.78, 0.045), 1.0)


func _make_board(value: Variant) -> Array:
	var board: Array = []
	for row in range(BOARD_SIZE):
		var cells: Array = []
		for column in range(BOARD_SIZE):
			cells.append(value)
		board.append(cells)
	return board


func _place_random_fleet(board: Array) -> void:
	for ship_id in range(SHIP_LENGTHS.size()):
		var length: int = SHIP_LENGTHS[ship_id]
		var placed := false
		while not placed:
			var horizontal := randi_range(0, 1) == 0
			var column := randi_range(0, BOARD_SIZE - 1)
			var row := randi_range(0, BOARD_SIZE - 1)
			if horizontal and column + length > BOARD_SIZE:
				continue
			if not horizontal and row + length > BOARD_SIZE:
				continue
			var fits := true
			for offset in range(length):
				var x := column + (offset if horizontal else 0)
				var y := row + (0 if horizontal else offset)
				if board[y][x] != -1:
					fits = false
					break
			if not fits:
				continue
			for offset in range(length):
				var x := column + (offset if horizontal else 0)
				var y := row + (0 if horizontal else offset)
				board[y][x] = ship_id
			placed = true


func _make_layout() -> VBoxContainer:
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 32
	layout.offset_right = -32
	layout.offset_top = 22
	layout.offset_bottom = -22
	layout.add_theme_constant_override("separation", 18)
	return layout


func _add_top_bar(layout: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	layout.add_child(bar)
	var menu_button := _make_button("← MENU", false)
	menu_button.custom_minimum_size = Vector2(120, 42)
	menu_button.pressed.connect(_on_menu_pressed)
	bar.add_child(menu_button)
	var title := _make_label("BATTLESHIP", 28, CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 120
	bar.add_child(spacer)


func _build_placement_screen() -> void:
	main_layout = _make_layout()
	_add_top_bar(main_layout)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 54)
	main_layout.add_child(content)
	content.add_child(_make_grid_panel("YOUR FLEET", "Drag ships onto the grid", true, true))
	content.add_child(_make_placement_tools())
	var footer := _make_label("Ships may touch, but cannot overlap. Coordinates run A–J and 1–10.", 13, MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_layout.add_child(footer)
	add_child(main_layout)


func _make_placement_tools() -> VBoxContainer:
	var tools := VBoxContainer.new()
	tools.custom_minimum_size.x = 280
	tools.add_theme_constant_override("separation", 10)
	tools.add_child(_make_label("YOUR FLEET", 19, AQUA))
	tools.add_child(_make_label("Drag each ship onto the grid.", 13, MUTED))
	ship_tokens.clear()
	rotate_buttons.clear()
	for ship_id in range(SHIP_LENGTHS.size()):
		var ship_row := HBoxContainer.new()
		ship_row.add_theme_constant_override("separation", 6)
		var token: Button
		if Engine.is_editor_hint():
			token = Button.new()
			token.text = "%s   (%d cells)" % [SHIP_NAMES[ship_id], SHIP_LENGTHS[ship_id]]
			token.custom_minimum_size = Vector2(220, 46)
			token.icon = _ship_texture(ship_id)
			token.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			token = preload("res://ship_token.gd").new() as Button
			token.call("configure", ship_id, SHIP_NAMES[ship_id], SHIP_LENGTHS[ship_id], _ship_texture(ship_id))
		token.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		token.icon = _ship_texture(ship_id)
		token.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		token.add_theme_color_override("font_color", CREAM)
		token.add_theme_stylebox_override("normal", _button_style(PANEL))
		token.add_theme_stylebox_override("hover", _button_style(Color("16415a")))
		ship_row.add_child(token)
		ship_tokens.append(token)
		var rotate := _make_button("↻", false)
		rotate.custom_minimum_size = Vector2(48, 46)
		rotate.tooltip_text = "Rotate this ship 90 degrees"
		rotate.visible = false
		rotate.pressed.connect(_on_rotate_ship_pressed.bind(ship_id))
		ship_row.add_child(rotate)
		rotate_buttons.append(rotate)
		tools.add_child(ship_row)
	var start := _make_button("START BATTLE", true)
	start.name = "StartBattle"
	start.disabled = true
	start.pressed.connect(_on_start_battle_pressed)
	tools.add_child(start)
	var reset := _make_button("RESET PLACEMENT", false)
	reset.pressed.connect(_on_reset_pressed)
	tools.add_child(reset)
	var setup_status := _make_label("", 12, MUTED)
	setup_status.name = "PlacementStatus"
	tools.add_child(setup_status)
	return tools


func _setup_override_dialog() -> void:
	override_dialog = ConfirmationDialog.new()
	override_dialog.title = "SHIP OVERLAP"
	override_dialog.ok_button_text = "OVERRIDE"
	override_dialog.cancel_button_text = "CANCEL"
	override_dialog.confirmed.connect(_confirm_placement_override)
	override_dialog.canceled.connect(_cancel_placement_override)
	add_child(override_dialog)
	override_dialog.get_ok_button().pressed.connect(_play_button)
	override_dialog.get_cancel_button().pressed.connect(_play_button)


func _make_grid_panel(heading: String, hint: String, is_player: bool, allow_drop: bool) -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 9)
	var heading_label := _make_label(heading, 18, AQUA if is_player else HIT)
	heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(heading_label)
	var hint_label := _make_label(hint, 12, MUTED)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint_label)
	var grid := GridContainer.new()
	grid.columns = BOARD_SIZE + 1
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	panel.add_child(grid)
	grid.add_child(_make_label("", 11, MUTED))
	for column in range(BOARD_SIZE):
		var heading_cell := _make_label(_column_name(column), 11, MUTED)
		heading_cell.custom_minimum_size = Vector2(32, 24)
		heading_cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading_cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(heading_cell)
	var all_buttons: Array = []
	for row in range(BOARD_SIZE):
		var row_heading := _make_label(str(row + 1), 11, MUTED)
		row_heading.custom_minimum_size = Vector2(22, 32)
		row_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(row_heading)
		var button_row: Array[Button] = []
		for column in range(BOARD_SIZE):
			var button: Button
			if allow_drop:
				if Engine.is_editor_hint():
					button = Button.new()
				else:
					button = preload("res://board_cell.gd").new() as Button
					button.call("configure", column, row, -1, true, false, Vector2i.ZERO)
					button.connect("ship_drop_requested", _on_ship_dropped)
			else:
				button = Button.new()
				if not is_player:
					button.pressed.connect(_on_enemy_cell_pressed.bind(column, row))
			button.custom_minimum_size = Vector2(32, 32)
			button.focus_mode = Control.FOCUS_ALL if not is_player else Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 17)
			button.add_theme_color_override("font_color", CREAM)
			button.add_theme_color_override("font_disabled_color", CREAM)
			button.add_theme_stylebox_override("normal", _cell_style(CELL))
			button.add_theme_stylebox_override("hover", _cell_style(CELL_HOVER))
			button.add_theme_stylebox_override("pressed", _cell_style(Color("1d5665")))
			if is_player and player_board[row][column] != -1:
				var ship_id: int = player_board[row][column]
				button.text = " " if _ship_texture(ship_id) != null else "■"
				button.add_theme_color_override("font_color", AQUA)
			else:
				button.text = " "
			button_row.append(button)
			grid.add_child(button)
		all_buttons.append(button_row)
	if is_player:
		player_buttons = all_buttons
	else:
		enemy_buttons = all_buttons
	return panel


func _build_battle_screen() -> void:
	remove_child(main_layout)
	main_layout.queue_free()
	main_layout = _make_layout()
	_add_top_bar(main_layout)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 38)
	main_layout.add_child(content)
	content.add_child(_make_grid_panel("YOUR FLEET", "Your ships are shown", true, false))
	content.add_child(_make_grid_panel("COMPUTER FLEET", "Choose a square to fire", false, false))
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _panel_style())
	main_layout.add_child(footer)
	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	footer.add_child(footer_row)
	player_score_label = _make_label("YOUR SHIPS: 17 / 17", 13, AQUA)
	player_score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_row.add_child(player_score_label)
	status_label = _make_label("Your turn — choose a square on the computer's grid.", 13, CREAM)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_row.add_child(status_label)
	enemy_score_label = _make_label("ENEMY SHIPS: 17 / 17", 13, HIT)
	enemy_score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer_row.add_child(enemy_score_label)
	add_child(main_layout)
	_update_scores()
	_refresh_ship_art_after_layout()
	result_dialog = AcceptDialog.new()
	result_dialog.title = "BATTLE COMPLETE"
	result_dialog.ok_button_text = "PLAY AGAIN"
	result_dialog.confirmed.connect(_on_play_again_pressed)
	add_child(result_dialog)
	result_dialog.get_ok_button().pressed.connect(_play_button)


func _make_button(label_text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(260, 46)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", NAVY if primary else CREAM)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_color_override("font_hover_color", AQUA)
	button.add_theme_stylebox_override("normal", _button_style(AQUA if primary else PANEL))
	button.add_theme_stylebox_override("hover", _button_style(Color("16415a")))
	button.pressed.connect(_play_button)
	return button


func _setup_audio_players() -> void:
	var streams := {
		"place": CLICK_AUDIO,
		"button": BUTTON_AUDIO,
		"invalid": INVALID_AUDIO,
		"win": WIN_AUDIO,
		"lose": LOSE_AUDIO,
	}
	for cue in streams:
		var player := AudioStreamPlayer.new()
		player.name = "%sAudio" % cue.capitalize()
		player.stream = streams[cue]
		add_child(player)
		audio_players[cue] = player


func _play_audio(cue: String) -> void:
	var player := audio_players.get(cue) as AudioStreamPlayer
	if is_instance_valid(player):
		player.play()


func _play_button() -> void:
	_play_audio("button")


func _make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = AQUA
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _cell_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(0.35, 0.72, 0.78, 0.25)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style


func _ship_texture(ship_id: int, horizontal := true) -> Texture2D:
	if ship_id >= 0 and ship_id < trimmed_ship_textures.size():
		return trimmed_ship_textures[ship_id] if horizontal else vertical_ship_textures[ship_id]
	return null


func _prepare_ship_textures() -> void:
	trimmed_ship_textures.clear()
	vertical_ship_textures.clear()
	for texture in ship_textures:
		if texture == null:
			trimmed_ship_textures.append(null)
			vertical_ship_textures.append(null)
			continue
		var image := texture.get_image()
		var used_rect := image.get_used_rect()
		if used_rect.size.x > 0 and used_rect.size.y > 0:
			image = image.get_region(used_rect)
		trimmed_ship_textures.append(ImageTexture.create_from_image(image))
		var vertical_image := image.duplicate()
		vertical_image.rotate_90(CLOCKWISE)
		vertical_ship_textures.append(ImageTexture.create_from_image(vertical_image))


func _create_ship_art() -> void:
	for ship_id in range(SHIP_LENGTHS.size()):
		var art := TextureRect.new()
		art.name = "ShipArt%d" % ship_id
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.visible = false
		art.z_index = 10
		add_child(art)
		ship_art.append(art)


func _refresh_ship_art() -> void:
	if ship_art.size() != SHIP_LENGTHS.size() or player_buttons.is_empty():
		return
	for ship_id in range(SHIP_LENGTHS.size()):
		var art := ship_art[ship_id]
		var horizontal: bool = ship_horizontal[ship_id]
		var ship_texture := _ship_texture(ship_id, horizontal)
		art.texture = ship_texture
		art.visible = ship_texture != null and placed_ships[ship_id]
		if not art.visible:
			continue
		var anchor: Vector2i = ship_anchors[ship_id]
		var cell_rect: Rect2 = player_buttons[anchor.y][anchor.x].get_global_rect()
		var span: float = cell_rect.size.x * SHIP_LENGTHS[ship_id] + 3.0 * (SHIP_LENGTHS[ship_id] - 1)
		art.rotation_degrees = 0
		art.pivot_offset = Vector2.ZERO
		art.global_position = cell_rect.position
		art.size = Vector2(span, cell_rect.size.y) if horizontal else Vector2(cell_rect.size.x, span)
		if art.get_parent() == self:
			move_child(art, get_child_count() - 1)


func _refresh_ship_art_after_layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_refresh_ship_art()


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Color(0.35, 0.72, 0.78, 0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _on_ship_dropped(column: int, row: int, ship_data: Dictionary) -> void:
	var ship_id: int = ship_data["ship_id"]
	if ship_id < 0 or ship_id >= SHIP_LENGTHS.size():
		return
	var horizontal: bool = ship_horizontal[ship_id] if ship_data.get("from_board", false) else true
	var offset := int(ship_data.get("grab_offset", 0))
	var anchor := Vector2i(column - (offset if horizontal else 0), row - (0 if horizontal else offset))
	_request_ship_position(ship_id, anchor, horizontal)


func _request_ship_position(ship_id: int, anchor: Vector2i, horizontal: bool, is_rotation := false) -> void:
	var cells := _ship_cells(ship_id, anchor, horizontal)
	if cells.is_empty():
		_set_placement_status("That ship would extend past the board edge.")
		if is_rotation:
			_play_audio("invalid")
		return
	var overlaps := _find_overlaps(ship_id, cells)
	if not overlaps.is_empty():
		if is_rotation:
			_play_audio("invalid")
		pending_placement = {"ship_id": ship_id, "anchor": anchor, "horizontal": horizontal, "overlaps": overlaps, "play_place_sound": not is_rotation}
		var names := PackedStringArray()
		for overlapped_id in overlaps:
			names.append(SHIP_NAMES[overlapped_id])
		override_dialog.dialog_text = "This will send %s back to the ship list. Override their placement?" % ", ".join(names)
		override_dialog.popup_centered()
		return
	_apply_ship_position(ship_id, anchor, horizontal, [], not is_rotation)


func _ship_cells(ship_id: int, anchor: Vector2i, horizontal: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in range(SHIP_LENGTHS[ship_id]):
		var cell := anchor + (Vector2i(offset, 0) if horizontal else Vector2i(0, offset))
		if cell.x < 0 or cell.x >= BOARD_SIZE or cell.y < 0 or cell.y >= BOARD_SIZE:
			return []
		cells.append(cell)
	return cells


func _find_overlaps(ship_id: int, cells: Array[Vector2i]) -> Array[int]:
	var overlaps: Array[int] = []
	for cell in cells:
		var other_id: int = player_board[cell.y][cell.x]
		if other_id != -1 and other_id != ship_id and not overlaps.has(other_id):
			overlaps.append(other_id)
	return overlaps


func _apply_ship_position(ship_id: int, anchor: Vector2i, horizontal: bool, overlaps: Array, play_place_sound := true) -> void:
	if play_place_sound:
		_play_audio("place")
	_clear_ship_from_board(ship_id)
	for other_id in overlaps:
		_clear_ship_from_board(other_id)
		placed_ships[other_id] = false
		ship_anchors[other_id] = Vector2i(-1, -1)
		ship_horizontal[other_id] = true
	var cells := _ship_cells(ship_id, anchor, horizontal)
	for cell in cells:
		player_board[cell.y][cell.x] = ship_id
	placed_ships[ship_id] = true
	ship_anchors[ship_id] = anchor
	ship_horizontal[ship_id] = horizontal
	_refresh_placement_board()
	_refresh_ship_art_after_layout()
	_sync_ship_controls()
	_set_placement_status("Placed %s. %s" % [SHIP_NAMES[ship_id], "Fleet ready!" if _all_ships_placed() else "You can drag placed ships to move them."])
	var start := main_layout.find_child("StartBattle", true, false) as Button
	if is_instance_valid(start):
		start.disabled = not _all_ships_placed()


func _clear_ship_from_board(ship_id: int) -> void:
	for row in range(BOARD_SIZE):
		for column in range(BOARD_SIZE):
			if player_board[row][column] == ship_id:
				player_board[row][column] = -1


func _refresh_placement_board() -> void:
	for row in range(BOARD_SIZE):
		for column in range(BOARD_SIZE):
			var ship_id: int = player_board[row][column]
			var cell: Button = player_buttons[row][column]
			if ship_id == -1:
				cell.text = " "
				cell.add_theme_color_override("font_color", CREAM)
				cell.add_theme_stylebox_override("normal", _cell_style(CELL))
				cell.add_theme_stylebox_override("hover", _cell_style(CELL_HOVER))
				cell.call("configure", column, row, -1, true, false, Vector2i.ZERO, 0, null)
			else:
				cell.text = " " if _ship_texture(ship_id) != null else "■"
				cell.add_theme_color_override("font_color", AQUA)
				cell.add_theme_stylebox_override("normal", _cell_style(Color("1c5260")))
				cell.add_theme_stylebox_override("hover", _cell_style(Color("1c5260")))
				cell.call("configure", column, row, ship_id, ship_horizontal[ship_id], true, ship_anchors[ship_id], SHIP_LENGTHS[ship_id], _ship_texture(ship_id, ship_horizontal[ship_id]))


func _sync_ship_controls() -> void:
	for ship_id in range(SHIP_LENGTHS.size()):
		ship_tokens[ship_id].disabled = placed_ships[ship_id]
		rotate_buttons[ship_id].visible = placed_ships[ship_id]


func _set_placement_status(message: String) -> void:
	var label := main_layout.find_child("PlacementStatus", true, false) as Label
	if is_instance_valid(label):
		label.text = message


func _all_ships_placed() -> bool:
	for value in placed_ships:
		if not value:
			return false
	return true


func _on_rotate_ship_pressed(ship_id: int) -> void:
	if Engine.is_editor_hint():
		return
	_request_ship_position(ship_id, ship_anchors[ship_id], not ship_horizontal[ship_id], true)


func _confirm_placement_override() -> void:
	if pending_placement.is_empty():
		return
	_apply_ship_position(
		pending_placement["ship_id"],
		pending_placement["anchor"],
		pending_placement["horizontal"],
		pending_placement["overlaps"],
		pending_placement.get("play_place_sound", true)
	)
	pending_placement.clear()


func _cancel_placement_override() -> void:
	pending_placement.clear()
	_set_placement_status("Placement unchanged.")


func _on_reset_pressed() -> void:
	if Engine.is_editor_hint():
		return
	player_board = _make_board(-1)
	placed_ships = [false, false, false, false, false]
	ship_horizontal = [true, true, true, true, true]
	ship_anchors = [Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1)]
	remove_child(main_layout)
	main_layout.queue_free()
	_build_placement_screen()
	_refresh_ship_art_after_layout()


func _on_start_battle_pressed() -> void:
	if Engine.is_editor_hint():
		return
	if _all_ships_placed():
		_build_battle_screen()


func _on_enemy_cell_pressed(column: int, row: int) -> void:
	if computer_turn or game_over or player_shots[row][column]:
		return
	player_shots[row][column] = true
	var button: Button = enemy_buttons[row][column]
	button.disabled = true
	if enemy_board[row][column] != -1:
		_play_audio("place")
		_mark_cell(button, "×", HIT)
		player_hits += 1
		status_label.text = "Hit at %s%d. Computer's turn…" % [_column_name(column), row + 1]
	else:
		_mark_cell(button, "•", MUTED)
		status_label.text = "Miss at %s%d. Computer's turn…" % [_column_name(column), row + 1]
	_update_scores()
	if player_hits >= _fleet_size():
		_finish_game(true)
		return
	computer_turn = true
	_run_computer_turn()


func _run_computer_turn() -> void:
	await get_tree().create_timer(0.55).timeout
	if game_over or available_attacks.is_empty():
		return
	var target: Vector2i = available_attacks.pop_at(randi_range(0, available_attacks.size() - 1))
	var column := target.x
	var row := target.y
	var button: Button = player_buttons[row][column]
	button.disabled = true
	if player_board[row][column] != -1:
		_play_audio("invalid")
		_mark_cell(button, "×", HIT)
		_show_player_hit_marker(button)
		enemy_hits += 1
		status_label.text = "Computer hit your ship at %s%d. Your turn." % [_column_name(column), row + 1]
	else:
		_mark_cell(button, "•", MUTED)
		status_label.text = "Computer missed at %s%d. Your turn." % [_column_name(column), row + 1]
	_update_scores()
	computer_turn = false
	if enemy_hits >= _fleet_size():
		_finish_game(false)


func _mark_cell(button: Button, marker: String, color: Color) -> void:
	button.text = marker
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_disabled_color", color)


func _show_player_hit_marker(button: Button) -> void:
	var marker := Label.new()
	marker.text = "×"
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marker.add_theme_font_size_override("font_size", 17)
	marker.add_theme_color_override("font_color", HIT)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 20
	add_child(marker)
	var cell_rect := button.get_global_rect()
	marker.global_position = cell_rect.position
	marker.size = cell_rect.size


func _fleet_size() -> int:
	var total := 0
	for length in SHIP_LENGTHS:
		total += length
	return total


func _update_scores() -> void:
	player_score_label.text = "YOUR SHIPS: %d / %d" % [_fleet_size() - enemy_hits, _fleet_size()]
	enemy_score_label.text = "ENEMY SHIPS: %d / %d" % [_fleet_size() - player_hits, _fleet_size()]


func _finish_game(player_won: bool) -> void:
	game_over = true
	computer_turn = false
	_play_audio("win" if player_won else "lose")
	result_dialog.dialog_text = "You sank the computer's fleet. Well played!" if player_won else "The computer sank your fleet. Try another round!"
	status_label.text = "Victory!" if player_won else "Defeat."
	result_dialog.popup_centered()


func _on_play_again_pressed() -> void:
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	if Engine.is_editor_hint():
		return
	var button_player := audio_players.get("button") as AudioStreamPlayer
	if is_instance_valid(button_player) and button_player.playing:
		await button_player.finished
	get_tree().change_scene_to_file("res://main_menu.tscn")


func _column_name(column: int) -> String:
	return String.chr(65 + column)
