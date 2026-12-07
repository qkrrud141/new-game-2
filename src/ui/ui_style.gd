class_name UIStyle
## Shared look for buttons across the title, floor and table screens.


## Button plaque (tools/make_table_art.py): an iron frame with gold rivets and trim
## around an enamel face. The face sinks 2 px when pressed.
static func plaque_box(texture_path: String) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(texture_path)
	# Slices follow the art (2x): frame and trim around the face; pressed sinks 2 px.
	var pressed := texture_path.ends_with("_pressed.png")
	box.texture_margin_left = 8
	box.texture_margin_right = 8
	box.texture_margin_top = 10 if pressed else 8
	box.texture_margin_bottom = 8
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 10 if pressed else 8
	box.content_margin_bottom = 6 if pressed else 8
	return box
