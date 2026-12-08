extends Node3D
## Floor 5 mini-game screen, a 3D table scene like floors 1-3 (room from RestWorld). Game.current_opponent_id says which booth the player sat at
## ("horse", "slots", "dice", "scratch"). This screen owns the soul chips, the bet (1..cap) and
## the UI overlay; the board (src/rest/*_board.gd) builds and plays its game in the room.

const BOARDS := {
	"horse": preload("res://src/rest/horse_board.gd"),
	"slots": preload("res://src/rest/slot_board.gd"),
	"dice": preload("res://src/rest/dice_board.gd"),
	"scratch": preload("res://src/rest/scratch_board.gd"),
}
const UI_FONT := preload("res://assets/fonts/NotoSansKR-Subset.otf")
const SFX := {
	"deal": preload("res://assets/sfx/deal.wav"),
	"flip": preload("res://assets/sfx/flip.wav"),
	"chip": preload("res://assets/sfx/chip.wav"),
	"knock": preload("res://assets/sfx/knock.wav"),
	"win": preload("res://assets/sfx/win.wav"),
	"lose": preload("res://assets/sfx/lose.wav"),
	"tick": preload("res://assets/sfx/tick.wav"),
}

var game_id := "horse"
var board: Node
var world := RestWorld.new()
var bet := 1
var rng := RandomNumberGenerator.new()
## Chips won or lost since sitting down (for the message back on the floor).
var session_net := 0
var rounds := 0

var _round_cost := 0
var _chips_label: Label
var _bet_label: Label
var _cap_label: Label
var _minus: Button
var _plus: Button
var _leave_button: Button
var _actions_box: HBoxContainer
var _action_buttons := {}
var _result_label: Label
var _result_line: Label
var _result_tween: Tween
var _overlay: Control
var _overlay_title: Label
var _overlay_text: Label
var _overlay_scroll: ScrollContainer
## Tallest the rules text gets before it scrolls inside its card.
const OVERLAY_TEXT_MAX := 380.0
var _sfx: AudioStreamPlayer
var _ui: Control
var _ending := false


var _arrive_chips := 1

func _ready() -> void:
	rng.randomize()
	game_id = Game.current_opponent_id if BOARDS.has(Game.current_opponent_id) else "horse"
	bet = RestFloor.clamp_bet(1, Game.soul_chips)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	world.build(self)

	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var theme_res := Theme.new()
	theme_res.default_font = UI_FONT
	theme_res.default_font_size = 18
	_ui.theme = theme_res
	layer.add_child(_ui)
	_build_top()
	var board_ui := Control.new()
	board_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(board_ui)

	board = BOARDS[game_id].new()
	board.rng = rng
	board.world = world
	board.ui = board_ui
	if game_id == "scratch":
		board.free_available = not Game.has_meta(_free_key())
	add_child(board)
	var pose: Array = board.camera_pose()
	world.set_camera(pose[0], pose[1])
	world.set_lamp(board.lamp_at())
	board.finished.connect(_on_finished)
	board.actions_changed.connect(_refresh)
	board.sound.connect(_play)
	board.request_action.connect(_on_action)
	_build_result()
	_build_bottom()
	_build_overlay()
	_refresh()
	Game.play_music("table")
	# Floor 5 has no monster: the tension track swaps in when the soul chips drop under 25%
	# of what the player sat down with (Game.set_tension_layer, crossfade on this floor).
	_arrive_chips = maxi(Game.soul_chips, 1)
	Game.set_tension_layer(false)
	if not Game.tutorial_done.get("rest_" + game_id, false):
		_show_rules()


func _process(delta: float) -> void:
	world.animate(delta)


func _free_key() -> String:
	return RestFloor.free_ticket_key(Game.runs, Game.floor_number)


# ---------------------------------------------------------------- layout

func _build_top() -> void:
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", RestUI.skin("panel_dark"))
	tag.position = Vector2(16, 12)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(tag)
	RestUI.label(tag, 15, RestUI.COLOR_BRASS, "마왕성 %d층 · %s" % [Game.floor_number, Game.floor_data().get("area", "휴식층")])
	# The game name sits on a dark plate so it stays readable over bright props (slot lights).
	var title_box := CenterContainer.new()
	title_box.position = Vector2(390, 10)
	title_box.size = Vector2(500, 52)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(title_box)
	var title_plate := PanelContainer.new()
	title_plate.add_theme_stylebox_override("panel", RestUI.skin("panel_dark", 8))
	title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(title_plate)
	var title := RestUI.outlined(RestUI.label(title_plate, 28, RestUI.COLOR_GOLD, RestFloor.GAME_NAMES[game_id]))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var music := RestUI.button(_ui, Game.music_button_text(), "dark", Vector2(130, 48))
	music.position = Vector2(1000, 12)
	music.pressed.connect(func() -> void:
		Game.toggle_music()
		music.text = Game.music_button_text())
	var rules := RestUI.button(_ui, "규칙", "dark", Vector2(110, 48))
	rules.position = Vector2(1146, 12)
	rules.pressed.connect(_show_rules)


func _build_result() -> void:
	_result_label = RestUI.outlined(RestUI.label(_ui, 38, RestUI.COLOR_GOLD, ""), 10)
	_result_label.position = Vector2(340, 514)
	_result_label.size = Vector2(600, 50)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_line = RestUI.outlined(RestUI.label(_ui, 18, RestUI.COLOR_TEXT, ""), 6)
	_result_line.position = Vector2(340, 578)
	_result_line.size = Vector2(600, 28)
	_result_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_bottom() -> void:
	# Left: soul chips.
	var chips_panel := PanelContainer.new()
	chips_panel.add_theme_stylebox_override("panel", RestUI.skin("panel_dark", 12))
	chips_panel.position = Vector2(16, 622)
	chips_panel.custom_minimum_size = Vector2(250, 0)
	chips_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(chips_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_panel.add_child(row)
	var chip := TextureRect.new()
	chip.texture = load("res://assets/sprites/chip_icon.png")
	chip.custom_minimum_size = Vector2(28, 28)
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(chip)
	_chips_label = RestUI.label(row, 22, RestUI.COLOR_TEXT, "")

	# Centre: the bet, stepped 1..cap.
	_minus = RestUI.button(_ui, "-", "dark", Vector2(60, 60))
	_minus.position = Vector2(478, 616)
	_minus.add_theme_font_size_override("font_size", 28)
	_minus.pressed.connect(_step_bet.bind(-1))
	_bet_label = RestUI.outlined(RestUI.label(_ui, 26, RestUI.COLOR_GOLD, ""), 6)
	_bet_label.position = Vector2(540, 618)
	_bet_label.size = Vector2(200, 40)
	_bet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bet_label.pivot_offset = Vector2(100, 20)
	_plus = RestUI.button(_ui, "+", "dark", Vector2(60, 60))
	_plus.position = Vector2(742, 616)
	_plus.add_theme_font_size_override("font_size", 28)
	_plus.pressed.connect(_step_bet.bind(1))
	_cap_label = RestUI.outlined(RestUI.label(_ui, 16, RestUI.COLOR_TEXT, "한 판 최대 %d칩" % RestFloor.BET_CAP), 6)
	_cap_label.position = Vector2(540, 656)
	_cap_label.size = Vector2(200, 24)
	_cap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Right: the game's action buttons, then stand up.
	_actions_box = HBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 10)
	_actions_box.alignment = BoxContainer.ALIGNMENT_END
	_actions_box.position = Vector2(830, 614)
	_actions_box.size = Vector2(434, 66)
	_ui.add_child(_actions_box)
	_leave_button = RestUI.button(_actions_box, "일어나기", "dark", Vector2(124, 64))
	_leave_button.pressed.connect(_leave)


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	_ui.add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", RestUI.skin("panel", 26))
	card.custom_minimum_size = Vector2(620, 0)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	_overlay_title = RestUI.label(column, 26, RestUI.COLOR_GOLD, "")
	# Long rules scroll inside the card instead of running off the screen.
	_overlay_scroll = ScrollContainer.new()
	_overlay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_overlay_scroll.custom_minimum_size = Vector2(568, 0)
	column.add_child(_overlay_scroll)
	_overlay_text = RestUI.label(_overlay_scroll, 18, RestUI.COLOR_TEXT, "")
	_overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_text.custom_minimum_size = Vector2(560, 0)
	var ok := RestUI.button(column, "알겠어", "brass", Vector2(150, 56))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(_close_rules)


# ---------------------------------------------------------------- flow

func _show_rules() -> void:
	_overlay_title.text = "딜러: %s" % RestFloor.GAME_NAMES[game_id]
	var lines: Array = board.rules().duplicate()
	lines.append("판돈은 한 판에 %d~%d칩." % [RestFloor.BET_MIN, RestFloor.BET_CAP])
	_overlay_text.text = "\n".join(lines)
	_overlay_scroll.custom_minimum_size.y = OVERLAY_TEXT_MAX
	_overlay_scroll.scroll_vertical = 0
	_overlay.visible = true
	_fit_rules.call_deferred()


## Shrinks the text box to the laid-out text (up to the cap; past it the text scrolls).
func _fit_rules() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_overlay_scroll.custom_minimum_size.y = minf(_overlay_text.size.y + 2.0, OVERLAY_TEXT_MAX)


func _close_rules() -> void:
	_overlay.visible = false
	Game.tutorial_done["rest_" + game_id] = true
	Game.save_meta()


func _step_bet(direction: int) -> void:
	if board.locked():
		return
	var want := bet + direction
	if direction > 0 and RestFloor.over_cap(want):
		_flash_cap()
		return
	var next := RestFloor.clamp_bet(want, Game.soul_chips)
	if next == bet and direction > 0:
		_flash_cap()
		return
	bet = next
	_play("chip")
	_refresh()


## The bet hit the per-round limit: the number shakes and the cap line lights up.
func _flash_cap() -> void:
	_play("knock")
	_cap_label.text = "한 판 최대 %d칩까지!" % RestFloor.BET_CAP
	_cap_label.add_theme_color_override("font_color", RestUI.COLOR_RED)
	_cap_label.add_theme_font_size_override("font_size", 17)
	var tween := create_tween()
	for k in 4:
		tween.tween_property(_bet_label, "position:x", 540.0 + (8.0 if k % 2 == 0 else -8.0), 0.04)
	tween.tween_property(_bet_label, "position:x", 540.0, 0.04)
	tween.tween_interval(1.4)
	tween.tween_callback(func() -> void:
		_cap_label.text = "한 판 최대 %d칩" % RestFloor.BET_CAP
		_cap_label.add_theme_font_size_override("font_size", Game.font_px(15))
		_cap_label.add_theme_color_override("font_color", RestUI.COLOR_MUTED))


func _on_action(id: String) -> void:
	if _ending or _overlay.visible or board.action_disabled(id):
		return
	var price: int = board.cost(bet, id)
	if price > Game.soul_chips:
		return
	if price > 0:
		Game.soul_chips -= price
		_round_cost += price
		_play("chip")
	_hide_result()
	board.act(bet, id)
	_refresh()


func _on_finished(payout: int, line: String) -> void:
	Game.soul_chips += payout
	Game.set_tension_layer(Game.soul_chips * 4 < _arrive_chips)
	var net := payout - _round_cost
	_round_cost = 0
	session_net += net
	rounds += 1
	Game.note_chips()
	_show_result(net, line)
	_play("win" if net > 0 else ("lose" if net < 0 else "tick"))
	bet = RestFloor.clamp_bet(bet, Game.soul_chips)
	_refresh()
	if Game.soul_chips <= 0:
		_ending = true
		await get_tree().create_timer(1.6).timeout
		if Game.try_revive():
			_ending = false
			_show_result(0, "질긴 영혼! 칩 %d개로 버틴다" % Game.soul_chips)
			bet = RestFloor.clamp_bet(1, Game.soul_chips)
			_refresh()
		else:
			Game.game_over()


func _show_result(net: int, line: String) -> void:
	if _result_tween and _result_tween.is_valid():
		_result_tween.kill()
	if net > 0:
		_result_label.text = "+%d" % net
		_result_label.add_theme_color_override("font_color", RestUI.COLOR_GOLD)
	elif net < 0:
		_result_label.text = "-%d" % -net
		_result_label.add_theme_color_override("font_color", RestUI.COLOR_LOSS)
	else:
		_result_label.text = "본전"
		_result_label.add_theme_color_override("font_color", RestUI.COLOR_TEXT)
	_result_line.text = line
	_result_label.modulate.a = 1.0
	_result_line.modulate.a = 1.0
	_result_label.scale = Vector2.ONE * 0.6
	_result_label.pivot_offset = Vector2(300, 25)
	_result_tween = create_tween()
	_result_tween.tween_property(_result_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_result_tween.tween_interval(3.0)
	_result_tween.tween_property(_result_label, "modulate:a", 0.0, 0.5)
	_result_tween.parallel().tween_property(_result_line, "modulate:a", 0.0, 0.5)


func _hide_result() -> void:
	if _result_tween and _result_tween.is_valid():
		_result_tween.kill()
	_result_label.text = ""
	_result_line.text = ""


func _refresh() -> void:
	_chips_label.text = "영혼 칩 %d" % Game.soul_chips
	var free: bool = game_id == "scratch" and board.free_available and board.ticket.is_empty()
	if game_id == "scratch":
		_bet_label.text = "공짜 1장" if free else "한 장 %d칩" % (board.price if not board.ticket.is_empty() else bet)
	else:
		_bet_label.text = "판돈 %d칩" % bet
	var locked: bool = board.locked() or _ending
	_minus.disabled = locked or free or bet <= RestFloor.BET_MIN
	_plus.disabled = locked or free
	_leave_button.disabled = locked
	# Rebuild the action buttons when the board's set changes (scratch: buy <-> scratch all).
	var wanted: Array = board.actions()
	var ids: Array = []
	for a in wanted:
		ids.append(a["id"])
	if ids != _action_buttons.keys():
		for id in _action_buttons:
			_action_buttons[id].queue_free()
		_action_buttons.clear()
		for a in wanted:
			var b := RestUI.button(_actions_box, a["text"], a["variant"], Vector2(150, 64))
			b.pressed.connect(_on_action.bind(a["id"]))
			_actions_box.move_child(b, _actions_box.get_child_count() - 2)
			_action_buttons[a["id"]] = b
	for a in wanted:
		var b: Button = _action_buttons[a["id"]]
		b.text = a["text"]
		b.disabled = _ending or board.action_disabled(a["id"]) or board.cost(bet, a["id"]) > Game.soul_chips
	if game_id == "scratch" and Game.has_meta(_free_key()) == false and not board.free_available:
		Game.set_meta(_free_key(), true)


func _leave() -> void:
	if board.locked() or _ending:
		return
	var name: String = RestFloor.GAME_NAMES[game_id]
	var message := "%s: 영혼 칩 %s" % [name, ("+%d" % session_net) if session_net > 0 else ("%d" % session_net if session_net < 0 else "본전")]
	if rounds == 0:
		message = ""
	Game.leave_rest_game(message)


func _play(key: String) -> void:
	if not SFX.has(key):
		return
	_sfx.stream = SFX[key]
	_sfx.play()
