extends SceneTree
## Mock-up screenshots of floor 3 (blackjack) for review. Needs a display or xvfb.
## Run: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor3.gd -- <out_dir>
## Hands are dealt from a stacked deck (Blackjack.stacked) so every screen shows up.

var out_dir := "user://shots_floor3"
var game: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	game = root.get_node("Game")
	game.game_over()
	game.last_message = ""
	for id in ["goblin", "rat", "mimic", "imp"]:
		game.mark_defeated(id)
	game.floor_number = 3
	game.soul_chips = 60

	# The floor, standing next to the armor's table.
	game.player_floor_position = Vector2(96, 92) + Vector2(0, 30)
	game.has_floor_position = true
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(2.6)
	_shot("01_floor3_map.png")

	# First visit: the dealer explains blackjack.
	game.enter_table("armor", Vector2(96, 122))
	var table: Node = await _table("Blackjack3D")
	table.game.stacked = _cards([[9, 0], [7, 1], [2, 2], [13, 3], [10, 1]])
	await _seconds(0.8)
	_shot("02_tutorial_rules.png")
	table._overlay_next.pressed.emit()
	table._overlay_next.pressed.emit()
	table._overlay_next.pressed.emit()
	await _seconds(0.3)
	_shot("03_tutorial_buttons.png")
	table._overlay_next.pressed.emit()
	await _seconds(0.3)
	_shot("04_tutorial_mind_games.png")
	table._overlay_next.pressed.emit()
	await _seconds(0.75)
	_shot("05_table_dealing.png")

	# Hand 1: 11 against a face-up king. Double and surrender are open.
	await _wait(func() -> bool: return table._player_can_act())
	await _seconds(1.0)
	_shot("06_hand_double_surrender.png")
	table._use_companion("goblin")
	await _seconds(0.4)
	_shot("07_companion_goblin_odds.png")
	table._use_companion("rat")
	await _seconds(0.5)
	_shot("08_companion_rat_peek.png")
	table._double_button.pressed.emit()
	await _wait(func() -> bool: return table._reveal_label.visible or table._result_panel.visible)
	await _seconds(0.5)
	_shot("09_showdown_double_won.png")
	await _wait(func() -> bool: return table._result_panel.visible)
	await _seconds(1.8)
	_shot("10_result.png")

	# Hand 2: the armor gets 11 and may double; its double card makes 14 (a bluff).
	# Retry until it doubles and its habit shows (both are chances, not certainties).
	var shown := false
	for attempt in 12:
		table.game.stacked = _cards([[10, 0], [6, 1], [8, 2], [5, 3], [3, 2]])
		table._next_button.pressed.emit()
		await _wait(func() -> bool: return table._player_can_act())
		await _seconds(0.3)
		table._stand_button.pressed.emit()
		await _wait(func() -> bool: return table.monster_doubled or table._result_panel.visible)
		if not table.monster_doubled:
			await _wait(func() -> bool: return table._result_panel.visible)
			continue
		await _wait(func() -> bool: return table._hop_left > 0.0 or table.turn == table.Turn.ANSWER)
		if table._hop_left > 0.0:
			await _seconds(0.14)
			_shot("11_tell_helmet_hop.png")
			shown = true
			break
		await _wait(func() -> bool: return table.turn == table.Turn.ANSWER)
		table._give_up_button.pressed.emit()
		await _wait(func() -> bool: return table._result_panel.visible)
	if shown:
		await _wait(func() -> bool: return table.turn == table.Turn.ANSWER)
		await _seconds(0.5)
		_shot("12_monster_double_answer.png")
		table._take_button.pressed.emit()
		await _wait(func() -> bool: return table._reveal_label.visible)
		await _seconds(0.4)
		_shot("13_showdown_reveal.png")
		await _wait(func() -> bool: return table._result_panel.visible)
		await _seconds(1.8)
		table._toggle_notebook()
		await _seconds(0.3)
		_shot("14_result_notebook.png")
		table._toggle_notebook()
	else:
		print("SHOT note: the armor never doubled with its habit in 12 hands")

	table._leave_button.pressed.emit()
	await _seconds(1.5)

	# The cerberus pup with 20: its tail gives it away. Then the mimic swallows a bust card.
	var wagged := false
	game.enter_table("cerberus", Vector2(224, 122))
	table = await _table("Blackjack3D")
	for attempt in 8:
		table.game.stacked = _cards([[10, 0], [13, 1], [5, 2], [12, 3], [9, 1]])
		if attempt > 0:
			table._next_button.pressed.emit()
		await _wait(func() -> bool: return table._wag_left > 0.0 or table._player_can_act())
		if table._wag_left > 0.0:
			await _seconds(0.12)
			_shot("15_tell_tail_wag.png")
			wagged = true
		await _wait(func() -> bool: return table._player_can_act())
		if wagged:
			break
		table._surrender_button.pressed.emit()
		await _wait(func() -> bool: return table._result_panel.visible)
	if not wagged:
		print("SHOT note: no wag in 8 hands")
	await _seconds(0.6)
	_shot("16_cerberus_table.png")
	table._hit_button.pressed.emit()
	await _wait(func() -> bool: return table._player_can_act())
	await _seconds(0.5)
	_shot("17_hidden_bust.png")
	table._use_companion("mimic")
	await _seconds(0.5)
	_shot("18_companion_mimic_swallow.png")
	quit()


func _cards(pairs: Array) -> Array[int]:
	var out: Array[int] = []
	for p in pairs:
		out.append(Cards.make(p[0], p[1]))
	return out


func _table(scene_name: String) -> Node:
	for i in 400:
		await process_frame
		if current_scene != null and current_scene.name == scene_name and current_scene.get("game") != null:
			return current_scene
	push_error("SHOT: table did not open")
	quit(1)
	return null


func _wait(done: Callable, seconds: float = 12.0) -> void:
	var left := seconds
	while left > 0.0:
		if done.call():
			return
		await process_frame
		left -= 1.0 / 60.0
	print("SHOT note: timed out waiting")


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _shot(file_name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(file_name))
	print("saved ", out_dir.path_join(file_name))
