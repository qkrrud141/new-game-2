extends SceneTree
## Headless tests for the pure rule code.
## Run: godot --headless --path . --script res://tests/test_runner.gd
## Exit code is 1 when any check fails (Godot itself always exits 0).

var passed := 0
var failed := 0

# Card helper: rank 2..14, suit 0..3 (0 spade, 1 heart, 2 diamond, 3 club).
static func c(rank: int, suit: int) -> int:
	return suit * 13 + (rank - 2)


func _initialize() -> void:
	var tests := [
		"test_card_helpers",
		"test_category_order",
		"test_three_card_special_rules",
		"test_tiebreaks",
		"test_deck_is_full_and_shuffled",
		"test_equity_bounds",
		"test_betting_check_check",
		"test_betting_fold",
		"test_betting_raise_call",
		"test_betting_short_all_in_refund",
		"test_betting_raise_cap",
		"test_payout_split",
		"test_ai_plan_and_tells",
		"test_ai_decisions_are_legal",
		"test_chip_conservation_simulation",
		"test_betting_carried_pot",
		"test_ai_exchange_and_replan",
		"test_ai_tilt",
		"test_tell_notebook",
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
	check_eq(Poker3.rank_of(c(14, 0)), 14, "ace rank")
	check_eq(Poker3.suit_of(c(9, 3)), 3, "club suit")
	check_eq(Poker3.card_label(c(13, 1)), "♥K", "label")
	check(Poker3.is_red(c(5, 2)), "diamond is red")
	check(not Poker3.is_red(c(5, 0)), "spade is black")
	return true


func test_category_order() -> bool:
	var high := [c(14, 0), c(9, 1), c(4, 2)]
	var pair := [c(2, 0), c(2, 1), c(4, 2)]
	var flush := [c(2, 0), c(7, 0), c(11, 0)]
	var straight := [c(5, 0), c(6, 1), c(7, 2)]
	var trips := [c(3, 0), c(3, 1), c(3, 2)]
	var straight_flush := [c(5, 1), c(6, 1), c(7, 1)]
	var ordered := [high, pair, flush, straight, trips, straight_flush]
	for i in ordered.size() - 1:
		check(Poker3.evaluate(ordered[i]) < Poker3.evaluate(ordered[i + 1]), "category %d below %d" % [i, i + 1])
	check_eq(Poker3.hand_name(trips), "트리플", "trips name")
	check_eq(Poker3.hand_name(high), "하이카드", "high card name")
	return true


func test_three_card_special_rules() -> bool:
	var wheel := [c(14, 0), c(2, 1), c(3, 2)]
	check_eq(Poker3.category_of(Poker3.evaluate(wheel)), Poker3.Category.STRAIGHT, "A-2-3 is a straight")
	var low_straight := [c(2, 0), c(3, 1), c(4, 2)]
	check(Poker3.evaluate(wheel) < Poker3.evaluate(low_straight), "A-2-3 is the lowest straight")
	var ace_high_straight := [c(12, 0), c(13, 1), c(14, 2)]
	check(Poker3.evaluate(ace_high_straight) > Poker3.evaluate(low_straight), "Q-K-A beats 2-3-4")
	var not_straight := [c(13, 0), c(14, 1), c(2, 2)]
	check_eq(Poker3.category_of(Poker3.evaluate(not_straight)), Poker3.Category.HIGH_CARD, "K-A-2 is not a straight")
	return true


func test_tiebreaks() -> bool:
	var pair_kings := [c(13, 0), c(13, 1), c(2, 2)]
	var pair_queens := [c(12, 0), c(12, 1), c(14, 2)]
	check_eq(Poker3.compare(pair_kings, pair_queens), 1, "higher pair wins")
	var pair_kings_ace := [c(13, 2), c(13, 3), c(14, 0)]
	check_eq(Poker3.compare(pair_kings_ace, pair_kings), 1, "kicker decides equal pairs")
	var a := [c(14, 0), c(10, 1), c(4, 2)]
	var b := [c(14, 1), c(10, 2), c(4, 3)]
	check_eq(Poker3.compare(a, b), 0, "same ranks tie")
	return true


func test_deck_is_full_and_shuffled() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var deck := Poker3.new_deck(rng)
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


func test_equity_bounds() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var nuts := [c(14, 0), c(14, 1), c(14, 2)]
	var junk := [c(2, 0), c(5, 1), c(9, 2)]
	var nuts_eq := Poker3.estimate_equity(nuts, [], 400, rng)
	var junk_eq := Poker3.estimate_equity(junk, [], 400, rng)
	check(nuts_eq > 0.99, "trip aces almost always win (%.3f)" % nuts_eq)
	check(junk_eq < 0.25, "9-high rarely wins (%.3f)" % junk_eq)
	var with_known := Poker3.estimate_equity(junk, [c(14, 3)], 400, rng)
	check(with_known <= junk_eq + 0.05, "seeing their ace does not help junk")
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


## Plays many full hands AI vs AI through BettingRound and checks no chips appear or vanish.
func test_chip_conservation_simulation() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var a := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "a", 11)
	var b := OpponentAI.new(OpponentAI.Personality.BLUFFER, "b", 22)
	var stacks: Array[int] = [30, 24]
	var total := 54
	var hands := 0
	var broken := false
	while hands < 300 and stacks[0] > 0 and stacks[1] > 0:
		hands += 1
		var deck := Poker3.new_deck(rng)
		var cards := [[deck[0], deck[1], deck[2]], [deck[3], deck[4], deck[5]]]
		var equity := [
			Poker3.estimate_equity(cards[0], [cards[1][0]], 60, rng),
			Poker3.estimate_equity(cards[1], [cards[0][0]], 60, rng),
		]
		var brains := [a, b]
		var plans := [a.make_plan(equity[0]), b.make_plan(equity[1])]
		var br := BettingRound.new(stacks[0], stacks[1], 2, hands % 2)
		var steps := 0
		while not br.finished and steps < 20:
			steps += 1
			var seat := br.actor
			var d: Dictionary = brains[seat].decide(plans[seat], equity[seat], br.to_call(seat), br.pot(), br.can_raise(seat), br.max_raise(seat), 0.5)
			br.apply(d["action"], d["amount"])
		if not br.finished:
			broken = true
			break
		var winner := signi(Poker3.compare(cards[0], cards[1]))
		var result := br.payout(0 if winner > 0 else (1 if winner < 0 else -1))
		stacks = result
		if stacks[0] + stacks[1] != total or stacks[0] < 0 or stacks[1] < 0:
			broken = true
			break
	check(not broken, "every hand finishes and conserves chips")
	check(hands > 0, "simulated %d hands" % hands)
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


func test_ai_exchange_and_replan() -> bool:
	var ai := OpponentAI.new(OpponentAI.Personality.CALCULATOR, "t", 77)
	var pair := [c(9, 0), c(9, 1), c(3, 2)]
	check_eq(ai.choose_exchange(pair, OpponentAI.Plan.MEDIUM), -1, "keeps a pair")
	var junk := [c(13, 0), c(4, 1), c(9, 2)]
	check_eq(ai.choose_exchange(junk, OpponentAI.Plan.WEAK), 1, "swaps the lowest hidden card")
	var junk2 := [c(2, 0), c(12, 1), c(5, 2)]
	check_eq(ai.choose_exchange(junk2, OpponentAI.Plan.WEAK), 2, "never swaps the face-up card")
	check_eq(ai.choose_exchange(junk, OpponentAI.Plan.STRONG), -1, "strong plan stands pat")
	var stands := 0
	var bluffer := OpponentAI.new(OpponentAI.Personality.BLUFFER, "b", 78)
	for i in 1000:
		if bluffer.choose_exchange(junk, OpponentAI.Plan.BLUFF) == -1:
			stands += 1
	check(stands > 650 and stands < 850, "bluffer stands pat to fake strength about 75%% (%d/1000)" % stands)
	check_eq(ai.replan(OpponentAI.Plan.BLUFF, 0.2, true), OpponentAI.Plan.BLUFF, "pat bluff keeps bluffing")
	check_eq(ai.replan(OpponentAI.Plan.WEAK, 0.9, false), OpponentAI.Plan.STRONG, "improved hand becomes strong")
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
