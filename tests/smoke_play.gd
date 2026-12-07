extends SceneTree
## Headless play-through: floor -> table -> several poker hands -> back to the floor,
## then a forced bust to check the game-over path. Presses the real UI buttons.
## Run: godot --headless --path . --script res://tests/smoke_play.gd > play.log 2>&1
## Then: grep -nE "SCRIPT ERROR|^ERROR:" play.log   (no match = clean). Exit 1 if a step fails.

var failed := 0


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node_or_null("Game")
	_check(game != null, "Game autoload is present")
	if game == null:
		quit(1)
		return

	await _check_opening(game)

	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _frames(10)
	_check(current_scene != null and current_scene.name == "Floor2D", "floor scene loaded")
	# A script parse error still leaves a bare Floor2D node, so check the script actually ran.
	_check(current_scene != null and current_scene.get("player") != null, "floor script ran (player exists)")

	# Tap on the goblin's table: the player should walk over and sit down by itself.
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(400, 330)
	tap.global_position = tap.position
	root.push_input(tap, true)  # viewport coordinates; the headless window is only 64x64
	await _seconds(3.5)
	_check(current_scene != null and current_scene.name == "Table3D", "tap on a table walks there and sits down")
	if current_scene != null and current_scene.name == "Table3D":
		_check(current_scene._overlay.visible, "first visit: the dealer starts the tutorial")
		current_scene._overlay_next.pressed.emit()
		_check(current_scene._overlay_title.text.contains("2/"), "tutorial moves to the next page")
		current_scene._leave_button.pressed.emit()
		await _seconds(1.5)

	game.enter_table("goblin", Vector2(400, 420))
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Table3D", "switched to 3D table")
	_check(current_scene != null and current_scene.get("_dealer_root") != null, "the table has a dealer")
	_check(current_scene != null and str(current_scene._dealer_label.text).begins_with("딜러:"), "the dealer announces the deal")
	if current_scene._overlay.visible:
		current_scene._overlay_skip.pressed.emit()
	await _seconds(0.3)
	_check(not current_scene._overlay.visible, "tutorial can be skipped")

	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var hands := await _play_hands(rng, 12)
	print("SMOKE hands played: %d, soul chips now %d" % [hands, game.soul_chips])
	print("SMOKE notebook: ", game.notebook.summary("goblin"))
	_check(hands >= 1, "at least one hand resolved")

	var table: Node = current_scene
	table._leave_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Floor2D", "returned to 2D floor")

	# Bust on purpose: sit with 1 chip and go all in until the chips are gone.
	game.soul_chips = 1
	game.enter_table("rat", Vector2(880, 420))
	await _seconds(1.5)
	table = current_scene
	var guard := 0
	while game.soul_chips > 0 and guard < 40 and table.opp_stack > 0:
		guard += 1
		await _wait_for_turn_or_result(table)
		if table._result_panel.visible:
			if table._next_button.visible:
				table._next_button.pressed.emit()
			else:
				break
		elif not table._all_in_button.disabled:
			table._all_in_button.pressed.emit()
		elif not table._call_button.disabled:
			table._call_button.pressed.emit()
	await _wait_for_turn_or_result(table)
	print("SMOKE bust test: soul chips %d, opponent chips %d" % [game.soul_chips, table.opp_stack])
	table._leave_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Floor2D", "back on the floor after leaving or game over")

	# Climb: beat floor 1, walk onto the stairs by tapping them, reach floor 2.
	for id in game.floor_opponents():
		game.defeated[id] = true
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.0)
	var stairs_tap := InputEventMouseButton.new()
	stairs_tap.button_index = MOUSE_BUTTON_LEFT
	stairs_tap.pressed = true
	stairs_tap.position = Vector2(280, 40) * 4.0
	stairs_tap.global_position = stairs_tap.position
	root.push_input(stairs_tap, true)
	# The walk can start from anywhere on the floor (after a game over, from the entrance).
	for i in 30:
		await _seconds(0.5)
		if game.floor_number == 2 and current_scene != null and current_scene.name == "Floor2D" and current_scene.tables.size() > 0:
			break
	await _seconds(1.0)
	_check(game.floor_number == 2, "tapping the open stairs climbs to floor 2")
	_check(current_scene != null and current_scene.tables.has("mimic") and current_scene.tables.has("imp"), "floor 2 has the mimic and the imp")
	game.enter_table("imp", Vector2(224, 118))
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "OddEven3D" and current_scene.opp["id"] == "imp", "floor 2 opens the odd-even table with the imp")
	var odd_even: Node = current_scene
	_check(odd_even._overlay.visible, "the dealer explains odd-even the first time")
	odd_even._overlay_skip.pressed.emit()
	var total: int = odd_even.player_stack + odd_even.opp_stack
	var guessed := false
	var hid := false
	for i in 120:
		await _seconds(0.25)
		if odd_even.phase == odd_even.Phase.BET and odd_even.hider == 1 and not guessed:
			odd_even._odd_button.pressed.emit()
			guessed = true
		elif odd_even.phase == odd_even.Phase.BET and odd_even.hider == 0 and not hid:
			odd_even._on_hide(3)
			hid = true
		if guessed and hid and odd_even.phase == odd_even.Phase.BET:
			break
	_check(guessed and hid, "played a round guessing and a round hiding")
	_check(odd_even.player_stack + odd_even.opp_stack == total, "odd-even only moves chips between the two")
	_check(odd_even.round_no >= 3, "rounds alternate and keep going (round %d)" % odd_even.round_no)
	odd_even._stand_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Floor2D", "standing up returns to the floor")

	print("SMOKE done, %d failed checks" % failed)
	quit(1 if failed > 0 else 0)


func _play_hands(rng: RandomNumberGenerator, count: int) -> int:
	var table: Node = current_scene
	var resolved := 0
	var max_board := 0
	var guard := 0
	while resolved < count and guard < 200:
		guard += 1
		await _wait_for_turn_or_result(table)
		max_board = maxi(max_board, table.board.size())
		if table._result_panel.visible:
			resolved += 1
			if not table._next_button.visible:
				break
			table._next_button.pressed.emit()
			continue
		var options: Array = []
		for button in [table._fold_button, table._call_button, table._call_button, table._call_button, table._raise_button, table._all_in_button]:
			if not button.disabled:
				options.append(button)
		if options.is_empty():
			continue
		options[rng.randi_range(0, options.size() - 1)].pressed.emit()
	print("SMOKE most board cards seen in a hand: %d" % max_board)
	_check(max_board >= 3, "the dealer turned over the flop at least once")
	return resolved


func _check_opening(game: Node) -> void:
	game.story_seen = false
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(10)
	_check(current_scene != null and current_scene.name == "Title", "title screen loaded")
	_check(current_scene.get("_start_button") != null and current_scene._start_button.visible, "the title has a START sign")
	game.start_game()
	await _seconds(1.2)
	var opening: Node = current_scene
	_check(opening != null and opening.name == "Opening", "START on a new save plays the opening story")
	if opening == null or opening.name != "Opening":
		return
	_check(opening.index == 0 and opening.typing, "the first scene starts typing")
	await _seconds(0.4)
	var shown: int = opening._label.visible_characters
	_check(shown > 0 and shown < opening.current_text().length(), "the line is mid-typewriter after 0.4 s (%d chars)" % shown)
	_check(opening._skip_button.visible, "the skip control is on screen")
	_push_key(KEY_SPACE)
	await _frames(2)
	_check(not opening.typing and opening._label.visible_characters == -1, "first Space press completes the line")
	_check(opening.index == 0, "...and stays on the same scene")
	_push_key(KEY_ENTER)
	await _seconds(0.6)
	_check(opening.index == 1 and opening.typing, "Enter moves on to scene 2")
	_push_click()
	await _frames(2)
	_push_click()
	await _seconds(0.6)
	_check(opening.index == 2, "a click finishes the line and the next click moves on")
	_push_key(KEY_ESCAPE)
	await _seconds(1.6)
	_check(game.story_seen, "skipping marks the story as seen")
	_check(current_scene != null and current_scene.name == "Floor2D", "Esc skips to the first floor")
	game.story_seen = false  # keep the later checks independent of it

	# Second run: START goes straight in; rewatch from the title ends back on the title.
	game.story_seen = true
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(10)
	_check(current_scene.name == "Title", "back on the title")
	game.start_game()
	await _seconds(1.2)
	_check(current_scene != null and current_scene.name == "Floor2D", "once seen, START skips the opening")
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(10)
	game.replay_opening()
	await _seconds(1.2)
	_check(current_scene != null and current_scene.name == "Opening", "the title can replay the opening")
	current_scene.skip()
	await _seconds(1.6)
	_check(current_scene != null and current_scene.name == "Title", "a replay ends back on the title")
	game.story_seen = false
	game.opening_replay = false


func _push_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		root.push_input(event, true)


func _push_click() -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = Vector2(400, 300)
		event.global_position = event.position
		root.push_input(event, true)


## Waits in real time (headless frames run much faster than the game's timers).
func _wait_for_turn_or_result(table: Node) -> void:
	for i in 200:
		if table._result_panel.visible or not table._call_button.disabled:
			return
		await create_timer(0.05).timeout
	_check(false, "timed out waiting for the player's turn (10 s)")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _check(condition: bool, label: String) -> void:
	if condition:
		print("SMOKE ok: " + label)
	else:
		failed += 1
		push_error("SMOKE FAIL: " + label)
