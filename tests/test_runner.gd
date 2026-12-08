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
		"test_blackjack_totals",
		"test_blackjack_compare_and_costs",
		"test_blackjack_monster_reads",
		"test_blackjack_tells",
		"test_blackjack_floor_setup",
		"test_liars_dice_rules",
		"test_liars_dice_odds_and_plans",
		"test_liars_dice_monster_reads",
		"test_liars_dice_bids_are_legal",
		"test_liars_dice_tells",
		"test_liars_dice_floor_setup",
		"test_armor_and_cerberus_everywhere",
		"test_rest_floor",
		"test_opening_story_script",
		"test_opening_story_scene_flow",
		"test_opening_story_seen_flag",
		"test_early_stakes_curve",
		"test_early_fear_lines",
		"test_early_tell_clarity",
		"test_early_first_read_and_tips",
		"test_early_first_hand_deck",
		"test_early_sfx_dropins",
		"test_music_tracks",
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
	check_eq(game.blinds(), [2, 4], "floor 1 blinds")
	game.floor_number = 2
	check_eq(game.blinds(), [4, 8], "floor 2 blinds double")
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
	check_eq(game.soul_chips, 20, "revive gives 5u: 20 chips on floor 1")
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


func _bj(ranks: Array) -> Array:
	var out := []
	for i in ranks.size():
		out.append(Cards.make(ranks[i], i % 4))
	return out


func test_blackjack_totals() -> bool:
	check_eq(Blackjack.total(_bj([13, 7])), 17, "K+7 is 17")
	check_eq(Blackjack.total(_bj([14, 6])), 17, "A+6 is soft 17")
	check(Blackjack.is_soft(_bj([14, 6])), "A+6 is soft")
	check_eq(Blackjack.total(_bj([14, 6, 10])), 17, "A+6+10: the ace drops to 1")
	check(not Blackjack.is_soft(_bj([14, 6, 10])), "and is no longer soft")
	check_eq(Blackjack.total(_bj([14, 14, 9])), 21, "A+A+9 is 21")
	check(Blackjack.is_natural(_bj([14, 12])), "A+Q is a natural")
	check(not Blackjack.is_natural(_bj([7, 7, 7])), "7+7+7 is 21 but not a natural")
	check(Blackjack.is_bust(_bj([10, 6, 9])), "25 busts")
	check_eq(Blackjack.hand_text(_bj([14, 13])), "블랙잭", "natural name")
	check_eq(Blackjack.hand_text(_bj([14, 5])), "소프트 16", "soft name")
	check_eq(Blackjack.hand_text(_bj([10, 6, 9])), "25 버스트", "bust name")
	# Stacked cards come out first, then the shuffled deck; peek shows the next one.
	var game := Blackjack.new(OpponentAI.new(OpponentAI.Personality.ARMOR, "a", 1), 2)
	game.stacked = [Cards.make(9, 0), Cards.make(3, 1)]
	check_eq(game.peek_next(), Cards.make(9, 0), "peek shows the stacked card")
	check_eq(game.draw(), Cards.make(9, 0), "draw takes it")
	check_eq(game.draw(), Cards.make(3, 1), "then the next stacked card")
	var seen := {}
	for i in 52:
		seen[game.peek_next()] = true
		check_eq(game.draw(), game.deck[i], "after the stack the deck deals in order")
	check_eq(seen.size(), 52, "a fresh deck has 52 different cards")
	return true


func test_blackjack_compare_and_costs() -> bool:
	check_eq(Blackjack.compare(_bj([10, 9]), _bj([10, 8])), 1, "19 beats 18")
	check_eq(Blackjack.compare(_bj([10, 8]), _bj([9, 9])), 0, "18 pushes 18")
	check_eq(Blackjack.compare(_bj([10, 6, 9]), _bj([2, 3])), -1, "a bust loses to anything")
	check_eq(Blackjack.compare(_bj([10, 6, 9]), _bj([10, 5, 9])), 0, "both bust is a push")
	check_eq(Blackjack.compare(_bj([14, 13]), _bj([7, 7, 7])), 1, "a natural beats a three-card 21")
	check_eq(Blackjack.compare(_bj([7, 7, 7]), _bj([14, 13])), -1, "and loses to one the other way")
	check_eq(Blackjack.surrender_cost(3), 2, "surrendering 3 costs 2 (rounded up)")
	check_eq(Blackjack.surrender_cost(6), 3, "surrendering a doubled 6 costs 3")
	check_eq(Blackjack.plan_for_final(_bj([5, 6, 3])), OpponentAI.Plan.BLUFF, "doubling into 14 is a bluff")
	check_eq(Blackjack.plan_for_final(_bj([5, 6, 9])), OpponentAI.Plan.STRONG, "doubling into 20 is strong")
	check(Blackjack.strength(_bj([10, 10])) > Blackjack.strength(_bj([10, 6])), "20 is stronger than 16")
	return true


func test_blackjack_monster_reads() -> bool:
	var game := Blackjack.new(OpponentAI.new(OpponentAI.Personality.ARMOR, "a", 3), 4)
	check(is_equal_approx(game.stand_line(), 17.0), "the monster assumes players stop at 17")
	for i in 6:
		game.learn_showdown(_bj([10, 4]), false)
	check(game.stand_line() < 16.0, "a player who stops on 14 gets read (%.1f)" % game.stand_line())
	check_eq(game.read_kind("stand"), "read_stand", "and the monster says so")
	# With the low stand line the monster stops on a lower total against a face-down card.
	var guess := game.estimate_player([], 1, true)
	check(guess < 16.0, "it expects a low total from a stopped hand (%.1f)" % guess)
	check(not game.should_hit(_bj([10, 7]), guess), "the careful armor stands on 17")
	check(game.should_hit(_bj([10, 4]), guess), "and hits 14")
	# Bluffed doubles make it take doubles more often.
	var fresh := Blackjack.new(OpponentAI.new(OpponentAI.Personality.ARMOR, "a", 5), 6)
	var before := fresh.double_bluff_rate(0.5)
	for i in 4:
		fresh.learn_showdown(_bj([10, 3]), true)
	check(fresh.double_bluff_rate(0.5) > before + 0.2, "bluffed doubles get remembered (%.2f > %.2f)" % [fresh.double_bluff_rate(0.5), before])
	check_eq(fresh.read_kind("answer"), "read_double", "and it says it read them")
	var takes_fresh := 0
	var takes_read := 0
	var calm := Blackjack.new(OpponentAI.new(OpponentAI.Personality.ARMOR, "a", 7), 8)
	for i in 300:
		calm.surrender_streak = 0
		fresh.surrender_streak = 0
		if calm.answer_double(_bj([10, 5]), 0.2):
			takes_fresh += 1
		if fresh.answer_double(_bj([10, 5]), 0.2):
			takes_read += 1
	check(takes_read > takes_fresh, "a read monster takes more doubles on 15 (%d vs %d)" % [takes_read, takes_fresh])
	# A player who surrenders to doubles gets bluff-doubled more.
	var timid := Blackjack.new(OpponentAI.new(OpponentAI.Personality.CERBERUS, "c", 9), 10)
	var bold := Blackjack.new(OpponentAI.new(OpponentAI.Personality.CERBERUS, "c", 9), 10)
	for i in 5:
		timid.learn_answer(true)
		bold.learn_answer(false)
	check_eq(timid.read_kind("double"), "read_scared", "it notices a player who folds to doubles")
	var bluffs_timid := 0
	var bluffs_bold := 0
	for i in 400:
		if timid.wants_double(_bj([10, 4]), OpponentAI.Plan.BLUFF):
			bluffs_timid += 1
		if bold.wants_double(_bj([10, 4]), OpponentAI.Plan.BLUFF):
			bluffs_bold += 1
	check(bluffs_timid > bluffs_bold, "and bluff-doubles them more (%d vs %d)" % [bluffs_timid, bluffs_bold])
	check(not timid.wants_double(_bj([10, 4, 2]), OpponentAI.Plan.STRONG), "doubling is only on the first two cards")
	# The bold cerberus chases more than the careful armor.
	var armor_hits := 0
	var pup_hits := 0
	var armor := Blackjack.new(OpponentAI.new(OpponentAI.Personality.ARMOR, "a", 11), 12)
	for i in 400:
		if armor.should_hit(_bj([10, 7]), 19.5):
			armor_hits += 1
		if timid.should_hit(_bj([10, 7]), 19.5):
			pup_hits += 1
	check(pup_hits > armor_hits, "cerberus chases a 17 harder than the armor (%d vs %d)" % [pup_hits, armor_hits])
	return true


func test_blackjack_tells() -> bool:
	var armor := OpponentAI.new(OpponentAI.Personality.ARMOR, "a", 13)
	var pup := OpponentAI.new(OpponentAI.Personality.CERBERUS, "c", 14)
	var helmet_bluff := 0
	var helmet_strong := 0
	var wag_strong := 0
	var wag_bluff := 0
	for i in 1000:
		if armor.tell_for(OpponentAI.Plan.BLUFF) == "helmet":
			helmet_bluff += 1
		if armor.tell_for(OpponentAI.Plan.STRONG) == "helmet":
			helmet_strong += 1
		if pup.tell_for(OpponentAI.Plan.STRONG) == "wag":
			wag_strong += 1
		if pup.tell_for(OpponentAI.Plan.BLUFF) == "wag":
			wag_bluff += 1
	check(helmet_bluff > 600 and helmet_strong < 250, "the helmet hops on a bluff (%d vs %d)" % [helmet_bluff, helmet_strong])
	check(wag_strong > 600 and wag_bluff < 250, "the tail wags on a strong hand (%d vs %d)" % [wag_strong, wag_bluff])
	for kind in ["greet", "hit", "read_double", "read_scared", "read_stand"]:
		check(armor.line_for(kind) != "" and pup.line_for(kind) != "", "both have a %s line" % kind)
	return true


func test_blackjack_floor_setup() -> bool:
	var game: Node = root.get_node("Game")
	check(game.GAME_SCENES.has("blackjack") and ResourceLoader.exists(game.GAME_SCENES["blackjack"]), "blackjack has a table scene")
	var floor3: Dictionary = game.FLOORS[3]
	check_eq(floor3["opponents"], ["armor", "cerberus"], "floor 3 has the armor and the cerberus")
	for id in floor3["opponents"]:
		check(game.opponents.has(id), "%s is a known opponent" % id)
		check(game.COMPANION_SKILLS.has(id), "%s can join as a companion" % id)
	check(game.LAST_BUILT_FLOOR >= 3, "floor 3 is built")
	for id in ["goblin", "rat", "mimic", "imp"]:
		var skill: Dictionary = game.companion_skill(id, "blackjack")
		check_eq(skill["desc"], game.GAME_SKILLS["blackjack"][id]["desc"], "%s has a blackjack ability (%s)" % [id, skill["skill"]])
		check(skill["desc"] != game.companion_skill(id, "holdem")["desc"], "%s's blackjack ability differs from poker" % id)
		check_eq(skill["charges"], 1, "%s's ability works once per run" % id)
	check_eq(game.companion_skill("rat", "")["skill"], game.COMPANION_SKILLS["rat"]["skill"], "other games keep the old abilities")
	var notebook := TellNotebook.new()
	notebook.record("armor", "helmet", OpponentAI.Plan.BLUFF)
	check(notebook.summary("armor")[0].begins_with("투구 들썩 1번"), "the notebook writes the helmet habit")
	return true


# ---------------------------------------------------------------- floor 4: liar's dice

func _ld(personality: int, seed_value: int) -> LiarsDice:
	return LiarsDice.new(OpponentAI.new(personality, "m", seed_value), seed_value + 1)


func test_liars_dice_rules() -> bool:
	check_eq(LiarsDice.count([1, 5, 5, 2, 6], 5), 3, "ones are wild: two fives and a one make three")
	check_eq(LiarsDice.count([2, 3, 4, 6, 6], 5), 0, "no fives, no wilds")
	check_eq(LiarsDice.count([1, 1, 1, 1, 1], 2), 5, "all wild counts for every face")
	var none := Vector2i.ZERO
	check(LiarsDice.is_raise(Vector2i(1, 2), none), "any bid opens")
	check(not LiarsDice.is_raise(Vector2i(2, 1), none), "nobody bids on ones")
	check(not LiarsDice.is_raise(Vector2i(11, 3), none), "at most ten dice")
	check(LiarsDice.is_raise(Vector2i(3, 5), Vector2i(3, 4)), "same count, higher face is a raise")
	check(LiarsDice.is_raise(Vector2i(4, 2), Vector2i(3, 6)), "more dice is a raise, any face")
	check(not LiarsDice.is_raise(Vector2i(3, 4), Vector2i(3, 4)), "the same bid is not a raise")
	check(not LiarsDice.is_raise(Vector2i(3, 3), Vector2i(3, 4)), "same count, lower face is not")
	check(not LiarsDice.can_raise(Vector2i(10, 6)), "ten sixes cannot be topped")
	check(LiarsDice.can_raise(Vector2i(10, 5)), "ten fives can (ten sixes)")
	check_eq(LiarsDice.min_quantity(5, Vector2i(3, 4)), 3, "a higher face keeps the count")
	check_eq(LiarsDice.min_quantity(3, Vector2i(3, 4)), 4, "a lower face needs one more die")
	check_eq(LiarsDice.min_quantity(3, Vector2i(10, 4)), 0, "no legal bid left for a lower face at ten")
	check_eq(LiarsDice.raises(Vector2i(2, 5), 3).size(), 6, "after two fives: two sixes and five bids of three")
	check_eq(LiarsDice.bid_text(Vector2i(4, 5)), "5가 4개", "bids read as face and count")
	check_eq(LiarsDice.bid_text(Vector2i(2, 6)), "6이 2개", "six takes 이, the way 육 is read")
	check_eq(LiarsDice.bid_text(Vector2i(3, 3)), "3이 3개", "three takes 이, the way 삼 is read")
	check_eq(LiarsDice.bid_text(Vector2i(2, 4)), "4가 2개", "four takes 가, the way 사 is read")
	check_eq(LiarsDice.best_face([1, 3, 3, 6, 2]), 3, "the face held most (wilds count everywhere)")
	check_eq(LiarsDice.best_face([1, 2, 3, 4, 5]), 5, "ties go to the higher face")
	var game := _ld(OpponentAI.Personality.ARACHNE, 21)
	game.stacked = [[1, 2, 3, 4, 5]]
	check_eq(game.roll(), [1, 2, 3, 4, 5], "a stacked roll comes out first")
	check_eq(game.roll().size(), 5, "then five random dice")
	return true


func test_liars_dice_odds_and_plans() -> bool:
	check(is_equal_approx(LiarsDice.chance_at_least(0, 5, 0.33), 1.0), "needing nothing is certain")
	check(is_equal_approx(LiarsDice.chance_at_least(6, 5, 0.9), 0.0), "six hits from five dice never happen")
	check(absf(LiarsDice.chance_at_least(1, 5, 1.0 / 3.0) - (1.0 - pow(2.0 / 3.0, 5))) < 0.0001, "at least one in five")
	check(absf(LiarsDice.chance_at_least(5, 5, 0.5) - 0.03125) < 0.0001, "all five at even odds")
	var own := [5, 5, 1, 2, 3]
	check_eq(LiarsDice.plan_for(Vector2i(3, 5), own), OpponentAI.Plan.STRONG, "own dice cover the bid: strong")
	check_eq(LiarsDice.plan_for(Vector2i(4, 5), own), OpponentAI.Plan.MEDIUM, "one hidden die needed: medium")
	check_eq(LiarsDice.plan_for(Vector2i(5, 5), own), OpponentAI.Plan.BLUFF, "two hidden dice needed: bluff")
	check_eq(LiarsDice.plan_for(Vector2i(1, 6), [2, 2, 3, 3, 4]), OpponentAI.Plan.BLUFF, "a face it holds none of: bluff")
	return true


func test_liars_dice_monster_reads() -> bool:
	var own := [2, 3, 4, 6, 6]
	# A player who names faces they hold gets believed on those faces.
	var trusting := _ld(OpponentAI.Personality.ARACHNE, 31)
	var wary := _ld(OpponentAI.Personality.ARACHNE, 32)
	for i in 4:
		trusting.learn_showdown([5, 5, 5, 2, 3], [Vector2i(2, 5)])
		wary.learn_showdown([2, 2, 3, 3, 4], [Vector2i(2, 5)])
	check(trusting.face_honesty() > 0.75 and wary.face_honesty() < 0.3, "it learns whether named faces are real (%.2f vs %.2f)" % [trusting.face_honesty(), wary.face_honesty()])
	check(trusting.belief(5, [5]) > LiarsDice.BASE_P and wary.belief(5, [5]) < LiarsDice.BASE_P, "and believes the named face more or less")
	check(is_equal_approx(trusting.belief(4, [5]), LiarsDice.BASE_P), "faces the player did not name stay at even odds")
	check(trusting.chance_true(Vector2i(3, 5), own, [5]) > wary.chance_true(Vector2i(3, 5), own, [5]), "so the same bid looks truer from an honest player")
	check(trusting.chance_true(Vector2i(2, 6), own, []) == 1.0, "its own dice can make a bid certain")
	check_eq(trusting.read_kind("bid", Vector2i(3, 5), [5]), "read_honest", "it says it trusts an honest player")
	# A player whose bids lean on dice they do not have gets doubted.
	var fresh := _ld(OpponentAI.Personality.ARACHNE, 33)
	var burned := _ld(OpponentAI.Personality.ARACHNE, 34)
	for i in 4:
		burned.learn_showdown([2, 3, 4, 6, 6], [Vector2i(3, 5), Vector2i(4, 5)])
	check(burned.inflate_rate() > fresh.inflate_rate(), "inflated bids are remembered (%.2f vs %.2f)" % [burned.inflate_rate(), fresh.inflate_rate()])
	var doubts_fresh := 0
	var doubts_burned := 0
	for face in range(2, 7):
		for q in range(2, 6):
			var b := Vector2i(q, face)
			if fresh.should_doubt(b, own, [face]):
				doubts_fresh += 1
			if burned.should_doubt(b, own, [face]):
				doubts_burned += 1
	check(doubts_burned > doubts_fresh, "and doubted more (%d vs %d of 20 bids)" % [doubts_burned, doubts_fresh])
	check_eq(burned.read_kind("doubt"), "read_liar", "it says why it doubts")
	check(burned.should_doubt(Vector2i(10, 6), own, []), "nothing tops ten sixes, so it must doubt")
	check(not fresh.should_doubt(Vector2i.ZERO, own, []), "nothing to doubt before a bid")
	# A player who never says "lie!" gets bluffed.
	var timid := _ld(OpponentAI.Personality.ARACHNE, 35)
	var bold := _ld(OpponentAI.Personality.ARACHNE, 36)
	for i in 8:
		timid.note_player_turn(false)
		bold.note_player_turn(i % 2 == 0)
	var bluffs_timid := 0
	var bluffs_bold := 0
	for i in 400:
		if timid.choose_bid(Vector2i(2, 4), own, [])["bluff"]:
			bluffs_timid += 1
		if bold.choose_bid(Vector2i(2, 4), own, [])["bluff"]:
			bluffs_bold += 1
	check(bluffs_timid > bluffs_bold + 40, "it bluffs a player who never doubts (%d vs %d)" % [bluffs_timid, bluffs_bold])
	check_eq(timid.read_kind("bluff"), "read_timid", "and says so")
	check_eq(bold.read_kind("bluff"), "", "but not to a player who doubts")
	# Styles: the gargoyle bluffs and pushes more than the careful arachne.
	var spider := _ld(OpponentAI.Personality.ARACHNE, 37)
	var stone := _ld(OpponentAI.Personality.GARGOYLE, 38)
	var spider_bluffs := 0
	var stone_bluffs := 0
	for i in 400:
		if spider.choose_bid(Vector2i(2, 4), own, [])["bluff"]:
			spider_bluffs += 1
		if stone.choose_bid(Vector2i(2, 4), own, [])["bluff"]:
			stone_bluffs += 1
	check(stone_bluffs > spider_bluffs + 40, "the gargoyle bluffs more than the arachne (%d vs %d)" % [stone_bluffs, spider_bluffs])
	var honest := spider.choose_bid(Vector2i.ZERO, [6, 6, 1, 2, 3], [])
	if not honest["bluff"]:
		check_eq(honest["bid"].y, 6, "an honest opening names its best face")
	# Tilt makes it bluff more.
	var calm := _ld(OpponentAI.Personality.ARACHNE, 39)
	var hot := _ld(OpponentAI.Personality.ARACHNE, 40)
	hot.ai.add_tilt(2)
	var calm_bluffs := 0
	var hot_bluffs := 0
	for i in 400:
		if calm.choose_bid(Vector2i(2, 4), own, [])["bluff"]:
			calm_bluffs += 1
		if hot.choose_bid(Vector2i(2, 4), own, [])["bluff"]:
			hot_bluffs += 1
	check(hot_bluffs > calm_bluffs, "a tilted monster bluffs more (%d vs %d)" % [hot_bluffs, calm_bluffs])
	return true


func test_liars_dice_bids_are_legal() -> bool:
	for personality in [OpponentAI.Personality.ARACHNE, OpponentAI.Personality.GARGOYLE]:
		var game := _ld(personality, 41 + personality)
		var bad := 0
		var rounds := 0
		for r in 200:
			var own := game.roll()
			var prev := Vector2i.ZERO
			for turn in 30:
				if not LiarsDice.can_raise(prev):
					break
				var pick := game.choose_bid(prev, own, [])
				var b: Vector2i = pick["bid"]
				if not LiarsDice.is_raise(b, prev) or pick["plan"] != LiarsDice.plan_for(b, own):
					bad += 1
				prev = b
			rounds += 1
		check_eq(bad, 0, "every monster bid is a legal raise with the right plan (%d rounds)" % rounds)
	return true


func test_liars_dice_tells() -> bool:
	var spider := OpponentAI.new(OpponentAI.Personality.ARACHNE, "a", 51)
	var stone := OpponentAI.new(OpponentAI.Personality.GARGOYLE, "g", 52)
	var glasses_strong := 0
	var glasses_bluff := 0
	var wings_bluff := 0
	var wings_strong := 0
	for i in 1000:
		if spider.tell_for(OpponentAI.Plan.STRONG) == "glasses":
			glasses_strong += 1
		if spider.tell_for(OpponentAI.Plan.BLUFF) == "glasses":
			glasses_bluff += 1
		if stone.tell_for(OpponentAI.Plan.BLUFF) == "wings":
			wings_bluff += 1
		if stone.tell_for(OpponentAI.Plan.STRONG) == "wings":
			wings_strong += 1
	check(glasses_strong > 600 and glasses_bluff < 250, "the glasses go up on a backed bid (%d vs %d)" % [glasses_strong, glasses_bluff])
	check(wings_bluff > 600 and wings_strong < 250, "the wings flutter on a bluff (%d vs %d)" % [wings_bluff, wings_strong])
	check(spider.profile()["label"] == "신중파" and stone.profile()["label"] == "허세꾼", "a careful one and a bluffer")
	for kind in ["greet", "raise", "call", "win", "lose", "tilt", "read_liar", "read_honest", "read_timid"]:
		check(spider.line_for(kind) != "" and stone.line_for(kind) != "", "both have a %s line" % kind)
	return true


func test_liars_dice_floor_setup() -> bool:
	var game: Node = root.get_node("Game")
	check(game.GAME_SCENES.has("liar") and ResourceLoader.exists(game.GAME_SCENES["liar"]), "liar's dice has a table scene")
	check_eq(game.FLOOR_GAMES[4], "liar", "floor 4 plays liar's dice")
	var floor4: Dictionary = game.FLOORS[4]
	check_eq(floor4["opponents"], ["arachne", "gargoyle"], "floor 4 has the arachne and the gargoyle")
	check_eq(floor4["area"], "금서 서고", "floor 4 is the forbidden archive")
	check(game.LAST_BUILT_FLOOR >= 4, "floor 4 is built")
	for id in floor4["opponents"]:
		check(game.opponents.has(id), "%s is a known opponent" % id)
		check(game.COMPANION_SKILLS.has(id), "%s can join as a companion" % id)
		check(ResourceLoader.exists("res://assets/models/%s.glb" % game.opponents[id]["art"]), "%s has its Tripo 3D model" % id)
		check(ResourceLoader.exists("res://assets/table/%s_idle.png" % game.opponents[id]["art"]), "%s has table portraits" % id)
		check(ResourceLoader.exists("res://assets/sprites/%s_0.png" % game.opponents[id]["art"]), "%s has a floor sprite" % id)
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne", "gargoyle"]:
		var skill: Dictionary = game.companion_skill(id, "liar")
		check(skill["skill"] != "" and skill["desc"] != "", "%s has a liar's dice ability (%s)" % [id, skill["skill"]])
		check_eq(skill["charges"], 1, "%s's ability works once per run" % id)
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]:
		check(game.companion_skill(id, "liar")["desc"] != game.companion_skill(id, "blackjack")["desc"], "%s's dice ability differs from blackjack" % id)
	for face in range(1, 7):
		check(ResourceLoader.exists("res://assets/table/dice/die_%d.png" % face), "die face %d is drawn" % face)
	for art in ["arachne", "gargoyle"]:
		var body := PlaceholderMonsters.build(art)
		var parts: Dictionary = body.get_meta("parts")
		check(not (body.get_meta("paint") as Array).is_empty(), "%s's stand-in can blush when tilted" % art)
		for key in ({"arachne": ["glasses", "arm_r"], "gargoyle": ["wing_l", "wing_r"]}[art] as Array):
			check(parts.has(key), "%s's habit part %s exists" % [art, key])
		body.free()
	var notebook := TellNotebook.new()
	notebook.record("arachne", "glasses", OpponentAI.Plan.STRONG)
	notebook.record("gargoyle", "wings", OpponentAI.Plan.BLUFF)
	check(notebook.summary("arachne")[0].begins_with("안경 올리기 1번"), "the notebook writes the glasses habit")
	check(notebook.summary("gargoyle")[0].begins_with("날개 파닥 1번"), "the notebook writes the wings habit")
	return true


## The floor-3 companions now have hold'em and odd-even abilities too, not just blackjack.
func test_armor_and_cerberus_everywhere() -> bool:
	var game: Node = root.get_node("Game")
	for id in ["armor", "cerberus"]:
		var seen := {}
		for g in ["holdem", "oddeven", "blackjack", "liar"]:
			var skill: Dictionary = game.companion_skill(id, g)
			check(game.GAME_SKILLS[g].has(id), "%s has its own %s ability" % [id, g])
			seen[skill["desc"]] = true
		check_eq(seen.size(), 4, "%s does something different in each game" % id)
	return true


## Floor 5 (rest floor) tests live in their own file to keep this one readable.
func test_rest_floor() -> bool:
	return preload("res://tests/rest_tests.gd").new().run(self, root.get_node("Game"))


## The opening's script: 4-6 scenes, one or two short lines and a picture each.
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


# ---------------------------------------------------------------- first ten minutes (early-fun)

func test_early_stakes_curve() -> bool:
	var game: Node = root.get_node("Game")
	check_eq(game.START_CHIPS, 60, "start chips 60 (v1.2)")
	var keep: int = game.floor_number
	var expect_u := {1: 4, 2: 5, 3: 8, 4: 10, 5: 10, 6: 12, 7: 14, 8: 16, 9: 18, 10: 30, 11: 22, 15: 45, 18: 36, 19: 57, 20: 60}
	for f in expect_u:
		check_eq(game.base_stake(f), expect_u[f], "u(%d)" % f)
	var prev := 0
	for f in range(1, 21):
		if f == 5:
			continue
		check(game.base_stake(f) >= prev or game.is_boss_floor(f - 1), "u never drops below the floor before (boss floors aside) at %d" % f)
		prev = game.base_stake(f)
	# Table values per floor (20f_structure.md v1.2 §5-1).
	game.floor_number = 1
	check_eq(game.blinds(), [2, 4], "floor 1 blinds 2/4")
	check_eq(game.revive_chips(), 20, "revive 5u = 20 on floor 1")
	game.floor_number = 2
	check_eq(game.bets(), [5, 12], "floor 2 bets 5~12")
	check_eq(game.revive_chips(), 25, "revive 25 on floor 2")
	game.floor_number = 4
	check_eq(game.ante(), 10, "floor 4 ante 10")
	game.floor_number = 6
	check_eq(game.blinds(), [6, 12], "floor 6 blinds 6/12")
	check_eq(game.bets(), [12, 30], "floor 6 bets 12~30")
	check_eq(game.ante(), 12, "floor 6 ante 12")
	check_eq(game.revive_chips(), 60, "revive 60 on floor 6")
	game.floor_number = 10
	check_eq(game.blinds(), [15, 30], "boss floor 10 blinds 15/30")
	check_eq(game.bets(), [30, 75], "boss floor 10 bets 30~75")
	game.floor_number = 15
	check_eq(game.blinds(), [23, 45], "boss floor 15 blinds 23/45 (rounded up)")
	check_eq(game.bets(), [45, 113], "boss floor 15 bets 45~113")
	game.floor_number = 19
	check_eq(game.blinds(), [29, 57], "floor 19 blinds 29/57")
	check_eq(game.bets(), [57, 143], "floor 19 bets 57~143")
	game.floor_number = 20
	check_eq(game.ante(), 60, "floor 20 ante 60")
	game.floor_number = keep
	return true


func test_early_fear_lines() -> bool:
	FearLines.reload()
	check_eq(FearLines.band_for(24, 24), "calm", "full stack is calm")
	check_eq(FearLines.band_for(12, 24), "calm", "exactly 50% is still calm")
	check_eq(FearLines.band_for(11, 24), "shaken", "under 50% is shaken")
	check_eq(FearLines.band_for(6, 24), "shaken", "exactly 25% is shaken")
	check_eq(FearLines.band_for(5, 24), "terrified", "under 25% is terrified")
	check_eq(FearLines.band_for(60, 24), "calm", "more than the start is calm")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for id in ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne", "gargoyle", "orc", "gnoll"]:
		check(FearLines.has_monster(id), "%s has fear lines" % id)
		for band in ["calm", "shaken", "terrified", "last_allin"]:
			var lines := FearLines.lines_for(id, band)
			check(not lines.is_empty(), "%s %s has lines" % [id, band])
			for line in lines:
				check(String(line).length() <= 40, "%s %s line fits the bubble: %s" % [id, band, line])
		var a := FearLines.pick(id, "shaken", rng)
		var b := FearLines.pick(id, "shaken", rng)
		check(a != b, "%s: no line twice in a row" % id)
		check(OpponentAI.LINES.size() == 8, "fear lines stay out of opponent_ai.gd LINES")
	check_eq(FearLines.pick("skeleton_butler", "shaken", rng), "", "a monster without lines says nothing extra")
	check_eq(FearLines.last_allin_line("nobody", rng), "", "no last_allin line, no crash")
	check(FearLines.fear_line("goblin", 0.1, rng) != "", "fear_line by ratio")
	return true


func test_early_tell_clarity() -> bool:
	var ai := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "goblin", 11)
	ai.tell_clarity = 1.0
	var shown_true := 0
	var shown_false := 0
	for i in 200:
		if ai.tell_for(OpponentAI.Plan.BLUFF) != "":
			shown_true += 1
		if ai.tell_for(OpponentAI.Plan.STRONG) != "":
			shown_false += 1
	check_eq(shown_true, 200, "unmistakable: the habit always shows on a bluff")
	check_eq(shown_false, 0, "unmistakable: never otherwise")
	ai.tell_clarity = 0.0
	check(is_equal_approx(ai.tell_chance(true, 0.8, 0.1), 0.8) and is_equal_approx(ai.tell_chance(false, 0.8, 0.1), 0.1), "clarity 0 keeps the profile odds")
	ai.tell_clarity = 0.5
	check(is_equal_approx(ai.tell_chance(true, 0.8, 0.1), 0.9) and is_equal_approx(ai.tell_chance(false, 0.8, 0.1), 0.05), "clarity eases between")
	var oe := OddEven.new(ai, 5)
	ai.tell_clarity = 1.0
	var miss := 0
	for i in 100:
		var p: int = oe.style()["tell_parity"]
		if oe.tell_for(p) == "" or oe.tell_for(1 - p) != "":
			miss += 1
	check_eq(miss, 0, "odd-even habit is unmistakable too")
	return true


func test_early_first_read_and_tips() -> bool:
	var game: Node = root.get_node("Game")
	game.game_over()
	var infamy: int = game.infamy
	check_eq(game.reward_first_read(), 2, "first read pays 2 infamy")
	check_eq(game.infamy, infamy + 2, "infamy went up by 2")
	check_eq(game.reward_first_read(), 0, "only the first read of a run pays")
	game.game_over()
	check_eq(game.reward_first_read(), 2, "a new run pays again")
	game.tips_seen = {}
	check(game.take_tip("preflop"), "a tip shows once")
	check(not game.take_tip("preflop"), "then never again")
	game.altar_hint_seen = false
	check(game.take_altar_hint() and not game.take_altar_hint(), "altar hint once per save")
	return true


func test_early_first_hand_deck() -> bool:
	var deck: Array = Holdem.FIRST_HAND_DECK
	check_eq(deck.size(), 9, "set deck has 9 cards")
	var unique := {}
	for card in deck:
		unique[card] = true
	check_eq(unique.size(), 9, "no card twice")
	var me := [deck[0], deck[1]]
	var them := [deck[2], deck[3]]
	var flop := [deck[4], deck[5], deck[6]]
	var board := [deck[4], deck[5], deck[6], deck[7], deck[8]]
	check(Holdem.category_of(Holdem.evaluate(me + flop)) >= Holdem.Category.TWO_PAIR, "player has two pair on the flop")
	check_eq(Holdem.compare(me, them, board), 1, "player wins the set hand at showdown")
	var game: Node = root.get_node("Game")
	var keep: Dictionary = game.hands_played.duplicate()
	game.hands_played = {}
	game.floor_number = 1
	check(game.first_hand_scripted(), "the first hold'em hand of a save is set")
	game.hands_played = {"holdem": 1}
	check(not game.first_hand_scripted(), "only the first")
	game.hands_played = keep
	return true


## The sound designer's early_fun cues are in, by name, and load (table_3d.gd SFX_CUES).
func test_early_sfx_dropins() -> bool:
	for cue in ["tell_caught", "milestone_50", "milestone_25", "allin_hush", "read_success", "notebook_open"]:
		var path := "res://assets/sfx/%s.ogg" % cue
		check(ResourceLoader.exists(path), "%s is in" % path)
		check(load(path) is AudioStream, "%s loads as audio" % path)
	var table_src := FileAccess.get_file_as_string("res://src/table/table_3d.gd")
	for cue in ["tell_caught", "milestone_50", "milestone_25", "allin_hush", "read_success", "notebook_open"]:
		check(table_src.contains("\"%s\": {" % cue), "SFX_CUES maps %s" % cue)
	return true


## The composer's 10 tracks are in by name, load, and loop (or not) as the README says.
func test_music_tracks() -> bool:
	var game: Node = root.get_node("Game")
	var loops := {"lobby": true, "opening": false, "floor1": true, "floor2": true, "floor3": true, "floor4": true,
		"floor5": true, "tension": true, "victory": false, "defeat": false}
	for key in loops:
		var info: Dictionary = game.MUSIC_TRACKS[key]
		var path: String = game.MUSIC_DIR + info["file"]
		check(ResourceLoader.exists(path), "%s is in (%s)" % [path, key])
		var stream := load(path) as AudioStreamOggVorbis
		check(stream != null and stream.get_length() > 1.0, "%s loads" % path)
		if stream:
			check_eq(stream.loop, loops[key], "%s loop setting" % key)
	check(game.MUSIC_DB["map"] < game.MUSIC_DB["table"], "map music sits under the table")
	check(game.TENSION_OVERLAY_DB <= -3.0, "tension overlay at least 3 dB under the table track")
	check_eq(game.GAME_MUSIC[game.FLOOR_GAMES[3]], "floor3", "floor 3 plays the blackjack track")
	check_eq(game.GAME_MUSIC[game.FLOOR_GAMES[8]], "floor3", "floor 8 repeats it")
	check_eq(game.GAME_MUSIC[game.FLOOR_GAMES[5]], "floor5", "the rest floor has its own track")
	return true
