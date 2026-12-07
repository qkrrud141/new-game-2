extends SceneTree
## Mock-up screenshots of floor 6 (hold'em, one flop card face down) for review. Needs a display or xvfb.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor6.gd -- <out_dir>
## Add "small" after the out dir (and use --resolution 1024x768) to shoot only the rules window on a 4:3 screen.
## The deck is a fixed seed (table.rng) and the script only checks/calls, so every screen shows up.

const SEED := 1181  # me ♦J ♣A, monster ♦7 ♥5, board ♥J [♠A face down] ♣J ♥9 ♦10
const LONG_TEXT := "이 규칙문은 일부러 아주 길게 썼습니다. 플랍 석 장 중 한 장은 엎은 채로 놓이고, 도전자와 몬스터는 그 카드가 무엇인지 모릅니다. 엎은 카드는 플랍 베팅과 턴 베팅이 모두 끝난 뒤에 열립니다. 올인으로 남은 카드를 한꺼번에 깔 때는 엎은 카드를 가장 먼저 엽니다. 결판에서는 열린 카드 넷과 엎었던 카드 한 장, 모두 다섯 장의 공용 카드와 내 손패 두 장 중 가장 좋은 다섯 장으로 겨룹니다."

var out_dir := "user://shots_floor6"
var small := false
var game: Node
var _last_table: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	small = args.size() > 1 and args[1] == "small"
	var only_gnoll := args.size() > 1 and args[1] == "gnoll"
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	game = root.get_node("Game")
	game.game_over()
	game.last_message = ""
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne", "gargoyle"]:
		game.mark_defeated(id)
	game.floor_number = 6
	game.soul_chips = 730
	game.floor_start_chips = 730
	game.tutorial_done["holdem_down"] = false

	if small:
		await _small_run()
		quit()
		return
	if args.size() > 1 and args[1] == "end":
		game.tutorial_done["holdem_down"] = true
		await _end_run()
		quit()
		return
	if only_gnoll:
		await _gnoll_run()
		quit()
		return

	# Arriving on the floor: the zone name fades in over the new room.
	game.has_floor_position = false
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.15)
	_shot("01_zone_arrival.png")
	await _seconds(2.4)
	game.player_floor_position = Vector2(96, 92) + Vector2(0, 30)
	game.has_floor_position = true
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(2.8)
	_shot("02_floor_orc_table.png")

	# First visit: the dealer explains the one new rule, three pages.
	game.enter_table("orc", Vector2(96, 122))
	var table: Node = await _table("HoldemDown3D")
	await _seconds(0.8)
	_shot("03_tutorial_twist.png")
	table._win_next.pressed.emit()
	await _seconds(0.3)
	_shot("04_tutorial_flow.png")
	table._win_next.pressed.emit()
	await _seconds(0.3)
	_shot("05_tutorial_read.png")
	table.rng.seed = SEED
	table.ai.rng.seed = 7
	table._win_next.pressed.emit()

	# The table at the start: blinds 6/12, two cards each, the flop slots still empty.
	await _my_turn(table)
	await _seconds(0.5)
	_shot("06_table_start.png")
	table._call_button.pressed.emit()

	# Flop: two cards up, one face down in the middle slot.
	await _street(table, 1)
	await _my_turn(table)
	await _seconds(0.5)
	_shot("07_flop_one_card_down.png")
	table._play_tell("apron")
	await _seconds(0.62)
	_shot("08_tell_orc_apron_knot.png")
	await _seconds(0.9)
	table._play_tell("neck_crack")
	await _seconds(0.5)
	_shot("09_tell_orc_fake_neck.png")
	await _seconds(0.7)
	table._call_button.pressed.emit()

	# Turn: the down card is still down.
	await _street(table, 2)
	await _my_turn(table)
	await _seconds(0.6)
	_shot("10_turn_down_card_still_down.png")
	table._call_button.pressed.emit()

	# After the turn betting the down card turns over, then the river comes.
	await _wait(func() -> bool: return table._down_open)
	await _seconds(0.5)
	_shot("11_down_card_turns.png")
	await _seconds(0.6)
	_shot("11b_down_card_revealed.png")
	await _street(table, 3)
	await _my_turn(table)
	await _seconds(0.5)
	_shot("12_river_all_five_open.png")
	table._call_button.pressed.emit()
	await _wait(func() -> bool: return table.phase == table.Phase.RESULT and table._banner.visible)
	await _seconds(0.35)
	_shot("13_between_hands_banner.png")

	# The next hand: the orc has read me and changes its approach.
	await _wait(func() -> bool: return table.phase == table.Phase.BET and table.street == Holdem.Street.PREFLOP and not table._banner.visible)
	table.show_strategy_shift()
	await _seconds(0.75)
	_shot("14_orc_strategy_shift.png")
	await _seconds(1.0)
	await _my_turn(table)

	# Rules window: page 1, the hand-rank page, then a text far too long for the window.
	table._on_rules_pressed()
	await _seconds(0.3)
	_shot("15_rules_window_page1.png")
	table._win_next.pressed.emit()
	table._win_next.pressed.emit()
	await _seconds(0.2)
	_shot("16_rules_window_hand_ranks.png")
	table._win_skip.pressed.emit()
	await _long_window(table, "17_rules_long_text_")
	table._win_skip.pressed.emit()

	# The notebook after a few showdowns: real habits and the look-alike fake one.
	for i in 3:
		game.notebook.record("orc", "apron", OpponentAI.Plan.STRONG)
	game.notebook.record("orc", "apron", OpponentAI.Plan.MEDIUM)
	game.notebook.record("orc", "neck_crack", OpponentAI.Plan.WEAK)
	game.notebook.record("orc", "neck_crack", OpponentAI.Plan.STRONG)
	table._update_notebook()
	table._toggle_notebook()
	await _seconds(0.4)
	_shot("19_notebook_fake_habit.png")
	table._toggle_notebook()

	await _end_run()
	quit()


func _end_run() -> void:
	# Match end: a fresh table, one hand played to the showdown, then the orc is out of chips.
	game.soul_chips = 730
	game.enter_table("orc", Vector2(96, 122))
	var again: Node = await _table("HoldemDown3D")
	again.rng.seed = SEED
	again.ai.rng.seed = 7
	await _my_turn(again)
	for i in 6:
		again._call_button.pressed.emit()
		await _wait(func() -> bool: return (again.phase == again.Phase.BET and not again._call_button.disabled) or again.phase == again.Phase.RESULT, 6.0)
		if again.phase == again.Phase.RESULT:
			break
		await _seconds(0.9)
	await _wait(func() -> bool: return again.phase == again.Phase.RESULT and again._banner.visible)
	await _seconds(0.3)
	var prefix := "승리! 내 풀하우스(잭과 에이스) vs 상대 원페어(잭).\n상대 카드: " + Cards.labels(again.opp_hole) + "\n악명 +1\n본 버릇을 수첩에 적었다."
	again.opp_stack = 0
	again._end_match(prefix)
	await _seconds(1.6)
	_shot("20_match_end_orc_beaten.png")
	game.mark_defeated("orc")
	await _gnoll_run()


func _gnoll_run() -> void:
	game.tutorial_done["holdem_down"] = true
	if current_scene == null or not current_scene.has_method("show_strategy_shift") or current_scene == _last_table:
		game.has_floor_position = false
		change_scene_to_file("res://scenes/floor_2d.tscn")
		await _seconds(1.2)
	game.enter_table("gnoll", Vector2(224, 122))
	var gnoll: Node = await _table("HoldemDown3D")
	gnoll.rng.seed = SEED
	await _my_turn(gnoll)
	await _seconds(0.5)
	_shot("21_gnoll_table.png")
	gnoll._play_tell("fang")
	await _seconds(0.55)
	_shot("22_tell_gnoll_fang_lick.png")
	await _seconds(1.0)
	gnoll._play_tell("ear")
	await _seconds(0.3)
	_shot("23_tell_gnoll_fake_ear.png")


func _small_run() -> void:
	game.tutorial_done["holdem_down"] = true
	game.has_floor_position = false
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.2)
	game.enter_table("orc", Vector2(96, 122))
	var table: Node = await _table("HoldemDown3D")
	table.rng.seed = SEED
	await _my_turn(table)
	await _seconds(0.4)
	table._on_rules_pressed()
	await _seconds(0.3)
	_shot("18_rules_long_text_small_screen_top.png")
	await _long_window(table, "18_rules_long_text_small_screen_")


## Long text in the window: the top, the middle and the end. The footer must stay put.
func _long_window(table: Node, prefix: String) -> void:
	table.open_window([["규칙 (긴 글 시험)", LONG_TEXT + "\n\n" + LONG_TEXT + "\n\n" + LONG_TEXT], ["둘째 쪽", LONG_TEXT]], false)
	await _seconds(0.3)
	if prefix.begins_with("17"):
		_shot(prefix + "top.png")
	var bar: ScrollBar = table._win_scroll.get_v_scroll_bar()
	table._win_scroll.scroll_vertical = int(bar.max_value)
	await _seconds(0.3)
	_shot(prefix + "end.png")
	var footer: Rect2 = table._win_next.get_global_rect()
	var window: Rect2 = table._win.get_global_rect()
	print("window %s, next button %s, view %s, scroll max %s" % [window, footer, table._ui.get_global_rect(), bar.max_value])


func _my_turn(table: Node) -> void:
	await _wait(func() -> bool: return table.phase == table.Phase.BET and table.betting != null and not table.betting.finished and table.betting.actor == 0 and not table._call_button.disabled)


func _street(table: Node, wanted: int) -> void:
	await _wait(func() -> bool: return table.street >= wanted and table.phase == table.Phase.BET)


func _table(scene_name: String) -> Node:
	for i in 400:
		await process_frame
		if current_scene != null and current_scene != _last_table and current_scene.has_method("show_strategy_shift") and current_scene.get("_result_panel") != null:
			_last_table = current_scene
			return current_scene
	push_error("SHOT: table did not open")
	quit(1)
	return null


func _wait(done: Callable, seconds: float = 14.0) -> void:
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
	print("saved ", out_dir.path_join(file_name), " ", image.get_width(), "x", image.get_height())
