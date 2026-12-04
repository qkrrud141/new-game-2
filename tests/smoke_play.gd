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
		elif table._exchange_row.visible and not table._keep_button.disabled:
			table._keep_button.pressed.emit()
		elif not table._all_in_button.disabled:
			table._all_in_button.pressed.emit()
		elif not table._call_button.disabled:
			table._call_button.pressed.emit()
	await _wait_for_turn_or_result(table)
	print("SMOKE bust test: soul chips %d, opponent chips %d" % [game.soul_chips, table.opp_stack])
	table._leave_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Floor2D", "back on the floor after leaving or game over")

	print("SMOKE done, %d failed checks" % failed)
	quit(1 if failed > 0 else 0)


func _play_hands(rng: RandomNumberGenerator, count: int) -> int:
	var table: Node = current_scene
	var resolved := 0
	var exchanges := 0
	var guard := 0
	while resolved < count and guard < 200:
		guard += 1
		await _wait_for_turn_or_result(table)
		if table._result_panel.visible:
			resolved += 1
			if not table._next_button.visible:
				break
			table._next_button.pressed.emit()
			continue
		if table._exchange_row.visible and not table._keep_button.disabled:
			exchanges += 1
			[table._swap1_button, table._swap2_button, table._keep_button][rng.randi_range(0, 2)].pressed.emit()
			continue
		var options: Array = []
		for button in [table._fold_button, table._call_button, table._call_button, table._raise_button, table._all_in_button]:
			if not button.disabled:
				options.append(button)
		if options.is_empty():
			continue
		options[rng.randi_range(0, options.size() - 1)].pressed.emit()
	print("SMOKE exchanges done: %d" % exchanges)
	_check(exchanges >= 1, "the exchange step happened")
	return resolved


## Waits in real time (headless frames run much faster than the game's timers).
func _wait_for_turn_or_result(table: Node) -> void:
	for i in 200:
		if table._result_panel.visible or not table._call_button.disabled:
			return
		if table._exchange_row.visible and not table._keep_button.disabled:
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
