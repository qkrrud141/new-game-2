class_name RestUI
## Small UI helpers shared by the rest-floor screen and its four boards (same look as the tables).

const TABLE_ART := "res://assets/table/"
const ART := "res://assets/rest/"
const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_BRASS := Color("d4a24c")
const COLOR_GOLD := Color("f0c66e")
const COLOR_RED := Color("e2553a")
const COLOR_LOSS := Color("c98a7a")


static func tex(name: String) -> Texture2D:
	return load(ART + name + ".png")


static func label(parent: Control, font_size: int, color: Color, text: String = "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", Game.font_px(font_size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func outlined(l: Label, size: int = 8) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.06))
	l.add_theme_constant_override("outline_size", size)
	return l


static func picture(parent: Control, texture: Texture2D, at: Vector2, size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = at
	rect.size = size
	parent.add_child(rect)
	return rect


static func skin(name: String, content: int = 9) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(TABLE_ART + name + ".png")
	box.set_texture_margin_all(12)
	box.set_content_margin_all(content)
	return box


static func flat(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box


static func button(parent: Control, text: String, variant: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Game.tap_size(min_size)
	b.add_theme_font_size_override("font_size", 20)
	var fg := Color("231a24") if variant == "brass" else COLOR_TEXT
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.45))
	var art := TABLE_ART + "btn_" + variant
	b.add_theme_stylebox_override("normal", UIStyle.plaque_box(art + ".png"))
	b.add_theme_stylebox_override("hover", UIStyle.plaque_box(art + ".png"))
	b.add_theme_stylebox_override("pressed", UIStyle.plaque_box(art + "_pressed.png"))
	b.add_theme_stylebox_override("disabled", UIStyle.plaque_box(art + "_disabled.png"))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	parent.add_child(b)
	return b
