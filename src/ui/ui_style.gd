class_name UIStyle
## Shared look for buttons across the title, floor and table screens.


## Demon-castle button plaque (tools/make_table_art.py): an iron frame with gold rivets,
## an enamel face and two bone horns. The face sinks 2 px when pressed.
static func plaque_box(texture_path: String) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(texture_path)
	# Slices follow the art (2x): horns and frame above the face, trim and frame below it.
	var pressed := texture_path.ends_with("_pressed.png")
	box.texture_margin_left = 12
	box.texture_margin_right = 12
	box.texture_margin_top = 18 if pressed else 16
	box.texture_margin_bottom = 8
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 16 if pressed else 14
	box.content_margin_bottom = 6 if pressed else 8
	return box
