extends RefCounted
## Floor 5 (rest floor) unit tests, run from tests/test_runner.gd (test_rest_floor).
## `t` is the runner: t.check(cond, label) and t.check_eq(actual, expected, label).

var t: Object
var game: Node


func run(runner: Object, game_node: Node) -> bool:
	t = runner
	game = game_node
	_bet_cap()
	_horse_race()
	_slots()
	_big_small()
	_scratch()
	_house_edge()
	_floor_setup()
	return true


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _bet_cap() -> void:
	t.check_eq(RestFloor.clamp_bet(3, 50), 3, "a bet inside the range stays")
	t.check_eq(RestFloor.clamp_bet(9, 50), RestFloor.BET_CAP, "a bet over the cap is cut to the cap")
	t.check_eq(RestFloor.clamp_bet(0, 50), RestFloor.BET_MIN, "a bet is at least the minimum")
	t.check_eq(RestFloor.clamp_bet(5, 2), 2, "you cannot bet more than you hold")
	t.check_eq(RestFloor.clamp_bet(3, 0), 0, "no chips, no bet")
	t.check(RestFloor.over_cap(RestFloor.BET_CAP + 1) and not RestFloor.over_cap(RestFloor.BET_CAP), "over_cap marks only bets past the cap")
	t.check(RestFloor.BET_CAP <= 5, "the rest floor stays small (cap %d)" % RestFloor.BET_CAP)
	t.check(RestFloor.free_ticket_key(2, 5) != RestFloor.free_ticket_key(3, 5), "the free ticket comes back in a new run")


func _horse_race() -> void:
	var a := HorseRace.finishing_order(_rng(11))
	var b := HorseRace.finishing_order(_rng(11))
	t.check_eq(a, b, "the same seed gives the same race")
	var sorted := a.duplicate()
	sorted.sort()
	t.check_eq(sorted, [0, 1, 2, 3], "every horse finishes once")
	var wins := [0, 0, 0, 0]
	var rng := _rng(5)
	for i in 4000:
		wins[HorseRace.finishing_order(rng)[0]] += 1
	for h in 4:
		var share: float = wins[h] / 4000.0
		var want: float = HorseRace.HORSES[h]["chance"]
		t.check(absf(share - want) < 0.03, "horse %d wins about %d%% of races (%.1f%%)" % [h + 1, roundi(want * 100), share * 100])
	for s in [1, 2, 3, 77]:
		var r := _rng(s)
		var order := HorseRace.finishing_order(r)
		var lines := HorseRace.tracks(order, r)
		var monotonic := true
		for line: PackedFloat32Array in lines:
			t.check_eq(line.size(), HorseRace.STEPS + 1, "a track has a point per step")
			for k in range(1, line.size()):
				if line[k] < line[k - 1]:
					monotonic = false
		t.check(monotonic, "horses never run backwards (seed %d)" % s)
		var crossed := []
		for h in order:
			crossed.append(HorseRace.crossing_step(lines[h]))
		var in_order := true
		for k in range(1, crossed.size()):
			if crossed[k] <= crossed[k - 1]:
				in_order = false
		t.check(in_order and crossed[-1] <= HorseRace.STEPS, "horses cross the line in the drawn order (seed %d: %s)" % [s, crossed])
	t.check_eq(HorseRace.payout(2, 2, 4), 4 * int(HorseRace.HORSES[2]["pays"]), "a winning pick pays bet x odds")
	t.check_eq(HorseRace.payout(1, 0, 5), 0, "a losing pick pays nothing")


func _slots() -> void:
	t.check_eq(SlotMachine.multiplier([4, 4, 4]), 20, "three demon eyes pay x20")
	t.check_eq(SlotMachine.multiplier([0, 0, 0]), 4, "three chips pay x4")
	t.check_eq(SlotMachine.multiplier([3, 1, 3]), 3, "two crowns pay x3")
	t.check_eq(SlotMachine.multiplier([0, 2, 0]), 0, "two chips pay nothing")
	t.check_eq(SlotMachine.multiplier([0, 1, 2]), 0, "three different pictures pay nothing")
	t.check_eq(SlotMachine.payout([2, 2, 2], 5), 50, "payout is bet x multiplier")
	t.check_eq(SlotMachine.spin(_rng(9)), SlotMachine.spin(_rng(9)), "the same seed spins the same reels")
	var counts := [0, 0, 0, 0, 0]
	var rng := _rng(21)
	for i in 6000:
		counts[SlotMachine.random_symbol(rng)] += 1
	t.check(counts[0] > counts[4] * 4, "chips are much more common than demon eyes (%s)" % [counts])


func _big_small() -> void:
	t.check_eq(BigSmall.outcome([1, 2, 3]), BigSmall.Side.SMALL, "6 is small")
	t.check_eq(BigSmall.outcome([4, 3, 3]), BigSmall.Side.SMALL, "10 is small")
	t.check_eq(BigSmall.outcome([5, 3, 3]), BigSmall.Side.BIG, "11 is big")
	t.check_eq(BigSmall.outcome([6, 6, 5]), BigSmall.Side.BIG, "17 is big")
	t.check_eq(BigSmall.outcome([4, 4, 4]), -1, "a triple belongs to the house")
	t.check_eq(BigSmall.payout(BigSmall.Side.BIG, [6, 5, 1], 3), 6, "a right call pays double")
	t.check_eq(BigSmall.payout(BigSmall.Side.SMALL, [6, 5, 1], 3), 0, "a wrong call pays nothing")
	t.check_eq(BigSmall.payout(BigSmall.Side.SMALL, [2, 2, 2], 3), 0, "small loses on a small triple")
	t.check_eq(BigSmall.roll(_rng(4)), BigSmall.roll(_rng(4)), "the same seed rolls the same dice")


func _scratch() -> void:
	var rng := _rng(8)
	var wins := 0
	var ok := true
	for i in 3000:
		var ticket := ScratchTicket.make(rng)
		var cells: Array = ticket["cells"]
		if cells.size() != ScratchTicket.CELLS:
			ok = false
		if ScratchTicket.winning_symbol(cells) != ticket["symbol"]:
			ok = false
		if ticket["symbol"] >= 0:
			wins += 1
			if ticket["mult"] != ScratchTicket.mult_for(ticket["symbol"]):
				ok = false
		else:
			for s in ScratchTicket.PICTURES:
				if cells.count(s) >= 3:
					ok = false
	t.check(ok, "every ticket's cells match its prize (losers never show three of a kind)")
	var expected_wins := 0.0
	for prize in ScratchTicket.PRIZES:
		expected_wins += float(prize["chance"])
	t.check(absf(wins / 3000.0 - expected_wins) < 0.03, "about %d%% of tickets win (%.1f%%)" % [roundi(expected_wins * 100), wins / 30.0])
	var crown := {"cells": [3, 0, 3, 1, 3, 2]}
	t.check_eq(ScratchTicket.payout(crown, 4), 40, "three crowns pay price x10")
	t.check_eq(ScratchTicket.payout({"cells": [0, 1, 2, 3, 0, 1]}, 5), 0, "a losing ticket pays nothing")
	t.check_eq(ScratchTicket.make(_rng(3)), ScratchTicket.make(_rng(3)), "the same seed prints the same ticket")


## Every game pays back a bit less than it takes (the floor is a breather, not a farm).
func _house_edge() -> void:
	var returns := {
		"slots": SlotMachine.expected_return(),
		"big/small": BigSmall.expected_return(BigSmall.Side.BIG),
		"scratch": ScratchTicket.expected_return(),
	}
	for h in HorseRace.HORSES.size():
		returns["horse %d" % (h + 1)] = HorseRace.expected_return(h)
	for key in returns:
		var r: float = returns[key]
		t.check(r > 0.85 and r < 1.0, "%s pays back %.1f%% on average" % [key, r * 100])
	t.check_eq(snappedf(BigSmall.expected_return(BigSmall.Side.SMALL), 0.0001), snappedf(105.0 / 216.0 * 2.0, 0.0001), "small and big each win 105 of 216 rolls")
	var rng := _rng(99)
	var back := 0
	for i in 20000:
		back += SlotMachine.payout(SlotMachine.spin(rng), 1)
	t.check(absf(back / 20000.0 - SlotMachine.expected_return()) < 0.04, "simulated slots match the exact return (%.3f)" % (back / 20000.0))


func _floor_setup() -> void:
	var floor5: Dictionary = game.FLOORS.get(5, {})
	t.check(floor5.get("rest", false), "floor 5 is a rest floor")
	t.check_eq(floor5.get("opponents", ["x"]), [], "the rest floor has no monster tables")
	t.check_eq(game.FLOOR_GAMES[5], "rest", "floor 5 plays the rest games")
	t.check(ResourceLoader.exists(RestFloor.SCENE) and ResourceLoader.exists(RestFloor.FLOOR_SCENE), "rest floor scenes exist")
	var before: int = game.floor_number
	game.floor_number = 5
	t.check_eq(game.floor_scene(), RestFloor.FLOOR_SCENE, "floor 5 opens the rest floor scene")
	t.check(game.is_rest_floor() and game.all_defeated(), "the rest floor's stairs are open from the start")
	game.floor_number = 3
	t.check_eq(game.floor_scene(), game.FLOOR_SCENE, "other floors keep the normal floor scene")
	game.floor_number = before
	for id in RestFloor.GAMES:
		t.check(RestFloor.GAME_NAMES.has(id), "%s has a name" % id)
