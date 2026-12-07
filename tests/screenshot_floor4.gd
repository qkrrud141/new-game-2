extends SceneTree
## Mock-up screenshots of floor 4 (liar's dice) for review. Needs a display or xvfb.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor4.gd -- <out_dir>
## Rounds are rolled from stacked dice (LiarsDice.stacked: the player's roll, then the
## monster's) so every screen shows up.

var out_dir := "user://shots_floor4"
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
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]:
		game.mark_defeated(id)
	game.floor_number = 4
	game.soul_chips = 64

	# The floor, standing next to the arachne's table, companions in tow.
	game.player_floor_position = Vector2(96, 92) + Vector2(0, 30)
	game.has_floor_position = true
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(2.6)
	_shot("01_floor4_map.png")

	# First visit: the dealer explains liar's dice.
	game.enter_table("arachne", Vector2(96, 122))
	var table: Node = await _table("LiarsDice3D")
	table.game.stacked = [[5, 5, 1, 3, 2], [6, 6, 1, 6, 2]]
	await _seconds(0.8)
	_shot("02_tutorial_welcome.png")
	table._overlay_next.pressed.emit()
	await _seconds(0.3)
	_shot("03_tutorial_bids.png")
	table._overlay_next.pressed.emit()
	table._overlay_next.pressed.emit()
	table._overlay_next.pressed.emit()
	await _seconds(0.3)
	_shot("04_tutorial_mind_games.png")
	table._overlay_next.pressed.emit()
	await _seconds(0.75)
	_shot("05_cups_shaking.png")

	# Round 1: the player opens with three dice that count for 5.
	await _wait(func() -> bool: return table._player_can_act())
	await _seconds(0.6)
	_shot("06_my_turn_open.png")
	table._use_companion("goblin")
	await _seconds(0.4)
	_shot("07_companion_goblin_odds.png")
	table._on_face(5)
	table._sel_qty = 2
	table._bid_button.pressed.emit()
	await _wait(func() -> bool: return table._player_can_act())
	await _seconds(0.3)
	_shot("09_monster_bid_my_answer.png")
	table._use_companion("rat")
	await _seconds(0.5)
	_shot("10_companion_rat_peek.png")
	table._use_companion("imp")
	await _seconds(0.4)
	_shot("11_companion_imp_whisper.png")
	table.game.stacked = [[2, 4, 4, 3, 6], [3, 3, 2, 5, 6]]
	table._doubt_button.pressed.emit()
	await _wait(func() -> bool: return table._reveal_label.visible)
	await _seconds(0.5)
	_shot("12_showdown_cups_open.png")
	# Between hands: a banner, then the next deal comes on its own (no result card).
	await _wait(func() -> bool: return table.phase == table.Phase.RESULT)
	await _seconds(0.2)
	_shot("13_between_hands_banner.png")
	table._toggle_notebook()
	await _seconds(0.25)
	_shot("14_notebook.png")
	table._toggle_notebook()

	# Round 2 deals itself; the arachne opens. The mimic rerolls, the armor raises its
	# shield, the cerberus sniffs.
	await _wait(func() -> bool: return table.phase == table.Phase.DEALING)
	await _wait(func() -> bool: return table._player_can_act())
	await _seconds(0.4)
	table.game.rng.seed = 7
	table._use_companion("mimic")
	await _seconds(0.6)
	_shot("15_companion_mimic_reroll.png")
	table._use_companion("armor")
	await _seconds(0.4)
	_shot("16_companion_armor_shield.png")
	table._use_companion("cerberus")
	await _seconds(0.4)
	_shot("17_companion_cerberus_smell.png")
	# Bid big so the arachne doubts.
	table._sel_face = 6
	table._sel_qty = 6
	table._bid_button.pressed.emit()
	await _wait(func() -> bool: return table.phase == table.Phase.SHOWDOWN or table._player_can_act())
	await _seconds(0.25)
	_shot("18_monster_says_lie.png")
	await _wait(func() -> bool: return table.phase == table.Phase.RESULT)
	await _seconds(0.2)
	_shot("19_shield_banner.png")
	table._get_up_button.pressed.emit()
	await _seconds(1.5)

	# The gargoyle on weak dice: its wings flutter when it bluffs. Then it goes broke on a
	# doubt, which brings up the match-end card.
	game.enter_table("gargoyle", Vector2(224, 122))
	table = await _table("LiarsDice3D")
	if await _hunt_tell(table, "_flap_left", [[2, 3, 4, 5, 2], [2, 3, 4, 5, 3]], Vector2i(3, 6), 0.12):
		_shot("20_tell_gargoyle_wings.png")
		await _wait(func() -> bool: return table._player_can_act())
		await _seconds(0.3)
		_shot("21_gargoyle_table.png")
		table.opp_stack = table.stake
		table._doubt_button.pressed.emit()
		await _wait(func() -> bool: return table._result_panel.visible, 15.0)
		await _seconds(1.8)
		_shot("22_match_end_result.png")
		table._toggle_notebook()
		await _seconds(0.3)
		_shot("23_notebook_gargoyle.png")
		table._toggle_notebook()
	if table._result_panel.visible:
		table._leave_button.pressed.emit()
	else:
		table._get_up_button.pressed.emit()
	await _seconds(1.5)

	# Back at the arachne's table on strong dice: she pushes her glasses up when her own
	# dice back the bid.
	game.enter_table("arachne", Vector2(96, 122))
	table = await _table("LiarsDice3D")
	if await _hunt_tell(table, "_push_left", [[5, 5, 2, 3, 4], [6, 6, 1, 6, 2]], Vector2i(2, 5), 0.42):
		_shot("08_tell_arachne_glasses.png")
		await _wait(func() -> bool: return table._player_can_act())
		table._doubt_button.pressed.emit()
		await _wait(func() -> bool: return table.phase == table.Phase.RESULT)
		await _seconds(0.3)
		table._toggle_notebook()
		await _seconds(0.3)
		_shot("24_notebook_after_glasses.png")

	# The armor's and the cerberus's new skills at the hold'em and odd-even tables.
	table._get_up_button.pressed.emit()
	await _seconds(1.5)
	game.companion_charges["armor"] = 1
	game.companion_charges["cerberus"] = 1
	game.floor_number = 1
	game.enter_table("goblin", Vector2(96, 122))
	table = await _table("Table3D")
	if table._overlay.visible:
		table._overlay_skip.pressed.emit()
	await _wait(func() -> bool: return table._can_use_companion("armor") and not table._fold_button.disabled)
	await _seconds(0.4)
	table._use_companion("armor")
	await _seconds(0.4)
	_shot("25_holdem_armor_cover.png")
	table._use_companion("cerberus")
	await _seconds(0.4)
	_shot("26_holdem_cerberus_smell.png")
	table._fold_button.pressed.emit()
	await _wait(func() -> bool: return table.phase == table.Phase.RESULT)
	await _seconds(0.3)
	_shot("27_holdem_covered_fold.png")
	table._get_up_button.pressed.emit()
	await _seconds(1.5)
	game.companion_charges["armor"] = 1
	game.companion_charges["cerberus"] = 1
	game.floor_number = 2
	game.enter_table("imp", Vector2(96, 122))
	table = await _table("OddEven3D")
	if table._overlay.visible:
		table._overlay_skip.pressed.emit()
	await _wait(func() -> bool: return table._can_use_companion("cerberus"), 20.0)
	await _seconds(0.4)
	table._use_companion("cerberus")
	await _seconds(0.4)
	_shot("28_oddeven_cerberus_smell.png")
	table._use_companion("armor")
	await _seconds(0.3)
	_shot("29_oddeven_armor_shield.png")
	quit()


## Plays rounds until the monster shows the tell whose timer is `timer_name`, then waits
## `settle` seconds so the pose is mid-move. A round without it ends in a doubt and the
## next one deals itself.
func _hunt_tell(table: Node, timer_name: String, rolls: Array, opening: Vector2i, settle: float) -> bool:
	table.game.stacked = rolls.duplicate(true)
	for attempt in 12:
		await _wait(func() -> bool: return table._player_can_act())
		if table.bid == table.NO_BID:
			table._sel_face = opening.y
			table._sel_qty = opening.x
			table._bid_button.pressed.emit()
		await _wait(func() -> bool: return float(table.get(timer_name)) > 0.0 or table._player_can_act() or table.phase == table.Phase.RESULT)
		if float(table.get(timer_name)) > 0.0:
			await _seconds(settle)
			return true
		table.game.stacked = rolls.duplicate(true)
		if table._player_can_act():
			table._doubt_button.pressed.emit()
		await _wait(func() -> bool: return table.phase == table.Phase.RESULT)
		await _wait(func() -> bool: return table.phase != table.Phase.RESULT)
	print("SHOT note: no ", timer_name, " tell in 12 rounds")
	return false


func _table(scene_name: String) -> Node:
	for i in 400:
		await process_frame
		if current_scene != null and current_scene.name == scene_name and current_scene.get("_result_panel") != null:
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
