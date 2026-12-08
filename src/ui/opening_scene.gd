extends Control
## The opening story: six pictures, each with a line or two typed out at the bottom.
## Click, Space or Enter: finish the line being typed, then go to the next scene.
## "건너뛰기" (top right) or Esc: skip everything. Ends by calling Game.finish_opening().
## Story text and picture list: src/core/opening_story.gd.

signal finished(skipped: bool)

const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_GOLD := Color("f0c66e")

## Tests set this to false (no scene change at the end) and transition_time to 0 (no fades).
var exit_on_finish := true
var transition_time := 0.22

var index := 0
var typing := false
var done := false
var skipped := false

var _elapsed := 0.0
var _busy := false
var _text := ""
var _art: TextureRect
var _label: Label
var _marker: Label
var _skip_button: Button
var _fade: ColorRect


func _ready() -> void:
	Game.play_music("opening")
	_build_ui()
	_show_scene(0, true)


func _process(delta: float) -> void:
	if typing:
		_elapsed += delta
		_label.visible_characters = OpeningStory.visible_count(_text, _elapsed)
		if _label.visible_characters >= _text.length():
			_complete_line()
	if _marker.visible:
		_marker.modulate.a = 0.45 + 0.4 * sin(Time.get_ticks_msec() * 0.006)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_ESCAPE:
				skip()
				_consume()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				advance()
				_consume()
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		advance()
		_consume()


# ---------------------------------------------------------------- flow

func _consume() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## First press finishes the typing; the next one moves on (after the last scene it ends the story).
func advance() -> void:
	if done or _busy:
		return
	if typing:
		_complete_line()
	elif index + 1 < OpeningStory.scene_count():
		_show_scene(index + 1, false)
	else:
		_finish(false)


## Skips the whole story from anywhere.
func skip() -> void:
	if done:
		return
	_finish(true)


func current_text() -> String:
	return _text


func _complete_line() -> void:
	typing = false
	_label.visible_characters = -1
	_marker.visible = true


func _show_scene(i: int, first: bool) -> void:
	index = i
	_text = OpeningStory.scene_text(i)
	_elapsed = 0.0
	_marker.visible = false
	_label.text = _text
	_label.visible_characters = 0
	typing = true
	var texture: Texture2D = load(OpeningStory.SCENES[i]["image"])
	if transition_time <= 0.0:
		_art.texture = texture
		_fade.color.a = 0.0
		return
	# Fade through black: out (unless it is the first picture), swap, then in while the typing starts.
	_busy = not first
	typing = false
	var tween := create_tween()
	if not first:
		tween.tween_property(_fade, "color:a", 1.0, transition_time)
	else:
		_fade.color.a = 1.0
	tween.tween_callback(func() -> void:
		_art.texture = texture
		_busy = false
		typing = true)
	tween.tween_property(_fade, "color:a", 0.0, transition_time * 1.6)


func _finish(was_skipped: bool) -> void:
	done = true
	skipped = was_skipped
	typing = false
	finished.emit(was_skipped)
	if exit_on_finish:
		Game.finish_opening()


# ---------------------------------------------------------------- look

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_art = TextureRect.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 320x180 art is shown 4x (1280x720) with nearest-neighbour, no smoothing.
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	# A flat dark band under the text so the line reads on any picture (no soft falloff).
	# The band starts at y=470 of 720, which is y=118 of the 320x180 art.
	var band := ColorRect.new()
	band.color = Color(0.03, 0.02, 0.05, 0.86)
	band.position = Vector2(0, 470)
	band.size = Vector2(1280, 250)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)

	_label = Label.new()
	_label.position = Vector2(100, 568)
	_label.size = Vector2(1080, 110)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", COLOR_TEXT)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("shadow_offset_y", 2)
	_label.add_theme_constant_override("line_spacing", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	# A tiny gold triangle shows the line is complete.
	_marker = Label.new()
	_marker.text = "▼"
	_marker.position = Vector2(1200, 668)
	_marker.size = Vector2(40, 30)
	_marker.add_theme_font_size_override("font_size", 16)
	_marker.add_theme_color_override("font_color", COLOR_GOLD)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.visible = false
	add_child(_marker)

	_skip_button = Button.new()
	_skip_button.text = "건너뛰기 ▶"
	_skip_button.flat = true
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.position = Vector2(1110, 14)
	_skip_button.size = Game.tap_size(Vector2(150, 44))
	_skip_button.add_theme_font_size_override("font_size", 19)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_skip_button.add_theme_color_override(state, COLOR_TEXT)
	_skip_button.add_theme_color_override("font_hover_color", COLOR_GOLD)
	# Outlined so it stays readable on the bright scenes (fire, the goddess's light).
	_skip_button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_skip_button.add_theme_constant_override("outline_size", 6)
	_skip_button.modulate.a = 0.9
	_skip_button.pressed.connect(skip)
	_skip_button.mouse_entered.connect(func() -> void: _skip_button.modulate.a = 1.0)
	_skip_button.mouse_exited.connect(func() -> void: _skip_button.modulate.a = 0.9)
	add_child(_skip_button)
