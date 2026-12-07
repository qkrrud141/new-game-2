extends SceneTree
## Headless tests for the pure rule code.
## Run: godot --headless --path . --script res://tests/test_runner.gd
## Exit code is 1 when any check fails (Godot itself always exits 0).

var passed := 0
var failed := 0

# Card helper: rank 2..14, suit 0..3 (0 spade, 1 heart, 2 diamond, 3 club).
static func c(rank: int, suit: int) -> int:
	return Cards.make(rank, suit)


func _initialize() -> void:
	var tests := [
		"test_card_helpers",
		"test_deck_is_full_and_shuffled",
		"test_holdem_categories",
		"test_holdem_best_five_of_seven",
		"test_holdem_tiebreaks",
		"test_holdem_hand_names",
		"test_holdem_equity",
		"test_betting_check_check",
		"test_betting_fold",
		"test_betting_raise_call",
		"test_betting_short_all_in_refund",
		"test_betting_raise_cap",
		"test_payout_split",
		"test_betting_carried_pot",
		"test_betting_blinds",
		"test_ai_plan_and_tells",
		"test_ai_decisions_are_legal",
		"test_ai_replan",
		"test_ai_tilt",
		"test_tell_notebook",
		"test_holdem_hand_simulation",
		"test_floor2_habits_flip_the_lesson",
		"test_growth_companions_and_stakes",
		"test_growth_infamy_upgrades",
		"test_odd_even_tells_and_reads",
		"test_odd_even_floor_setup",
		"test_opening_story_script",
		"test_opening_story_scene_flow",
		"test_opening_story_seen_flag",
	]
	for t: String in tests:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func check_eq(actual, expected, label: String) -> void:
	var same := false
	if actual is Array and expected is Array:
		same = actual.size() == expected.size()
		if same:
			for i in actual.size():
				if actual[i] != expected[i]:
					same = false
	else:
		same = actual == expected
	if same:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func test_card_helpers() -> bool:
	check_eq(Cards.rank_of(c(14, 0)), 14, "ace rank")
	check_eq(Cards.suit_of(c(9, 3)), 3, "club suit")
	check_eq(Cards.label(c(13, 1)), "♥K", "label")
	check_eq(Cards.labels([c(14, 0), c(10, 2)]), "♠A ♦10", "labels")
	check(Cards.is_red(c(5, 2)), "diamond is red")
	check(not Cards.is_red(c(5, 0)), "spade is black")
	return true


func test_deck_is_full_and_shuffled() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var deck := Cards.new_deck(rng)
	check_eq(deck.size(), 52, "deck size")
	var seen := {}
	for card in deck:
		seen[card] = true
	check_eq(seen.size(), 52, "deck has no duplicates")
	var in_order := true
	for i in deck.size():
		if deck[i] != i:
			in_order = false
	check(not in_order, "deck is shuffled")
	return true


func test_holdem_categories() -> bool:
	var hands := [
		[c(14, 0), c(9, 1), c(7, 2), c(4, 3), c(2, 0)],
		[c(9, 0), c(9, 1), c(7, 2), c(4, 3), c(2, 0)],
		[c(9, 0), c(9, 1), c(7, 2), c(7, 3), c(2, 0)],
		[c(9, 0), c(9, 1), c(9, 2), c(7, 3), c(2, 0)],
		[c(5, 0), c(6, 1), c(7, 2), c(8, 3), c(9, 0)],
		[c(2, 1), c(6, 1), c(9, 1), c(11, 1), c(13, 1)],
		[c(9, 0), c(9, 1), c(9, 2), c(7, 3), c(7, 0)],
		[c(9, 0), c(9, 1), c(9, 2), c(9, 3), c(2, 0)],
		[c(5, 2), c(6, 2), c(7, 2), c(8, 2), c(9, 2)],
	]
	for i in hands.size():
		check_eq(Holdem.category_of(Holdem.evaluate(hands[i])), i, "category %s" % Holdem.CATEGORY_NAMES[i])
		if i > 0:
			check(Holdem.evaluate(hands[i - 1]) < Holdem.evaluate(hands[i]), "%s beats %s" % [Holdem.CATEGORY_NAMES[i], Holdem.CATEGORY_NAMES[i - 1]])
	var wheel := [c(14, 0), c(2, 1), c(3, 2), c(4, 3), c(5, 0)]
	check_eq(Holdem.category_of(Holdem.evaluate(wheel)), Holdem.Category.STRAIGHT, "A-2-3-4-5 is a straight")
	var six_high := [c(2, 0), c(3, 1), c(4, 2), c(5, 3), c(6, 0)]
	check(Holdem.evaluate(wheel) < Holdem.evaluate(six_high), "the wheel is the lowest straight")
	var no_wrap := [c(12, 0), c(13, 1), c(14, 2), c(2, 3), c(3, 0)]
	check_eq(Holdem.category_of(Holdem.evaluate(no_wrap)), Holdem.Category.HIGH_CARD, "Q-K-A-2-3 does not wrap")
	return true


func test_holdem_best_five_of_seven() -> bool:
	# Five hearts and three nines among seven cards: the flush is the best five.
	var seven := [c(14, 1), c(3, 1), c(9, 1), c(10, 1), c(2, 1), c(9, 0), c(9, 2)]
	check_eq(Holdem.category_of(Holdem.evaluate(seven)), Holdem.Category.FLUSH, "flush beats the trips it hides")
	# Six-card straight: the highest five count.
	var run := [c(4, 0), c(5, 1), c(6, 2), c(7, 3), c(8, 0), c(9, 1), c(13, 2)]
	var nine_high := [c(5, 1), c(6, 2), c(7, 3), c(8, 0), c(9, 1)]
	check_eq(Holdem.evaluate(run), Holdem.evaluate(nine_high), "the highest straight among seven cards")
	return true


func test_holdem_tiebreaks() -> bool:
	var board := [c(13, 0), c(8, 1), c(5, 2), c(3, 3), c(2, 0)]
	check_eq(Holdem.compare([c(14, 1), c(7, 2)], [c(12, 1), c(7, 3)], board), 1, "ace kicker beats queen")
	check_eq(Holdem.compare([c(13, 1), c(4, 2)], [c(13, 2), c(9, 3)], board), -1, "same pair, better kicker wins")
	check_eq(Holdem.compare([c(6, 1), c(4, 2)], [c(6, 2), c(4, 3)], board), 0, "identical straights split")
	var royal_board := [c(10, 0), c(11, 0), c(12, 0), c(13, 0), c(14, 0)]
	check_eq(Holdem.compare([c(2, 1), c(3, 1)], [c(9, 2), c(9, 3)], royal_board), 0, "board royal flush splits")
	var full_a := [c(9, 0), c(9, 1), c(9, 2), c(4, 3), c(4, 0)]
	var full_b := [c(8, 0), c(8, 1), c(8, 2), c(14, 3), c(14, 0)]
	check(Holdem.evaluate(full_a) > Holdem.evaluate(full_b), "nines full beats eights full")
	var two_trips := [c(9, 0), c(9, 1), c(9, 2), c(4, 3), c(4, 0), c(4, 1), c(2, 2)]
	check_eq(Holdem.category_of(Holdem.evaluate(two_trips)), Holdem.Category.FULL_HOUSE, "two sets of trips make a full house")
	return true


func test_holdem_hand_names() -> bool:
	check_eq(Holdem.hand_name([c(9, 0), c(9, 1)], []), "포켓 페어", "pocket pair name")
	check_eq(Holdem.hand_name([c(14, 0), c(9, 1)], []), "하이카드", "preflop high card")
	check_eq(Holdem.hand_name([c(14, 0), c(9, 1)], [c(14, 2), c(9, 3), c(2, 0)]), "투페어", "two pair on the flop")
	return true


func test_holdem_equity() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var aces := Holdem.estimate_equity([c(14, 0), c(14, 1)], [], 400, rng)
	var junk := Holdem.estimate_equity([c(7, 0), c(2, 1)], [], 400, rng)
	check(aces > 0.78 and aces < 0.92, "pocket aces win about 85%% preflop (%.3f)" % aces)
	check(junk > 0.25 and junk < 0.42, "7-2 offsuit wins about 35%% preflop (%.3f)" % junk)
	var nuts := Holdem.estimate_equity([c(14, 0), c(13, 0)], [c(12, 0), c(11, 0), c(10, 0)], 300, rng)
	check(nuts > 0.999, "royal flush on the flop cannot lose (%.3f)" % nuts)
	return true


func test_betting_check_check() -> bool:
	var br := BettingRound.new(30, 20, 2)
	check_eq(br.pot(), 4, "antes in pot")
	check_eq(br.stacks, [28, 18], "antes taken")
	br.apply(BettingRound.Action.CALL)
	check(not br.finished, "one check does not end the round")
	check_eq(br.actor, 1, "turn passes to opponent")
	br.apply(BettingRound.Action.CALL)
	check(br.finished, "check-check ends the round")
	check_eq(br.folded, -1, "nobody folded")
	return true


func test_betting_fold() -> bool:
	var br := BettingRound.new(30, 20, 2)
	br.apply(BettingRound.Action.RAISE, 5)
	br.apply(BettingRound.Action.FOLD)
	check(br.finished, "fold ends the round")
	check_eq(br.folded, 1, "opponent folded")
	var stacks := br.payout(-1)
	check_eq(stacks, [30 + 2, 20 - 2], "folder loses only the ante, raise comes back")
	return true


func test_betting_raise_call() -> bool:
	var br := BettingRound.new(30, 20, 2)
	br.apply(BettingRound.Action.RAISE, 6)
	check_eq(br.to_call(1), 6, "opponent must call 6")
	br.apply(BettingRound.Action.RAISE, 4)
	check_eq(br.to_call(0), 4, "player must call the re-raise")
	br.apply(BettingRound.Action.CALL)
	check(br.finished, "call ends the round")
	check_eq(br.pot(), 4 + 10 + 10, "pot after raise, re-raise, call")
	var stacks := br.payout(0)
	check_eq(stacks[0] + stacks[1], 50, "chips conserved")
	check_eq(stacks, [28 - 10 + 24, 18 - 10], "winner takes the pot")
	return true


func test_betting_short_all_in_refund() -> bool:
	var br := BettingRound.new(40, 10, 2)
	br.apply(BettingRound.Action.ALL_IN)
	check_eq(br.committed[0], 8, "all-in is capped at what the opponent can match")
	br.apply(BettingRound.Action.CALL)
	check(br.finished, "call of all-in ends the round")
	check_eq(br.stacks[1], 0, "opponent is all in")
	check_eq(br.pot(), 4 + 16, "pot holds matched chips only")
	var stacks := br.payout(1)
	check_eq(stacks[0] + stacks[1], 50, "chips conserved")
	# Opponent raises more than the player can call.
	var round2 := BettingRound.new(6, 40, 2)
	round2.apply(BettingRound.Action.CALL)
	round2.apply(BettingRound.Action.RAISE, 30)
	check_eq(round2.committed[1], 4, "raise capped at player's stack")
	round2.apply(BettingRound.Action.CALL)
	check(round2.finished, "short call finishes")
	check_eq(round2.committed[0], round2.committed[1], "committed equal after refund")
	return true


func test_betting_raise_cap() -> bool:
	var br := BettingRound.new(100, 100, 1)
	for i in BettingRound.MAX_RAISES:
		check(br.can_raise(), "raise %d allowed" % i)
		br.apply(BettingRound.Action.RAISE, 2)
	check(not br.can_raise(), "raise cap reached")
	br.apply(BettingRound.Action.RAISE, 2)
	check(br.finished, "capped raise turns into a call and ends the round")
	return true


func test_payout_split() -> bool:
	var br := BettingRound.new(10, 10, 3)
	br.apply(BettingRound.Action.CALL)
	br.apply(BettingRound.Action.CALL)
	var stacks := br.payout(-1)
	check_eq(stacks, [10, 10], "even split on a tie")
	return true



func test_betting_carried_pot() -> bool:
	var first := BettingRound.new(30, 20, 2)
	first.apply(BettingRound.Action.RAISE, 4)
	first.apply(BettingRound.Action.CALL)
	check(first.finished, "first round finished")
	var second := BettingRound.new(first.stacks[0], first.stacks[1], 0, 0, first.pot())
	check_eq(second.pot(), 12, "second round starts with the first round's pot")
	check(not second.finished, "second round is open")
	second.apply(BettingRound.Action.RAISE, 3)
	second.apply(BettingRound.Action.CALL)
	var stacks := second.payout(1)
	check_eq(stacks[0] + stacks[1], 50, "chips conserved across two rounds")
	check_eq(stacks[1], 14 - 3 + 18, "opponent wins both rounds' chips")
	return true



func test_ai_plan_and_tells() -> bool:
	var calc := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "test", 123)
	check_eq(calc.make_plan(0.9), OpponentAI.Plan.STRONG, "strong hand plan")
	check_eq(calc.make_plan(0.6), OpponentAI.Plan.MEDIUM, "medium hand plan")
	var taps_when_bluffing := 0
	var taps_when_strong := 0
	for i in 1000:
		if calc.tell_for(OpponentAI.Plan.BLUFF) == "tap":
			taps_when_bluffing += 1
		if calc.tell_for(OpponentAI.Plan.STRONG) == "tap":
			taps_when_strong += 1
	check(taps_when_bluffing > 700, "calculator taps when bluffing (%d/1000)" % taps_when_bluffing)
	check(taps_when_strong < 200, "calculator rarely taps otherwise (%d/1000)" % taps_when_strong)
	var bluffer := OpponentAI.new(OpponentAI.Personality.BLUFFER, "test", 99)
	var bluffs := 0
	for i in 1000:
		if bluffer.make_plan(0.2) == OpponentAI.Plan.BLUFF:
			bluffs += 1
	check(bluffs > 300 and bluffs < 500, "bluffer bluffs about 40%% of weak hands (%d/1000)" % bluffs)
	check(OpponentAI.tell_text("tap") != "", "tell has text")
	check(calc.line_for("greet") != "", "line exists")
	return true


func test_ai_decisions_are_legal() -> bool:
	var ai := OpponentAI.new(OpponentAI.Personality.BLUFFER, "test", 5)
	for plan in [OpponentAI.Plan.STRONG, OpponentAI.Plan.MEDIUM, OpponentAI.Plan.BLUFF, OpponentAI.Plan.WEAK]:
		for to_call in [0, 4]:
			for i in 50:
				var d := ai.decide(plan, 0.5, to_call, 10, true, 8, 0.5)
				var action: int = d["action"]
				check(action in [BettingRound.Action.FOLD, BettingRound.Action.CALL, BettingRound.Action.RAISE], "valid action")
				if action == BettingRound.Action.FOLD:
					check(to_call > 0, "never folds when it can check")
				if action == BettingRound.Action.RAISE:
					check(d["amount"] >= 1 and d["amount"] <= 8, "raise within limit")
	var no_raise := ai.decide(OpponentAI.Plan.STRONG, 0.95, 0, 10, false, 0, 0.5)
	check_eq(no_raise["action"], BettingRound.Action.CALL, "strong hand checks when raising is impossible")
	return true



func test_ai_tilt() -> bool:
	var calm := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "a", 5)
	var angry := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "b", 5)
	angry.add_tilt(5)
	check_eq(angry.tilt, OpponentAI.MAX_TILT, "tilt is capped")
	var calm_bluffs := 0
	var angry_bluffs := 0
	for i in 2000:
		if calm.make_plan(0.2) == OpponentAI.Plan.BLUFF:
			calm_bluffs += 1
		if angry.make_plan(0.2) == OpponentAI.Plan.BLUFF:
			angry_bluffs += 1
	check(angry_bluffs > calm_bluffs + 300, "tilted monster bluffs much more (%d vs %d)" % [angry_bluffs, calm_bluffs])
	angry.add_tilt(-9)
	check_eq(angry.tilt, 0, "tilt cools down to zero")
	return true


func test_tell_notebook() -> bool:
	var book := TellNotebook.new()
	book.record("goblin", "tap", OpponentAI.Plan.BLUFF)
	book.record("goblin", "tap", OpponentAI.Plan.BLUFF)
	book.record("goblin", "tap", OpponentAI.Plan.STRONG)
	book.record("goblin", "", OpponentAI.Plan.BLUFF)
	check_eq(book.count("goblin", "tap", "seen"), 3, "seen count")
	check_eq(book.count("goblin", "tap", "bluff"), 2, "bluff count")
	check_eq(book.count("goblin", "tap", "strong"), 1, "strong count")
	check_eq(book.count("rat", "tap", "seen"), 0, "other opponent empty")
	var lines := book.summary("goblin")
	check_eq(lines.size(), 1, "one line per tell")
	check(lines[0].contains("탁자 두드리기") and lines[0].contains("허세 2"), "summary text: " + lines[0])
	return true


func test_betting_blinds() -> bool:
	var br := BettingRound.new(30, 20, 0)
	br.post_blinds(0, 1, 2)
	check_eq(br.pot(), 3, "blinds in the pot")
	check_eq(br.actor, 0, "small blind acts first before the flop")
	check_eq(br.to_call(0), 1, "small blind owes one more")
	br.apply(BettingRound.Action.CALL)
	check(not br.finished, "big blind still has the option")
	check_eq(br.actor, 1, "big blind's turn")
	check_eq(br.to_call(1), 0, "big blind can check")
	br.apply(BettingRound.Action.CALL)
	check(br.finished, "limp and check ends preflop")
	check_eq(br.pot(), 4, "pot after limp")
	var br2 := BettingRound.new(20, 30, 0)
	br2.post_blinds(1, 1, 2)
	check_eq(br2.actor, 1, "opponent on the button acts first")
	br2.apply(BettingRound.Action.RAISE, 4)
	check_eq(br2.to_call(0), 4, "big blind faces the raise")
	br2.apply(BettingRound.Action.FOLD)
	var stacks := br2.payout(-1)
	check_eq(stacks, [18, 32], "big blind folds and loses the blind")
	var short := BettingRound.new(1, 30, 0)
	short.post_blinds(0, 1, 2)
	check(short.finished, "a small blind that is all in cannot act")
	check_eq(short.payout(0), [2, 29], "all-in blind wins only what was matched")
	return true


func test_ai_replan() -> bool:
	var ai := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "t", 77)
	check_eq(ai.replan(OpponentAI.Plan.WEAK, 0.9), OpponentAI.Plan.STRONG, "improved hand becomes strong")
	var barrels := 0
	for i in 1000:
		if ai.replan(OpponentAI.Plan.BLUFF, 0.2) == OpponentAI.Plan.BLUFF:
			barrels += 1
	check(barrels > 700, "a bluff usually keeps barrelling on a weak hand (%d/1000)" % barrels)
	return true


## Plays many full heads-up hold'em hands AI vs AI and checks no chips appear or vanish.
func test_holdem_hand_simulation() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var brains := [OpponentAI.new(OpponentAI.Personality.CALCULATOR, "a", 11), OpponentAI.new(OpponentAI.Personality.BLUFFER, "b", 22)]
	var stacks: Array[int] = [30, 24]
	var total := 54
	var hands := 0
	var broken := false
	while hands < 120 and stacks[0] > 0 and stacks[1] > 0:
		hands += 1
		var button := hands % 2
		var deck := Cards.new_deck(rng)
		var holes := [[deck[0], deck[1]], [deck[2], deck[3]]]
		var full_board := [deck[4], deck[5], deck[6], deck[7], deck[8]]
		var br := BettingRound.new(stacks[0], stacks[1], 0)
		br.post_blinds(button, 1, 2)
		for street in 4:
			if street > 0:
				if br.folded >= 0 or br.stacks[0] == 0 or br.stacks[1] == 0:
					break
				br = BettingRound.new(br.stacks[0], br.stacks[1], 0, 1 - button, br.pot())
			var board := full_board.slice(0, Holdem.BOARD_SIZE[street])
			var steps := 0
			while not br.finished and steps < 20:
				steps += 1
				var seat := br.actor
				var eq := Holdem.estimate_equity(holes[seat], board, 40, rng)
				var plan: int = brains[seat].make_plan(eq)
				var d: Dictionary = brains[seat].decide(plan, eq, br.to_call(seat), br.pot(), br.can_raise(seat), br.max_raise(seat), 0.5)
				br.apply(d["action"], d["amount"])
			if not br.finished:
				broken = true
				break
			if br.folded >= 0:
				break
		if broken:
			break
		var winner := -1
		if br.folded < 0:
			var result := Holdem.compare(holes[0], holes[1], full_board)
			winner = 0 if result > 0 else (1 if result < 0 else -1)
		stacks = br.payout(winner)
		if stacks[0] + stacks[1] != total or stacks[0] < 0 or stacks[1] < 0:
			broken = true
			break
	check(not broken, "every hold'em hand finishes and conserves chips")
	check(hands > 5, "simulated %d hands" % hands)
	return true


## Floor 2 teaches that habits differ per monster: the careful mimic's habit means strength,
## the reckless imp's habit means a bluff (the opposite of floor 1).
func test_floor2_habits_flip_the_lesson() -> bool:
	var mimic := OpponentAI.new(OpponentAI.Personality.MIMIC, "m", 31)
	var imp := OpponentAI.new(OpponentAI.Personality.IMP, "i", 32)
	var lid_strong := 0
	var lid_bluff := 0
	var giggle_bluff := 0
	var giggle_strong := 0
	for i in 1000:
		if mimic.tell_for(OpponentAI.Plan.STRONG) == "lid":
			lid_strong += 1
		if mimic.tell_for(OpponentAI.Plan.BLUFF) == "lid":
			lid_bluff += 1
		if imp.tell_for(OpponentAI.Plan.BLUFF) == "giggle":
			giggle_bluff += 1
		if imp.tell_for(OpponentAI.Plan.STRONG) == "giggle":
			giggle_strong += 1
	check(lid_strong > 700 and lid_bluff < 220, "mimic rattles its lid when strong (%d vs %d)" % [lid_strong, lid_bluff])
	check(giggle_bluff > 650 and giggle_strong < 250, "imp giggles when bluffing (%d vs %d)" % [giggle_bluff, giggle_strong])
	check(OpponentAI.tell_text("lid") != "" and OpponentAI.tell_short("giggle") != "giggle", "new habits have Korean text")
	for kind in ["greet", "raise", "call", "check", "fold", "win", "lose", "tilt"]:
		check(mimic.line_for(kind) != "" and imp.line_for(kind) != "", "lines for " + kind)
	return true


func test_growth_companions_and_stakes() -> bool:
	var game: Node = root.get_node("Game")
	check(not game.persist, "tests never touch the save file")
	game.upgrades = {}
	game.game_over()
	check_eq(game.blinds(), [1, 2], "floor 1 blinds")
	game.floor_number = 2
	check_eq(game.blinds(), [2, 4], "floor 2 blinds double")
	check(game.opponent("mimic")["chips"] > game.opponent("goblin")["chips"] * 2, "floor 2 monsters are richer")
	game.floor_number = 1
	# Beating a monster: it joins, pays a bounty and earns infamy.
	var chips_before: int = game.soul_chips
	var infamy_before: int = game.infamy
	game.mark_defeated("rat")
	var bounty: int = game.claim_bounty("rat")
	check_eq(bounty, 8, "rat bounty")
	check_eq(game.soul_chips, chips_before + 8, "bounty is added to soul chips")
	check_eq(game.infamy, infamy_before + 3, "beating a floor-1 monster gives 3 infamy")
	check(game.has_companion("rat"), "rat joined")
	check_eq(game.companion_names(), ["쥐 허풍쟁이"], "companion names")
	# Every skill is one use for the whole run; it never refills.
	game.mark_defeated("goblin")
	check_eq(game.charges_left("rat"), 1, "rat has one peek")
	check_eq(game.charges_left("goblin"), 1, "goblin has one calculation")
	check(game.use_companion("rat"), "peek once")
	check(not game.use_companion("rat"), "no second peek")
	game.floor_number = 2
	check_eq(game.charges_left("rat"), 0, "a spent skill stays spent on the next floor")
	game.floor_number = 1
	game.game_over()
	check(game.companions.is_empty(), "companions leave when the run ends")
	return true


func test_growth_infamy_upgrades() -> bool:
	var game: Node = root.get_node("Game")
	game.upgrades = {}
	game.infamy = 0
	game.game_over()
	check(not game.buy_upgrade("purse"), "cannot buy without infamy")
	game.infamy = 100
	var start: int = game.soul_chips
	check(game.buy_upgrade("purse"), "buy purse")
	check_eq(game.upgrade_level("purse"), 1, "purse level 1")
	check_eq(game.soul_chips, start + 5, "purse pays out at the start of a run")
	check_eq(game.infamy, 95, "purse cost 5")
	check_eq(game.upgrade_cost("purse"), 10, "next purse level costs more")
	game.game_over()
	check_eq(game.soul_chips, game.START_CHIPS + 5, "next run starts richer")
	# Rumor: reputation starts at 25% instead of 50%.
	check(is_equal_approx(game.bluff_reputation(), 0.5), "reputation starts at half")
	game.buy_upgrade("rumor")
	check(is_equal_approx(game.bluff_reputation(), 0.25), "rumor lowers it to a quarter")
	check(game.upgrade_maxed("rumor") and not game.buy_upgrade("rumor"), "rumor has one level")
	# Hands: one more use of every companion skill.
	game.buy_upgrade("hands")
	game.mark_defeated("imp")
	check_eq(game.charges_left("imp"), 2, "hands gives a second whisper")
	# Soul: one revive per run.
	check(not game.try_revive(), "no revive without the upgrade")
	game.buy_upgrade("soul")
	check(game.try_revive(), "revive once")
	check_eq(game.soul_chips, game.REVIVE_CHIPS, "revive gives ten chips")
	check(not game.try_revive(), "only once per run")
	game.game_over()
	check(game.try_revive(), "revive comes back next run")
	# Floor clear pays 5 x floor.
	var before: int = game.infamy
	game.floor_number = 1
	game.add_infamy(5)
	check_eq(game.infamy, before + 5, "infamy adds up")
	game.upgrades = {}
	game.infamy = 0
	game.game_over()
	return true


func test_odd_even_tells_and_reads() -> bool:
	check_eq(OddEven.parity_of(3), OddEven.ODD, "3 is odd")
	check_eq(OddEven.parity_of(4), OddEven.EVEN, "4 is even")
	check_eq(OddEven.parity_name(OddEven.ODD), "홀", "odd is 홀")
	# The mimic's lid gives away odd; the imp's giggle gives away even.
	var mimic := OddEven.new(OpponentAI.new(OpponentAI.Personality.MIMIC, "m", 5), 11)
	var imp := OddEven.new(OpponentAI.new(OpponentAI.Personality.IMP, "i", 6), 12)
	var lid_odd := 0
	var lid_even := 0
	var giggle_even := 0
	var giggle_odd := 0
	for i in 1000:
		if mimic.tell_for(OddEven.ODD) == "lid":
			lid_odd += 1
		if mimic.tell_for(OddEven.EVEN) == "lid":
			lid_even += 1
		if imp.tell_for(OddEven.EVEN) == "giggle":
			giggle_even += 1
		if imp.tell_for(OddEven.ODD) == "giggle":
			giggle_odd += 1
	check(lid_odd > 650 and lid_even < 250, "mimic's lid means odd (%d vs %d)" % [lid_odd, lid_even])
	check(giggle_even > 650 and giggle_odd < 250, "imp's giggle means even (%d vs %d)" % [giggle_even, giggle_odd])
	# Hidden counts are 1..5 and match the parity the monster chose.
	for i in 200:
		var count := mimic.monster_hide()
		check(count >= 1 and count <= 5 and OddEven.parity_of(count) == mimic.monster_history.back(), "hidden count %d fits its parity" % count)
	# A player who always hides odd gets read.
	var reader := OddEven.new(OpponentAI.new(OpponentAI.Personality.MIMIC, "m", 7), 13)
	for i in 8:
		reader.remember_player(OddEven.ODD)
	var read := reader.read_player()
	check_eq(read["parity"], OddEven.ODD, "the monster reads a player who always hides odd")
	check(read["confidence"] > 0.5, "and is confident about it (%.2f)" % read["confidence"])
	# A player who always switches gets read too.
	var switcher := OddEven.new(OpponentAI.new(OpponentAI.Personality.IMP, "i", 8), 14)
	for i in 9:
		switcher.remember_player(i % 2)
	check_eq(switcher.read_player()["parity"], OddEven.ODD, "after ...0,1,0 the switcher is expected to switch to odd")
	# With no history the read is a coin flip with no confidence.
	var fresh := OddEven.new(OpponentAI.new(OpponentAI.Personality.IMP, "i", 9), 15)
	check(is_equal_approx(fresh.read_player()["confidence"], 0.0), "no read without history")
	# Bets stay in range; the bold imp bets bigger than the careful mimic on average.
	var mimic_total := 0
	var imp_total := 0
	for i in 400:
		var a := mimic.monster_bet(0.2, 2, 10)
		var b := imp.monster_bet(0.2, 2, 10)
		check(a >= 2 and a <= 10 and b >= 2 and b <= 10, "bets within 2..10")
		mimic_total += a
		imp_total += b
	check(imp_total > mimic_total, "the imp bets bigger than the mimic (%d vs %d)" % [imp_total, mimic_total])
	return true


func test_odd_even_floor_setup() -> bool:
	var game: Node = root.get_node("Game")
	check_eq(game.floor_game(1), "holdem", "floor 1 plays hold'em")
	check_eq(game.floor_game(2), "oddeven", "floor 2 plays odd-even")
	check_eq(game.floor_game(3), "blackjack", "floor 3 plays blackjack")
	check_eq(game.floor_game(4), "liar", "floor 4 plays liar's dice")
	check_eq(game.floor_game(5), "rest", "floor 5 is the rest floor")
	check_eq(game.floor_game(10), "holdem", "the floor 10 boss plays poker")
	check(game.GAME_SCENES.has("oddeven"), "odd-even has a table scene")
	var notebook := TellNotebook.new()
	notebook.record_parity("mimic", "lid", OddEven.ODD)
	notebook.record_parity("mimic", "lid", OddEven.ODD)
	notebook.record_parity("mimic", "lid", OddEven.EVEN)
	check_eq(notebook.summary("mimic"), ["뚜껑 덜컥 3번 → 홀 2 · 짝 1"], "the notebook writes odd and even counts")
	return true


func test_opening_story_script() -> bool:
	var count := OpeningStory.scene_count()
	check(count >= 4 and count <= 6, "the opening has 4-6 scenes (%d)" % count)
	var images := {}
	for i in count:
		var scene: Dictionary = OpeningStory.SCENES[i]
		var lines: Array = scene["lines"]
		check(lines.size() >= 1 and lines.size() <= 2, "scene %d has one or two lines" % (i + 1))
		for line: String in lines:
			check(line.length() > 0 and line.length() <= 30, "scene %d's line stays short: %s" % [i + 1, line])
		check(ResourceLoader.exists(scene["image"]), "scene %d has a picture" % (i + 1))
		var texture: Texture2D = load(scene["image"])
		check(texture != null and texture.get_width() == 320 and texture.get_height() == 180, "scene %d's picture is 320x180" % (i + 1))
		check(not images.has(scene["image"]), "scene %d has its own picture" % (i + 1))
		images[scene["image"]] = true
		check_eq(OpeningStory.scene_text(i), "\n".join(lines), "scene %d text joins its lines" % (i + 1))
	var text: String = OpeningStory.scene_text(0)
	check_eq(OpeningStory.visible_count(text, 0.0), 0, "the typewriter starts empty")
	var part := OpeningStory.visible_count(text, 0.5)
	check(part > 0 and part < text.length(), "the typewriter is partway after half a second (%d)" % part)
	check_eq(OpeningStory.visible_count(text, 99.0), text.length(), "the typewriter ends at the full text")
	check_eq(OpeningStory.visible_count(text, -1.0), 0, "a negative time shows nothing")
	check(OpeningStory.should_play(false), "a new save plays the opening")
	check(not OpeningStory.should_play(true), "a save that has seen it skips the opening")
	return true


func _opening_scene() -> Control:
	var scene: Control = load("res://scenes/opening.tscn").instantiate()
	scene.exit_on_finish = false
	scene.transition_time = 0.0
	scene._ready()  # not in the tree: this script runs inside _initialize, so no automatic _ready yet
	return scene


func _key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


## Stepping through the scene node: first press completes the line, the next moves on, the last
## ends the story; skip and Esc end it from anywhere.
func test_opening_story_scene_flow() -> bool:
	var scene := _opening_scene()
	var ended := []
	scene.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	check_eq(scene.index, 0, "starts on scene 1")
	check(scene.typing, "the first line starts typing")
	check_eq(scene._label.visible_characters, 0, "nothing is shown at first")
	scene._process(0.4)
	var shown: int = scene._label.visible_characters
	check(shown > 0 and shown < scene.current_text().length(), "the typewriter is partway (%d)" % shown)
	check(scene._skip_button.visible, "the skip control is visible")
	scene.advance()
	check(not scene.typing and scene._label.visible_characters == -1, "first press completes the line")
	check_eq(scene.index, 0, "the first press does not change scenes")
	for i in range(1, OpeningStory.scene_count()):
		scene.advance()
		check_eq(scene.index, i, "press moves to scene %d" % (i + 1))
		check_eq(scene.current_text(), OpeningStory.scene_text(i), "scene %d shows its own text" % (i + 1))
		check(scene.typing and scene._label.visible_characters == 0, "scene %d starts typing from empty" % (i + 1))
		scene.advance()
		check(not scene.typing, "scene %d completes on the next press" % (i + 1))
	check(not scene.done, "the story is not over until the last scene is dismissed")
	scene.advance()
	check(scene.done and not scene.skipped, "dismissing the last scene ends the story")
	check_eq(ended, [false], "finished is emitted once, not as a skip")
	scene.advance()
	scene.skip()
	check_eq(ended.size(), 1, "nothing happens after the end")
	scene.free()

	# Skip button and Esc end it from the middle; Space / Enter / click all advance.
	scene = _opening_scene()
	ended.clear()
	scene.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	scene._unhandled_input(_key_event(KEY_SPACE))
	scene._unhandled_input(_key_event(KEY_ENTER))
	check_eq(scene.index, 1, "Space then Enter: finish the line, move on")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	scene._unhandled_input(click)
	scene._unhandled_input(click)
	check_eq(scene.index, 2, "two clicks: finish the line, move on")
	var echo := _key_event(KEY_SPACE)
	echo.echo = true
	scene._unhandled_input(echo)
	check(scene.typing, "a held key's repeats do not skip lines")
	scene._unhandled_input(_key_event(KEY_ESCAPE))
	check(scene.done and scene.skipped, "Esc skips the rest of the story")
	check_eq(ended, [true], "finished reports the skip")
	scene.free()

	scene = _opening_scene()
	scene._skip_button.pressed.emit()
	check(scene.done and scene.skipped, "the skip button skips the story")
	scene.free()
	return true


## story_seen starts false, survives a save and load, and is what decides whether START plays it.
func test_opening_story_seen_flag() -> bool:
	var game: Node = root.get_node("Game")
	var saved := [game.story_seen, game.persist, game.meta_path]
	check(not game.story_seen, "a fresh game has not seen the story")
	game.persist = true
	game.meta_path = "user://test_opening_meta.cfg"
	game.story_seen = true
	game.save_meta()
	game.story_seen = false
	game.load_meta()
	check(game.story_seen, "story_seen is saved and loaded")
	game.story_seen = false
	game.save_meta()
	game.story_seen = true
	game.load_meta()
	check(not game.story_seen, "an unseen story stays unseen after loading")
	DirAccess.remove_absolute(game.meta_path)
	game.story_seen = saved[0]
	game.persist = saved[1]
	game.meta_path = saved[2]
	return true
