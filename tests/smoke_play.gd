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

	game.soul_chips = maxi(game.soul_chips, 60)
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
	if table.player_stack > 0 and table.opp_stack > 0:
		_check(not table._result_panel.visible, "the result card stays down between hands")
		# Wait until it's a moment the player can stand up (their turn, or the pause after a hand).
		for i in 80:
			if table._get_up_button.visible and not table._get_up_button.disabled:
				break
			await create_timer(0.05).timeout
		_check(table._get_up_button.visible and not table._get_up_button.disabled, "can stand up between hands")
		await _check_result_fits(table)
		table._result_panel.visible = false
		table._get_up_button.visible = true
		table._get_up_button.disabled = false
		table._get_up_button.pressed.emit()
	else:
		_check(table._result_panel.visible, "the result card appears when the match ends")
		await _check_result_fits(table)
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
	odd_even._get_up_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Floor2D", "standing up returns to the floor")

	print("SMOKE done, %d failed checks" % failed)
	quit(1 if failed > 0 else 0)


func _play_hands(rng: RandomNumberGenerator, count: int) -> int:
	var table: Node = current_scene
	var game: Node = root.get_node("Game")
	var start := int(game.hands_played.get("holdem", 0))
	# Fold the first hand: that cannot end the match, so we always see the mid-match pause.
	await _wait_for_turn_or_result(table)
	if not table._fold_button.disabled:
		table._fold_button.pressed.emit()
	await _wait_for_turn_or_result(table)
	_check(int(game.hands_played.get("holdem", 0)) > start, "folded the first hand")
	if table.player_stack > 0 and table.opp_stack > 0:
		_check(not table._result_panel.visible, "no result card after a folded hand")
	var last := start
	var max_board := 0
	var guard := 0
	while last - start < count and guard < 200:
		guard += 1
		await _wait_for_turn_or_result(table)
		max_board = maxi(max_board, table.board.size())
		var now := int(game.hands_played.get("holdem", 0))
		if now > last:
			# A hand just finished. The big result card should stay down unless the match ended.
			if table.player_stack > 0 and table.opp_stack > 0:
				_check(not table._result_panel.visible, "no result card after hand %d" % now)
			last = now
			if table._result_panel.visible:
				break
			continue
		if table._result_panel.visible:
			break
		var options: Array = []
		for button in [table._fold_button, table._call_button, table._call_button, table._call_button, table._raise_button, table._all_in_button]:
			if not button.disabled:
				options.append(button)
		if options.is_empty():
			continue
		options[rng.randi_range(0, options.size() - 1)].pressed.emit()
	print("SMOKE most board cards seen in a hand: %d" % max_board)
	_check(max_board >= 3, "the dealer turned over the flop at least once")
	return last - start


## The result card (and its buttons) stays on screen however much text it has.
func _check_result_fits(table: Node) -> void:
	var view: Rect2 = table._ui.get_global_rect()
	for lines in [2, 10, 30]:
		var text := ""
		for i in lines:
			text += "결과 줄 %d: 고블린 계산원의 칩을 모두 땄다! 현상금 +8 · 악명 +3\n" % (i + 1)
		table._show_result(text.strip_edges(), false)
		await _frames(3)
		var panel: Rect2 = table._result_panel.get_global_rect()
		_check(view.encloses(panel), "a %d-line result card fits the screen (%s in %s)" % [lines, panel, view])
		_check(view.encloses(table._leave_button.get_global_rect()),
			"its leave button stays on screen with %d lines" % lines)
		_check(not table._get_up_button.visible, "the stand-up button hides under the result card")


## Waits in real time (headless frames run much faster than the game's timers).
func _wait_for_turn_or_result(table: Node) -> void:
	var game: Node = root.get_node("Game")
	var start_hands := int(game.hands_played.get("holdem", 0))
	for i in 500:
		if table._result_panel.visible or not table._call_button.disabled:
			return
		if int(game.hands_played.get("holdem", 0)) > start_hands:
			return
		await create_timer(0.05).timeout
	_check(false, "timed out waiting for the player's turn (25 s)")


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
