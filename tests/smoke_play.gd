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

	# Climb again: beat floor 2, take the stairs to floor 3 and play blackjack.
	for id in game.floor_opponents():
		game.defeated[id] = true
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.0)
	root.push_input(stairs_tap, true)
	for i in 30:
		await _seconds(0.5)
		if game.floor_number == 3 and current_scene != null and current_scene.name == "Floor2D" and current_scene.tables.size() > 0:
			break
	await _seconds(1.0)
	_check(game.floor_number == 3, "tapping the open stairs climbs to floor 3")
	_check(current_scene != null and current_scene.tables.has("armor") and current_scene.tables.has("cerberus"), "floor 3 has the armor and the cerberus")
	game.soul_chips = maxi(game.soul_chips, 120)
	game.enter_table("armor", Vector2(224, 118))
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Blackjack3D" and current_scene.opp["id"] == "armor", "floor 3 opens the blackjack table with the armor")
	var blackjack: Node = current_scene
	_check(blackjack._overlay.visible, "the dealer explains blackjack the first time")
	blackjack._overlay_skip.pressed.emit()
	var chips: int = blackjack.player_stack + blackjack.opp_stack
	var bj_hands := await _play_blackjack(rng, blackjack, 6)
	_check(bj_hands >= 3, "played several blackjack hands (%d)" % bj_hands)
	_check(blackjack.player_stack + blackjack.opp_stack == chips, "blackjack only moves chips between the two")
	await _check_result_fits(blackjack)
	if blackjack._leave_button.visible:
		blackjack._leave_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "Floor2D", "leaving blackjack returns to the floor")

	# Climb again: beat floor 3, take the stairs to floor 4 and play liar's dice with every
	# companion along (each skill once).
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]:
		game.mark_defeated(id)
		game.companion_charges[id] = 1
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.0)
	root.push_input(stairs_tap, true)
	for i in 30:
		await _seconds(0.5)
		if game.floor_number == 4 and current_scene != null and current_scene.name == "Floor2D" and current_scene.tables.size() > 0:
			break
	await _seconds(1.0)
	_check(game.floor_number == 4, "tapping the open stairs climbs to floor 4")
	_check(current_scene != null and current_scene.tables.has("arachne") and current_scene.tables.has("gargoyle"), "floor 4 has the arachne and the gargoyle")
	for id in ["arachne", "gargoyle"]:
		game.soul_chips = maxi(game.soul_chips, 120)
		game.enter_table(id, Vector2(224, 118))
		await _seconds(1.5)
		_check(current_scene != null and current_scene.name == "LiarsDice3D" and current_scene.opp["id"] == id, "floor 4 opens the liar's dice table with the %s" % id)
		var dice: Node = current_scene
		if dice._overlay.visible:
			_check(id == "arachne", "the dealer explains liar's dice the first time")
			dice._overlay_skip.pressed.emit()
		var chips_now: int = dice.player_stack + dice.opp_stack
		var rounds := await _play_liars_dice(rng, dice, 5)
		var match_over: bool = dice.player_stack <= 0 or dice.opp_stack <= 0
		_check(rounds >= 3 or (rounds >= 1 and match_over), "played several liar's dice rounds with the %s (%d, match over: %s)" % [id, rounds, match_over])
		_check(dice.player_stack + dice.opp_stack == chips_now, "liar's dice only moves chips between the two")
		await _check_result_fits(dice)
		if dice._leave_button.visible:
			dice._leave_button.pressed.emit()
		await _seconds(1.5)
		_check(current_scene != null and current_scene.name == "Floor2D", "leaving liar's dice returns to the floor")
	var spent := 0
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]:
		if game.charges_left(id) == 0:
			spent += 1
	print("SMOKE liar's dice companions used: %d of 6" % spent)
	_check(spent >= 5, "companion skills work at the dice table (%d of 6 used)" % spent)

	# The armor and the cerberus at the older tables: a covered fold in hold'em, a shielded
	# guess in odd-even.
	game.companion_charges["armor"] = 1
	game.companion_charges["cerberus"] = 1
	game.floor_number = 1
	game.soul_chips = maxi(game.soul_chips, 30)
	game.enter_table("goblin", Vector2(400, 420))
	await _seconds(1.5)
	var poker: Node = current_scene
	await _wait_for_turn_or_result(poker)
	# The wait also returns when a hand ends early (monster folds); be on our own turn.
	for i in 200:
		if not poker._call_button.disabled:
			break
		await _seconds(0.05)
	_check(poker._can_use_companion("cerberus"), "the cerberus can sniff at the hold'em table")
	poker._use_companion("cerberus")
	_check(str(poker._companion_bubble_label.text).contains("냄새"), "the cerberus says what it smells")
	poker._use_companion("armor")
	_check(poker._guard_armed, "the armor covers this hand")
	var start_stack: int = poker._stack_at_hand_start
	poker._fold_button.pressed.emit()
	for i in 80:
		await _seconds(0.05)
		if poker._result_panel.visible:
			break
	_check(poker.player_stack == start_stack, "a covered fold gives back what was put in (%d vs %d)" % [poker.player_stack, start_stack])
	poker._leave_button.pressed.emit()
	await _seconds(1.5)
	game.companion_charges["armor"] = 1
	game.companion_charges["cerberus"] = 1
	game.floor_number = 2
	game.enter_table("mimic", Vector2(224, 118))
	await _seconds(1.5)
	var bowl: Node = current_scene
	for i in 60:
		await _seconds(0.1)
		if bowl.phase == bowl.Phase.BET and bowl.hider == 1:
			break
	_check(bowl._can_use_companion("cerberus") and bowl._can_use_companion("armor"), "armor and cerberus are ready at the odd-even table")
	bowl._use_companion("cerberus")
	_check(str(bowl._companion_bubble_label.text).contains("구슬 냄새"), "the cerberus sniffs the bowl")
	bowl._use_companion("armor")
	var before_guess: int = bowl.player_stack
	bowl._odd_button.pressed.emit()
	for i in 80:
		await _seconds(0.05)
		if bowl.hider == 0 or bowl._result_panel.visible:
			break
	_check(bowl.player_stack >= before_guess, "the armor's shield means a guess cannot lose chips (%d vs %d)" % [bowl.player_stack, before_guess])
	(bowl._leave_button if bowl._result_panel.visible else bowl._get_up_button).pressed.emit()
	await _seconds(1.5)

	await _play_rest_floor(game)
	await _check_music(game)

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


## Plays blackjack hands with random choices until `count` hands are done or the match ends.
func _play_blackjack(rng: RandomNumberGenerator, table: Node, count: int) -> int:
	var resolved := 0
	var used := {}
	var game: Node = root.get_node("Game")
	var start := int(game.hands_played.get("blackjack", 0))
	for i in 1200:
		await create_timer(0.05).timeout
		var now := int(game.hands_played.get("blackjack", 0))
		if now > start + resolved:
			if table.player_stack > 0 and table.opp_stack > 0:
				_check(not table._result_panel.visible, "no blackjack result card after hand %d" % now)
			resolved = now - start
			if table._result_panel.visible or resolved >= count:
				break
			continue
		if table._result_panel.visible:
			break
		if table.turn == table.Turn.ANSWER and table._answer_bar.visible:
			used["answer"] = true
			(table._take_button if rng.randf() < 0.6 else table._give_up_button).pressed.emit()
			continue
		if not table._player_can_act():
			continue
		var options: Array = []
		for button in [table._hit_button, table._hit_button, table._stand_button, table._stand_button, table._double_button, table._surrender_button]:
			if not button.disabled:
				options.append(button)
		if options.is_empty():
			continue
		var pick: Button = options[rng.randi_range(0, options.size() - 1)]
		# Make sure both basic moves get exercised however the dice fall.
		if not used.has("히트") and not table._hit_button.disabled:
			pick = table._hit_button
		elif not used.has("스탠드") and not table._stand_button.disabled:
			pick = table._stand_button
		used[pick.text.get_slice("\n", 0)] = true
		pick.pressed.emit()
	print("SMOKE blackjack moves used: %s" % [used.keys()])
	_check(used.has("히트") and used.has("스탠드"), "hit and stand both worked")
	return resolved


## Floor 5, the rest floor: walk to a booth, play all four games through the real buttons,
## check every chip is accounted for, the bet cap holds, and busting still ends the run.
func _play_rest_floor(game: Node) -> void:
	# Floor 4 -> 5 on foot: beat both floor-4 tables, then tap the open stairs.
	for id in ["arachne", "gargoyle"]:
		game.mark_defeated(id)
	game.floor_number = 4
	game.soul_chips = 60
	game.has_floor_position = false
	change_scene_to_file(game.floor_scene())
	await _seconds(1.0)
	var climb := InputEventMouseButton.new()
	climb.button_index = MOUSE_BUTTON_LEFT
	climb.pressed = true
	climb.position = Vector2(280, 40) * 4.0
	climb.global_position = climb.position
	root.push_input(climb, true)
	for i in 30:
		await _seconds(0.5)
		if game.floor_number == 5 and current_scene != null and current_scene.name == "RestFloor2D":
			break
	await _seconds(1.0)
	_check(game.floor_number == 5, "tapping floor 4's open stairs climbs to floor 5")
	_check(current_scene != null and current_scene.name == "RestFloor2D", "floor 5 opens the rest floor")
	_check(current_scene != null and current_scene.tables.size() == 4, "the rest floor has four booths")
	_check(game.all_defeated() and not game.can_go_up(), "the rest floor's stairs are open (floor 6 is not built yet)")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(236, 72) * 4.0
	tap.global_position = tap.position
	root.push_input(tap, true)
	var screen: Node = await _rest_screen()
	_check(screen != null and screen.game_id == "slots", "tapping the slot booth walks there and sits down")
	if screen == null:
		return
	_check(screen._overlay.visible, "the dealer explains the slots the first time")
	screen._close_rules()
	for i in 8:
		screen._plus.pressed.emit()
	_check(screen.bet == 5, "the bet stops at the cap (%d)" % screen.bet)
	_check(screen._cap_label.text.contains("까지"), "pressing past the cap shows the limit")
	await _rest_rounds(screen, "spin", 4)
	screen._leave_button.pressed.emit()
	await _seconds(1.5)
	_check(current_scene != null and current_scene.name == "RestFloor2D", "standing up returns to the rest floor")

	game.enter_rest_game("horse", Vector2(84, 96))
	screen = await _rest_screen()
	screen._close_rules()
	screen.board._lanes[3].pressed.emit()
	_check(screen.board.selected == 3, "tapping a lane picks that steed")
	await _rest_rounds(screen, "go", 3)
	screen._leave_button.pressed.emit()
	await _seconds(1.5)

	game.enter_rest_game("dice", Vector2(84, 152))
	screen = await _rest_screen()
	screen._close_rules()
	await _rest_rounds(screen, "small", 2)
	await _rest_rounds(screen, "big", 2)
	screen._leave_button.pressed.emit()
	await _seconds(1.5)

	game.enter_rest_game("scratch", Vector2(236, 152))
	screen = await _rest_screen()
	screen._close_rules()
	_check(screen.board.free_available and screen.board.cost(3, "buy") == 0, "the first ticket on the floor is free")
	var before: int = game.soul_chips
	screen._action_buttons["buy"].pressed.emit()
	_check(game.soul_chips == before, "the free ticket costs nothing")
	_check(screen._leave_button.disabled, "cannot leave with a ticket in hand")
	screen.board.scratch_cell(0)
	await _seconds(0.3)
	screen._action_buttons["reveal"].pressed.emit()
	for i in 40:
		await _seconds(0.1)
		if screen.board.ticket.is_empty():
			break
	_check(screen.board.ticket.is_empty() and screen.rounds == 1, "scratching every cell settles the ticket")
	_check(not screen.board.free_available and screen.board.cost(2, "buy") == 2, "the next ticket costs the bet")
	screen._leave_button.pressed.emit()
	await _seconds(1.5)
	game.enter_rest_game("scratch", Vector2(236, 152))
	screen = await _rest_screen()
	_check(not screen.board.free_available, "the free ticket does not come back on the same floor")
	screen._leave_button.pressed.emit()
	await _seconds(1.5)

	# Bust at the dice table: the run ends as anywhere else.
	game.soul_chips = 1
	game.enter_rest_game("dice", Vector2(84, 152))
	screen = await _rest_screen()
	for i in 30:
		if game.floor_number != 5 or game.soul_chips <= 0:
			break
		screen.board.stacked = [2, 2, 2] as Array[int]
		screen._on_action("small")
		for k in 60:
			await _seconds(0.05)
			if not screen.board.busy:
				break
	await _seconds(3.0)
	_check(game.floor_number == 1 and current_scene != null and current_scene.name == "Floor2D", "losing the last chip on the rest floor ends the run")


## Presses one action `count` times and checks the chips moved exactly by stakes and payouts.
func _rest_rounds(screen: Node, action: String, count: int) -> void:
	var game: Node = root.get_node("Game")
	var paid := [0]
	var take := func(payout: int, _line: String) -> void: paid[0] += payout
	screen.board.finished.connect(take)
	var start: int = game.soul_chips
	var spent := 0
	var done := 0
	for i in count:
		if screen.board.locked() or game.soul_chips <= 0:
			break
		spent += screen.board.cost(screen.bet, action)
		var before: int = screen.rounds
		if screen._action_buttons.has(action):
			screen._action_buttons[action].pressed.emit()
		else:
			screen._on_action(action)
		# A live race is about 10 s; jump to the finish so smoke still checks the flow.
		if screen.board.has_method("skip_to_finish"):
			await _seconds(0.05)
			screen.board.skip_to_finish()
		for k in 160:
			await _seconds(0.05)
			if screen.rounds > before:
				break
		if screen.rounds > before:
			done += 1
	screen.board.finished.disconnect(take)
	print("SMOKE rest %s: %d rounds, spent %d, paid %d, chips %d -> %d" % [action, done, spent, paid[0], start, game.soul_chips])
	_check(done == count, "%s: played %d rounds" % [action, count])
	_check(game.soul_chips == start - spent + paid[0], "%s: chips = start - stakes + payouts" % action)


func _rest_screen() -> Node:
	for i in 120:
		await _seconds(0.05)
		if current_scene != null and current_scene.name == "RestGames" and current_scene.get("board") != null:
			# Wait for the fade to finish, or the next scene switch is ignored.
			while root.get_node("Game")._switching:
				await _seconds(0.05)
			return current_scene
	_check(false, "the rest game screen opened")
	return null


## Plays liar's dice rounds until `count` are done or the match ends: random legal bids,
## a doubt now and then, and each companion skill once when it can be used.
func _play_liars_dice(rng: RandomNumberGenerator, table: Node, count: int) -> int:
	var resolved := 0
	var used := {}
	var game: Node = root.get_node("Game")
	var start := int(game.hands_played.get("liar", 0))
	for i in 1600:
		await create_timer(0.05).timeout
		var now := int(game.hands_played.get("liar", 0))
		if now > start + resolved:
			if table.player_stack > 0 and table.opp_stack > 0:
				_check(not table._result_panel.visible, "no liar's dice result card after hand %d" % now)
			resolved = now - start
			if table._result_panel.visible or resolved >= count:
				break
			continue
		if table._result_panel.visible:
			break
		if not table._player_can_act():
			continue
		for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]:
			if table._can_use_companion(id):
				table._use_companion(id)
				used[id] = true
				await _seconds(0.1)
				break
		if not table._doubt_button.disabled and (rng.randf() < 0.35 or table._bid_button.disabled):
			used["doubt"] = true
			table._doubt_button.pressed.emit()
			continue
		var faces: Array = []
		for face in table._face_buttons:
			if not table._face_buttons[face].disabled:
				faces.append(face)
		if not faces.is_empty():
			table._face_buttons[faces[rng.randi_range(0, faces.size() - 1)]].pressed.emit()
		if rng.randf() < 0.4 and not table._qty_more.disabled:
			table._qty_more.pressed.emit()
		if not table._bid_button.disabled:
			used["bid"] = true
			table._bid_button.pressed.emit()
	print("SMOKE liar's dice moves used: %s" % [used.keys()])
	_check(used.has("bid"), "bidding worked")
	return resolved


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


## START on a new save plays the opening; real key and mouse events step through it, Esc skips
## the rest, and the next START goes straight to the first floor.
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


## Music by place: every new track loaded, the floor's track at its table, the tension layer
## when the monster drops under 25% (overlay on floors 1-4), a sting at the match end.
func _check_music(game: Node) -> void:
	for key in game.MUSIC_TRACKS:
		_check(game.music_loaded.get(key, "") == game.MUSIC_TRACKS[key]["file"], "music %s loads %s" % [key, game.MUSIC_TRACKS[key]["file"]])
	game.floor_number = 3
	game.soul_chips = maxi(game.soul_chips, 120)
	game.opponent_chips["armor"] = 6
	game.enter_table("armor", Vector2(224, 118))
	await _seconds(1.5)
	_check(game._current_track == "floor3", "floor 3 table plays the blackjack track (%s)" % game._current_track)
	_check(game.tension_layer_on(), "a monster under 25%% brings in the tension layer")
	var tension: AudioStreamPlayer = game._music_players["tension"]
	var base: AudioStreamPlayer = game._music_players["floor3"]
	await _seconds(1.0)
	_check(tension.playing and tension.volume_db <= base.volume_db - 3.0, "tension rides >= 3 dB under the table track (%.1f vs %.1f)" % [tension.volume_db, base.volume_db])
	current_scene._leave()
	await _seconds(1.5)
	game.opponent_chips.erase("armor")
	_check(not game.tension_layer_on(), "leaving the table drops the tension layer")
