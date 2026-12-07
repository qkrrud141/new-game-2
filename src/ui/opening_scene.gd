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
var _fx: CPUParticles2D


func _ready() -> void:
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
		_set_fx(OpeningStory.SCENES[i]["fx"])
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
		_set_fx(OpeningStory.SCENES[i]["fx"])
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
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_art = TextureRect.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	_fx = CPUParticles2D.new()
	_fx.position = Vector2(640, 720)
	_fx.emitting = false
	_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fx.emission_rect_extents = Vector2(640, 4)
	_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_fx)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	# A soft dark band under the text so the line reads on any picture.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.02, 0.05, 0.0))
	gradient.set_color(1, Color(0.03, 0.02, 0.05, 0.86))
	var band_texture := GradientTexture2D.new()
	band_texture.gradient = gradient
	band_texture.fill_from = Vector2(0, 0)
	band_texture.fill_to = Vector2(0, 1)
	var band := TextureRect.new()
	band.texture = band_texture
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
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
	_skip_button.text = "건너뛰기"
	_skip_button.flat = true
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.position = Vector2(1130, 16)
	_skip_button.size = Vector2(130, 36)
	_skip_button.add_theme_font_size_override("font_size", 16)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_skip_button.add_theme_color_override(state, COLOR_MUTED)
	_skip_button.add_theme_color_override("font_hover_color", COLOR_TEXT)
	_skip_button.modulate.a = 0.7
	_skip_button.pressed.connect(skip)
	_skip_button.mouse_entered.connect(func() -> void: _skip_button.modulate.a = 1.0)
	_skip_button.mouse_exited.connect(func() -> void: _skip_button.modulate.a = 0.7)
	add_child(_skip_button)


## Sparse specks drifting over the picture, set per scene (see OpeningStory.SCENES "fx").
func _set_fx(kind: String) -> void:
	_fx.emitting = false
	if kind == "":
		return
	_fx.amount = 36
	_fx.lifetime = 6.0
	_fx.preprocess = 6.0
	_fx.local_coords = false
	_fx.spread = 25.0
	_fx.scale_amount_min = 3.0
	_fx.scale_amount_max = 5.0
	_fx.color_ramp = null
	match kind:
		"ember":
			_fx.position = Vector2(640, 600)
			_fx.direction = Vector2(0.1, -1)
			_fx.gravity = Vector2.ZERO
			_fx.initial_velocity_min = 40.0
			_fx.initial_velocity_max = 110.0
			_fx.emission_rect_extents = Vector2(640, 4)
			_fx.color = Color("f7b13c")
		"mote":
			_fx.position = Vector2(640, 0)
			_fx.direction = Vector2(0, 1)
			_fx.spread = 12.0
			_fx.gravity = Vector2.ZERO
			_fx.initial_velocity_min = 14.0
			_fx.initial_velocity_max = 36.0
			_fx.emission_rect_extents = Vector2(260, 4)
			_fx.color = Color("fff3c4")
			_fx.scale_amount_min = 3.0
			_fx.scale_amount_max = 4.0
		_:
			_fx.position = Vector2(640, 420)
			_fx.direction = Vector2(1, -0.2)
			_fx.spread = 40.0
			_fx.gravity = Vector2.ZERO
			_fx.initial_velocity_min = 6.0
			_fx.initial_velocity_max = 16.0
			_fx.emission_rect_extents = Vector2(640, 200)
			_fx.color = Color(0.93, 0.8, 0.6, 0.6)
			_fx.scale_amount_min = 2.0
			_fx.scale_amount_max = 3.0
	_fx.restart()
	_fx.emitting = true
