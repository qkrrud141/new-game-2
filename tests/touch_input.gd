extends SceneTree
## Phone input check: real touch events (InputEventScreenTouch / ScreenDrag through Input,
## the way Android delivers them) must press buttons and drag-scroll the rules card.
## Uses the phone layout (Game.touch_ui) and pretends the screen is a touchscreen.
## Run: xvfb-run -a -s "-screen 0 2400x1080x24" godot --path . --rendering-driver opengl3 --resolution 2400x1080 --script res://tests/touch_input.gd
## (also works with --headless). Exit code 1 when anything fails.

var game: Node
var failures := 0


func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	game.touch_ui = true
	# Desktop has no touchscreen; this makes ScrollContainer treat drags as on a phone.
	Input.emulate_touch_from_mouse = true
	Input.emulate_mouse_from_touch = true
	Engine.time_scale = 1.0
	await _table_rules_scroll()
	await _rest_rules_scroll()
	print("TOUCH done, failures: %d" % failures)
	quit(1 if failures > 0 else 0)


func _table_rules_scroll() -> void:
	game.game_over()
	await _seconds(1.3)
	game.last_message = ""
	for id in ["goblin", "rat", "mimic", "imp"]:
		game.mark_defeated(id)
	game.floor_number = 3
	game.soul_chips = 150
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	game.tutorial_done = {}
	game.enter_table("armor", Vector2(96, 122))
	var table: Node = null
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.get("_overlay") != null and current_scene.get("_rules_button") != null:
			table = current_scene
			break
	_check(table != null, "blackjack table opens")
	if table == null:
		return
	await _seconds(1.0)
	# Tutorial card: tap 다음 with a finger.
	var title_before: String = table._overlay_title.text
	await _tap(table._overlay_next)
	_check(table._overlay_title.text != title_before, "tutorial 다음 works by touch ('%s')" % table._overlay_title.text)
	await _tap(table._overlay_skip)
	await _seconds(2.0)
	_check(not table._overlay.visible, "tutorial 설명 건너뛰기 works by touch")
	# Rules by touch, then a long page that has to scroll.
	await _tap(table._rules_button)
	await _seconds(0.3)
	_check(table._overlay.visible, "족보·규칙 opens by touch")
	var long := ""
	for i in 40:
		long += "%d. 손가락으로 끌어서 내려 보는 긴 규칙 줄입니다.\n" % (i + 1)
	table._set_overlay_body(long)
	await _seconds(0.2)
	var scroll: ScrollContainer = table._overlay_scroll
	await _drag(scroll.get_global_rect().get_center() + Vector2(0, 100), Vector2(0, -220))
	_check(scroll.scroll_vertical > 60, "rules card scrolls by finger drag (scroll %d)" % scroll.scroll_vertical)
	# Buttons under the card must not take a tap.
	var pressed := [false]
	table._fold_button.pressed.connect(func() -> void: pressed[0] = true, CONNECT_ONE_SHOT)
	await _tap(table._fold_button, false)
	_check(not pressed[0], "game button under the card ignores a tap")
	await _tap(table._overlay_close if table._overlay_close.visible else table._overlay_next)
	await _seconds(0.3)
	_check(not table._overlay.visible, "rules card closes by touch")
	table._leave()
	await _seconds(1.5)


func _rest_rules_scroll() -> void:
	game.game_over()
	await _seconds(0.8)
	game.floor_number = 5
	game.soul_chips = 200
	game.tutorial_done = {}
	change_scene_to_file(game.floor_scene())
	await _seconds(2.0)
	game.enter_rest_game("horse", Vector2(84, 98))
	var screen: Node = null
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.name == "RestGames" and current_scene.get("board") != null:
			screen = current_scene
			break
	_check(screen != null, "rest game opens")
	if screen == null:
		return
	await _seconds(0.8)
	var long := ""
	for i in 40:
		long += "%d. 휴식층 규칙도 손가락으로 끌어 내립니다.\n" % (i + 1)
	screen._overlay_text.text = long
	screen._overlay_scroll.custom_minimum_size.y = screen.OVERLAY_TEXT_MAX
	screen._overlay.visible = true
	await _seconds(0.3)
	var scroll: ScrollContainer = screen._overlay_scroll
	await _drag(scroll.get_global_rect().get_center() + Vector2(0, 60), Vector2(0, -160))
	_check(scroll.scroll_vertical > 40, "rest rules scroll by finger drag (scroll %d)" % scroll.scroll_vertical)


## Canvas point (1280x720) to window pixels, through the stretch/letterbox transform.
func _to_window(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = down
	e.position = _to_window(at)
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func _tap(b: Control, must_press: bool = true) -> void:
	if b == null or not is_instance_valid(b):
		_check(false, "tap target missing")
		return
	var got := [false]
	var mark := func() -> void: got[0] = true
	if b is BaseButton:
		(b as BaseButton).pressed.connect(mark, CONNECT_ONE_SHOT)
	var at := b.get_global_rect().get_center()
	await _touch(at, true)
	await _touch(at, false)
	if b is BaseButton and is_instance_valid(b):
		if must_press:
			_check(got[0], "tap on '%s' presses it" % (b as BaseButton).text)
		if (b as BaseButton).pressed.is_connected(mark):
			(b as BaseButton).pressed.disconnect(mark)


func _drag(from: Vector2, by: Vector2) -> void:
	await _touch(from, true)
	var steps := 12
	for i in range(1, steps + 1):
		var e := InputEventScreenDrag.new()
		e.index = 0
		var p := from + by * (float(i) / steps)
		e.position = _to_window(p)
		e.relative = _to_window(by / steps) - _to_window(Vector2.ZERO)
		Input.parse_input_event(e)
		await process_frame
	await _touch(from + by, false)
	await _seconds(0.3)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("TOUCH ok: ", what)
	else:
		failures += 1
		print("TOUCH FAIL: ", what)


func _seconds(s: float) -> void:
	await create_timer(s).timeout
