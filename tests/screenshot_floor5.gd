extends SceneTree
## Mock-up screenshots of floor 5 (the rest floor) for review. Needs a display or xvfb.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor5.gd -- <out_dir>
## Results are stacked (each board's `stacked`) so every screen shows up the same way.

var out_dir := "user://shots_floor5"
var game: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	game = root.get_node("Game")
	game.game_over()
	await _seconds(1.0)
	game.last_message = ""
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]:
		game.mark_defeated(id)
	game.floor_number = 5
	game.soul_chips = 96

	# The floor, standing by the horse-race booth.
	game.player_floor_position = Vector2(84, 72) + Vector2(0, 26)
	game.has_floor_position = true
	change_scene_to_file(game.floor_scene())
	await _seconds(2.6)
	_shot("01_floor5_map.png")

	# Horse race: the dealer explains it the first time.
	game.enter_rest_game("horse", Vector2(84, 98))
	var screen: Node = await _screen()
	await _seconds(0.5)
	_shot("02_horse_rules.png")
	screen._close_rules()
	screen.board._select(1)
	screen._step_bet(1)
	screen._step_bet(1)
	await _seconds(0.3)
	_shot("03_horse_pick.png")
	screen.board.stacked = [1, 0, 3, 2] as Array[int]
	screen._on_action("go")
	await _seconds(0.1)
	screen.board.freeze_at(0.55)
	await _seconds(0.2)
	_shot("04_horse_racing.png")
	screen.board.unfreeze()
	await _wait(func() -> bool: return not screen.board.busy)
	await _seconds(0.5)
	_shot("05_horse_result.png")

	# Bet cap: already at 5, press + again.
	screen._step_bet(1)
	screen._step_bet(1)
	screen._step_bet(1)
	await _seconds(0.25)
	_shot("06_bet_cap.png")
	await _seconds(1.5)
	screen._leave()
	await _seconds(1.6)
	_shot("07_back_on_floor.png")

	# Slots.
	game.tutorial_done["rest_slots"] = true
	game.enter_rest_game("slots", Vector2(236, 98))
	screen = await _screen()
	screen._step_bet(1)
	screen.board.stacked = [3, 3, 3] as Array[int]
	screen._on_action("spin")
	await _seconds(1.25)
	_shot("08_slots_spinning.png")
	await _wait(func() -> bool: return not screen.board.busy)
	await _seconds(0.4)
	_shot("09_slots_result.png")
	screen._leave()
	await _seconds(1.6)

	# Big/small dice.
	game.tutorial_done["rest_dice"] = true
	game.enter_rest_game("dice", Vector2(84, 152))
	screen = await _screen()
	await _seconds(0.3)
	_shot("10_dice_table.png")
	screen._step_bet(1)
	screen._step_bet(1)
	screen.board.stacked = [5, 4, 6] as Array[int]
	screen._on_action("big")
	await _seconds(0.55)
	_shot("11_dice_shaking.png")
	await _wait(func() -> bool: return not screen.board.busy)
	await _seconds(0.4)
	_shot("12_dice_result.png")
	screen._leave()
	await _seconds(1.6)

	# Scratch ticket: the first one is free.
	game.tutorial_done["rest_scratch"] = true
	game.enter_rest_game("scratch", Vector2(236, 152))
	screen = await _screen()
	await _seconds(0.3)
	_shot("13_scratch_free.png")
	screen.board.stacked = {"cells": [2, 0, 2, 1, 3, 2], "symbol": 2, "mult": 5}
	screen._on_action("buy")
	await _seconds(0.4)
	screen.board.scratch_some([0, 1, 4])
	await _seconds(0.6)
	_shot("14_scratch_scratching.png")
	screen._on_action("reveal")
	await _wait(func() -> bool: return screen.board.ticket.is_empty())
	await _seconds(0.5)
	_shot("15_scratch_result.png")
	print("SHOT done")
	quit(0)


func _screen() -> Node:
	for i in 400:
		await process_frame
		if current_scene != null and current_scene.name == "RestGames" and current_scene.get("board") != null:
			await _seconds(0.5)
			return current_scene
	push_error("SHOT: rest game did not open")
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
