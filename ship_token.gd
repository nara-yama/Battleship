extends Button

var ship_id := -1
var ship_length := 0
var ship_texture: Texture2D


func configure(id: int, ship_name: String, length: int, texture: Texture2D = null) -> void:
	ship_id = id
	ship_length = length
	ship_texture = texture
	text = "%s   (%d cells)" % [ship_name, length]
	custom_minimum_size = Vector2(220, 46)
	add_to_group("ship_tokens")


func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview: Control
	if ship_texture != null:
		var image_preview := TextureRect.new()
		image_preview.texture = ship_texture
		image_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image_preview.size = Vector2(ship_length * 28, 28)
		preview = image_preview
	else:
		var text_preview := Label.new()
		text_preview.text = "■ ".repeat(ship_length).strip_edges()
		text_preview.add_theme_color_override("font_color", Color("65d6d0"))
		text_preview.add_theme_font_size_override("font_size", 22)
		preview = text_preview
	set_drag_preview(preview)
	return {"ship_id": ship_id, "ship_length": ship_length, "from_board": false, "grab_offset": 0}
