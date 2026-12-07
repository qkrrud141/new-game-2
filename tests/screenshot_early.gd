extends SceneTree
## Mock-ups of the "first ten minutes" pass (first10min.md ①-⑤, fear lines §6). Needs xvfb.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_early.gd -- <out_dir> [prefix]
## Also checks that no text sits under a button and no two texts overlap ("EARLY overlap").

var out_dir := "user://early"
var prefix := ""
var game: Node
var problems := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		prefix = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	game = root.get_node("Game")
	await _floor1()
	await _holdem_first_match()
	await _holdem_states()
	await _oddeven()
	await _other_tables()
	print("EARLY done, layout problems: %d" % problems)
	quit(0)


func _fresh_run() -> void:
	game.game_over()
	game.last_message = ""
	game.has_floor_position = false
	game.tips_seen = {}
	game.altar_hint_seen = false
	game.hands_played = {}
	game.tutorial_done = {}
	game.infamy = 0
	game.run_infamy = 0
	await _seconds(1.2)


func _floor1() -> void:
	await _fresh_run()
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.0)
	_shot("01_f1_title.png")
	await _seconds(1.8)
	_shot("02_f1_entrance_threat_goal.png")
	_check_layout(current_scene, "f1 entrance")
	await _seconds(3.0)
	_shot("03_f1_floor_plates_chips.png")
	# Walk onto the locked stairs.
	game.player_floor_position = Vector2(280, 50)
	game.has_floor_position = true
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(2.8)
	_shot("04_f1_stairs_locked.png")
	game.infamy = 2
	current_scene._open_altar()
	await _seconds(0.4)
	_shot("05_f1_altar_revive_5u.png")
	current_scene._close_altar()
	game.infamy = 0


func _holdem_first_match() -> void:
	await _fresh_run()
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	game.enter_table("goblin", Vector2(96, 122))
	var table: Node = await _table()
	await _seconds(0.9)
	_shot("06_f1_rule_card_1.png")
	table._overlay_next.pressed.emit()
	await _seconds(0.3)
	_shot("07_f1_rule_card_2.png")
	table._overlay_next.pressed.emit()
	# Scripted first hand: the goblin acts first with its big bluff raise and its habit.
	var tell_shot := false
	for i in 120:
		await _seconds(0.05)
		if not tell_shot and table._camera.fov < table.BASE_FOV - 2.5:
			_shot("08_f1_tell_lean_in.png")
			tell_shot = true
		if not table._call_button.disabled:
			break
	await _seconds(0.5)
	_shot("09_f1_first_turn_tip_stake.png")
	_check_layout(table, "f1 first turn")
	table._ranks_button.pressed.emit()
	await _seconds(0.3)
	_shot("10_f1_ranks_card.png")
	table._overlay_next.pressed.emit()
	await _seconds(0.2)
	if table._overlay_close.visible:
		table._overlay_close.pressed.emit()
	else:
		table._overlay_next.pressed.emit()
	await _seconds(0.3)
	if table._overlay.visible:
		table._overlay.visible = false
	# Call along; shoot the flop tip, then the showdown (notebook confirm, first read).
	var flop_shot := false
	for i in 40:
		await _wait_turn(table)
		if table._result_panel.visible or table.phase == table.Phase.SHOWDOWN or table.phase == table.Phase.RESULT:
			break
		if not flop_shot and table.board.size() >= 3:
			await _seconds(0.3)
			_shot("11_f1_flop_tip.png")
			_check_layout(table, "f1 flop")
			flop_shot = true
		table._call_button.pressed.emit()
		await _seconds(0.2)
	for i in 120:
		await _seconds(0.05)
		if table._notebook_panel.visible or table.phase == table.Phase.RESULT:
			break
	await _seconds(1.0)
	_shot("12_f1_showdown_first_read.png")
	await _seconds(0.9)
	_shot("12b_f1_notebook_confirm.png")
	_check_layout(table, "f1 showdown")
	await _seconds(1.2)
	_shot("13_f1_after_hand_fear_band.png")
	table._leave()
	await _seconds(1.2)


## States set directly so each moment can be looked at: the all-in hush, the band changes.
func _holdem_states() -> void:
	await _fresh_run()
	game.hands_played = {"holdem": 5}
	game.tutorial_done = {"holdem": true}
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	game.enter_table("goblin", Vector2(96, 122))
	var table: Node = await _table()
	await _wait_turn(table)
	await _seconds(0.4)
	# Player all-in: the hush (music dips, camera leans in, one line).
	table._all_in_button.pressed.emit()
	await _seconds(0.45)
	_shot("14_f1_allin_hush.png")
	_check_layout(table, "f1 hush")
	table._leave()
	await _seconds(1.2)
	# Band change calm -> shaken after a pot: line + dealer's 50% call.
	for step in [[11, "calm", "15_f1_band_calm_to_shaken.png"], [5, "shaken", "16_f1_band_shaken_to_terrified.png"]]:
		game.opponent_chips["goblin"] = step[0]
		game.enter_table("goblin", Vector2(96, 122))
		table = await _table()
		await _wait_turn(table)
		# As if the last pot had just left it here: the band it had before, then the check.
		table._fear_band = step[1]
		table._check_fear_band()
		await _seconds(0.4)
		_shot(step[2])
		_check_layout(table, step[2])
		table._leave()
		await _seconds(1.2)
	# Right before the monster's all-in: last_allin line.
	game.opponent_chips["goblin"] = 5
	game.enter_table("goblin", Vector2(96, 122))
	table = await _table()
	await _seconds(1.2)
	table._monster_last_allin()
	table._emote_show("!", table.COLOR_RED)
	await _seconds(0.45)
	_shot("17_f1_last_allin.png")
	_check_layout(table, "last_allin")
	table._leave()
	await _seconds(1.2)
	game.opponent_chips.clear()


func _oddeven() -> void:
	await _fresh_run()
	for id in ["goblin", "rat"]:
		game.mark_defeated(id)
	game.floor_number = 2
	game.soul_chips = 120
	game.tutorial_done = {"oddeven": true}
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	game.enter_table("mimic", Vector2(96, 122))
	var table: Node = await _table()
	for i in 100:
		await _seconds(0.05)
		if table.phase == table.Phase.BET and table.hider == 1:
			break
	await _seconds(0.4)
	_shot("18_f2_guess_stake.png")
	_check_layout(table, "f2 guess")
	# Ten-round recap from the dealer.
	game.notebook.record_parity("mimic", "lid", 1)
	game.notebook.record_parity("mimic", "lid", 1)
	table.round_no = 10
	table._guesses = 5
	table._guesses_right = 3
	# As _settle does it: the band check first, then the recap in the same dealer box.
	table.opp_stack = 26
	table._update_ui()
	table._check_fear_band()
	table._deal_say(table._milestone_call + "\n" + table._recap())
	await _seconds(0.4)
	_shot("19_f2_recap_and_band.png")
	_check_layout(table, "f2 recap")
	table._leave()
	await _seconds(1.2)


func _other_tables() -> void:
	await _fresh_run()
	for id in ["goblin", "rat", "mimic", "imp"]:
		game.mark_defeated(id)
	game.floor_number = 3
	game.soul_chips = 160
	game.tutorial_done = {"blackjack": true, "liar": true}
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	game.enter_table("armor", Vector2(96, 122))
	var table: Node = await _table()
	await _seconds(3.0)
	_shot("20_f3_stake_line.png")
	_check_layout(table, "f3")
	table._leave()
	await _seconds(1.2)
	for id in ["armor", "cerberus"]:
		game.mark_defeated(id)
	game.floor_number = 4
	game.enter_table("arachne", Vector2(96, 122))
	table = await _table()
	await _seconds(3.0)
	_shot("21_f4_stake_line.png")
	_check_layout(table, "f4")
	table._leave()
	await _seconds(1.2)


# ---------------------------------------------------------------- layout check

## Every visible text's ink box against every visible button, and texts against each other.
func _check_layout(scene: Node, what: String) -> void:
	var buttons: Array[Rect2] = []
	var button_names: Array[String] = []
	var texts: Array[Rect2] = []
	var text_names: Array[String] = []
	for node in scene.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.05:
			continue
		var faded := false
		var p: Node = c
		while p != null and p is CanvasItem:
			if (p as CanvasItem).modulate.a < 0.05:
				faded = true
			p = p.get_parent()
		if faded:
			continue
		if c is Button:
			buttons.append(c.get_global_rect())
			button_names.append((c as Button).text.replace("\n", " "))
		elif c is Label and (c as Label).text.strip_edges() != "":
			if _inside_button(c) or _inside_panel_overlay(c):
				continue
			texts.append(_ink(c as Label))
			text_names.append((c as Label).text.left(24).replace("\n", " "))
	for i in texts.size():
		for j in buttons.size():
			if texts[i].grow(-2).intersects(buttons[j]):
				_problem("%s: text '%s' %s under button '%s' %s" % [what, text_names[i], texts[i], button_names[j], buttons[j]])
		for k in range(i + 1, texts.size()):
			if texts[i].grow(-2).intersects(texts[k].grow(-2)) and not _same_box(texts[i], texts[k]):
				_problem("%s: text '%s' overlaps '%s'" % [what, text_names[i], text_names[k]])


func _same_box(a: Rect2, b: Rect2) -> bool:
	return false


func _inside_button(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is Button:
			return true
		p = p.get_parent()
	return false


## Labels inside the modal rules card are checked by ui_qa_screens.gd, skip them here.
func _inside_panel_overlay(c: Control) -> bool:
	var scene := current_scene
	if scene and scene.get("_overlay") != null and scene._overlay.visible:
		return true
	return false


## The box the text really covers (labels are often wider than their text).
func _ink(label: Label) -> Rect2:
	var rect := label.get_global_rect()
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var width := 0.0
	var lines := label.text.split("\n")
	for line in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return rect
	width = minf(width, rect.size.x)
	var height := minf(rect.size.y, font.get_height(size) * lines.size())
	var x := rect.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (rect.size.x - width) * 0.5
	elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += rect.size.x - width
	var y := rect.position.y
	if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y += (rect.size.y - height) * 0.5
	return Rect2(x, y, width, height)


func _problem(text: String) -> void:
	problems += 1
	print("EARLY overlap: ", text)


# ---------------------------------------------------------------- helpers

func _table() -> Node:
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.get("_overlay") != null and current_scene.get("_rules_button") != null:
			return current_scene
	push_error("EARLY: table did not open")
	quit(1)
	return null


func _wait_turn(table: Node) -> void:
	for i in 300:
		if table._result_panel.visible or not table._call_button.disabled or table.phase == table.Phase.RESULT:
			return
		await _seconds(0.05)


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _shot(file_name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	var path := out_dir.path_join(prefix + file_name)
	image.save_png(path)
	print("saved ", path)
