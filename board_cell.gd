extends Button

signal ship_drop_requested(column: int, row: int, ship_data: Dictionary)

var column := 0
var row := 0
var ship_id := -1
var ship_length := 0
var ship_horizontal := true
var can_drag_ship := false
var ship_anchor := Vector2i.ZERO
var ship_texture: Texture2D


func configure(cell_column: int, cell_row: int, cell_ship_id := -1, horizontal := true, allow_ship_drag := false, anchor := Vector2i.ZERO, length := 0, texture: Texture2D = null) -> void:
	column = cell_column
	row = cell_row
	ship_id = cell_ship_id
	ship_length = length
	ship_horizontal = horizontal
	can_drag_ship = allow_ship_drag
	ship_anchor = anchor
	ship_texture = texture


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not can_drag_ship:
		return null
	var preview: Control
	if ship_texture != null:
		var image_preview := TextureRect.new()
		image_preview.texture = ship_texture
		image_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image_preview.stretch_mode = TextureRect.STRETCH_SCALE
		image_preview.size = Vector2(ship_length * 28, 28)
		image_preview.pivot_offset = image_preview.size / 2.0
		image_preview.rotation_degrees = 0 if ship_horizontal else 90
		preview = image_preview
	else:
		var text_preview := Label.new()
		text_preview.text = "■ ".repeat(ship_length).strip_edges()
		text_preview.add_theme_color_override("font_color", Color("65d6d0"))
		text_preview.add_theme_font_size_override("font_size", 22)
		preview = text_preview
	set_drag_preview(preview)
	var offset := column - ship_anchor.x if ship_horizontal else row - ship_anchor.y
	return {"ship_id": ship_id, "ship_length": ship_length, "from_board": true, "grab_offset": offset}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("ship_id") and data.has("ship_length")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	ship_drop_requested.emit(column, row, data)
