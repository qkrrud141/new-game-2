class_name Holdem
extends RefCounted
## Texas hold'em hand rules (pure logic, no nodes).
## Each player has 2 hole cards; with up to 5 shared board cards, the best 5 of the 7 counts.
## evaluate() takes 5 to 7 cards and returns a comparable score (higher wins, equal ties).

enum Category { HIGH_CARD, PAIR, TWO_PAIR, TRIPS, STRAIGHT, FLUSH, FULL_HOUSE, QUADS, STRAIGHT_FLUSH }

const CATEGORY_NAMES: Array[String] = ["하이카드", "원페어", "투페어", "트리플", "스트레이트", "플러시", "풀하우스", "포카드", "스트레이트 플러시"]
const CATEGORY_WEIGHT := 1000000

enum Street { PREFLOP, FLOP, TURN, RIVER }
const STREET_NAMES: Array[String] = ["프리플랍", "플랍", "턴", "리버"]
## Board size once each street's cards are on the table.
const BOARD_SIZE: Array[int] = [0, 3, 4, 5]


## The first hold'em hand of a save (first10min.md ②): player A♠ K♥, monster 8♥ 3♠,
## board K♣ 7♦ A♦ · 2♣ · 9♠. Two pair on the flop for the player; the monster bluffs.
const FIRST_HAND_DECK: Array[int] = [12, 24, 19, 1, 50, 31, 38, 39, 7]

static func evaluate(cards: Array) -> int:
	if cards.size() < 5 or cards.size() > 7:
		push_error("Holdem.evaluate needs 5 to 7 cards, got %d" % cards.size())
		return -1
	var counts := {}
	var by_suit := [[], [], [], []]
	for card in cards:
		var rank := Cards.rank_of(card)
		counts[rank] = int(counts.get(rank, 0)) + 1
		by_suit[Cards.suit_of(card)].append(rank)

	var flush_ranks: Array = []
	for suit_ranks in by_suit:
		if suit_ranks.size() >= 5:
			flush_ranks = suit_ranks.duplicate()
			flush_ranks.sort()
			flush_ranks.reverse()
	if not flush_ranks.is_empty():
		var sf_high := _straight_high(flush_ranks)
		if sf_high > 0:
			return _score(Category.STRAIGHT_FLUSH, [sf_high])

	var distinct: Array = counts.keys()
	distinct.sort()
	distinct.reverse()
	var quads: Array = []
	var trips: Array = []
	var pairs: Array = []
	for rank in distinct:
		match int(counts[rank]):
			4:
				quads.append(rank)
			3:
				trips.append(rank)
			2:
				pairs.append(rank)

	if not quads.is_empty():
		return _score(Category.QUADS, [quads[0]] + _kickers(distinct, [quads[0]], 1))
	if not trips.is_empty() and (trips.size() >= 2 or not pairs.is_empty()):
		var pair_rank: int = trips[1] if trips.size() >= 2 else 0
		if not pairs.is_empty():
			pair_rank = maxi(pair_rank, pairs[0])
		return _score(Category.FULL_HOUSE, [trips[0], pair_rank])
	if not flush_ranks.is_empty():
		return _score(Category.FLUSH, flush_ranks.slice(0, 5))
	var straight := _straight_high(distinct)
	if straight > 0:
		return _score(Category.STRAIGHT, [straight])
	if not trips.is_empty():
		return _score(Category.TRIPS, [trips[0]] + _kickers(distinct, [trips[0]], 2))
	if pairs.size() >= 2:
		return _score(Category.TWO_PAIR, [pairs[0], pairs[1]] + _kickers(distinct, [pairs[0], pairs[1]], 1))
	if pairs.size() == 1:
		return _score(Category.PAIR, [pairs[0]] + _kickers(distinct, [pairs[0]], 3))
	return _score(Category.HIGH_CARD, distinct.slice(0, 5))


static func category_of(score: int) -> int:
	return floori(score / float(CATEGORY_WEIGHT))


## Name of the best hand that `hole` makes with `board`. Before the flop: pair or high card.
static func hand_name(hole: Array, board: Array) -> String:
	var cards: Array = hole + board
	if cards.size() < 5:
		if cards.size() == 2 and Cards.rank_of(cards[0]) == Cards.rank_of(cards[1]):
			return "포켓 페어"
		return "하이카드"
	return CATEGORY_NAMES[category_of(evaluate(cards))]


## 1 if hole_a wins with the 5-card board, -1 if hole_b wins, 0 on a split pot.
static func compare(hole_a: Array, hole_b: Array, board: Array) -> int:
	return signi(evaluate(hole_a + board) - evaluate(hole_b + board))


## Monte Carlo chance that `hole` wins at showdown against a random hand,
## given the board so far (0 to 5 cards). Ties count as half.
static func estimate_equity(hole: Array, board: Array, samples: int, rng: RandomNumberGenerator) -> float:
	var used := {}
	for card in hole + board:
		used[card] = true
	var remaining: Array[int] = []
	for card in 52:
		if not used.has(card):
			remaining.append(card)
	var need := 2 + (5 - board.size())
	var wins := 0.0
	for i in samples:
		# Partial Fisher-Yates: the first `need` cards of `remaining` become a random draw.
		for k in need:
			var j := rng.randi_range(k, remaining.size() - 1)
			var tmp := remaining[k]
			remaining[k] = remaining[j]
			remaining[j] = tmp
		var opponent := [remaining[0], remaining[1]]
		var full_board: Array = board.duplicate()
		for k in range(2, need):
			full_board.append(remaining[k])
		var result := compare(hole, opponent, full_board)
		if result > 0:
			wins += 1.0
		elif result == 0:
			wins += 0.5
	return wins / float(maxi(samples, 1))


static func _straight_high(ranks_desc: Array) -> int:
	var present := {}
	for rank in ranks_desc:
		present[rank] = true
	if present.has(14):
		present[1] = true
	for high in range(14, 4, -1):
		var ok := true
		for r in range(high, high - 5, -1):
			if not present.has(r):
				ok = false
				break
		if ok:
			return high
	return 0


static func _kickers(ranks_desc: Array, exclude: Array, count: int) -> Array:
	var out := []
	for rank in ranks_desc:
		if rank in exclude:
			continue
		out.append(rank)
		if out.size() == count:
			break
	return out


static func _score(category: int, ranks: Array) -> int:
	var key := 0
	for i in 5:
		key = key * 15 + (int(ranks[i]) if i < ranks.size() else 0)
	return category * CATEGORY_WEIGHT + key
