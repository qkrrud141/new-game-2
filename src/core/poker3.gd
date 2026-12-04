class_name Poker3
extends RefCounted
## Three-card poker rules (pure logic, no nodes).
## A card is an int 0..51: rank = card % 13 + 2 (2..14, 14 = ace), suit = card / 13.
## In three-card poker a straight beats a flush, and A-2-3 is the lowest straight.

enum Category { HIGH_CARD, PAIR, FLUSH, STRAIGHT, TRIPS, STRAIGHT_FLUSH }

const CATEGORY_NAMES: Array[String] = ["하이카드", "원페어", "플러시", "스트레이트", "트리플", "스트레이트 플러시"]
const SUIT_SYMBOLS: Array[String] = ["♠", "♥", "♦", "♣"]
const RANK_TEXT := {11: "J", 12: "Q", 13: "K", 14: "A"}
const CATEGORY_WEIGHT := 10000


static func rank_of(card: int) -> int:
	return card % 13 + 2


static func suit_of(card: int) -> int:
	return floori(card / 13.0)


static func is_red(card: int) -> bool:
	var suit := suit_of(card)
	return suit == 1 or suit == 2


static func card_label(card: int) -> String:
	var rank := rank_of(card)
	var rank_text: String = RANK_TEXT.get(rank, str(rank))
	return SUIT_SYMBOLS[suit_of(card)] + rank_text


## Returns a comparable score: higher is better. Equal scores tie.
static func evaluate(cards: Array) -> int:
	if cards.size() != 3:
		push_error("Poker3.evaluate needs exactly 3 cards, got %d" % cards.size())
		return -1
	var ranks: Array[int] = []
	for card in cards:
		ranks.append(rank_of(card))
	ranks.sort()
	ranks.reverse()

	var flush := suit_of(cards[0]) == suit_of(cards[1]) and suit_of(cards[1]) == suit_of(cards[2])
	var straight_high := 0
	if ranks[0] - ranks[1] == 1 and ranks[1] - ranks[2] == 1:
		straight_high = ranks[0]
	elif ranks[0] == 14 and ranks[1] == 3 and ranks[2] == 2:
		straight_high = 3

	var category: int = Category.HIGH_CARD
	var tiebreak := 0
	if straight_high > 0 and flush:
		category = Category.STRAIGHT_FLUSH
		tiebreak = straight_high
	elif ranks[0] == ranks[2]:
		category = Category.TRIPS
		tiebreak = ranks[0]
	elif straight_high > 0:
		category = Category.STRAIGHT
		tiebreak = straight_high
	elif flush:
		category = Category.FLUSH
		tiebreak = _high_key(ranks)
	elif ranks[0] == ranks[1] or ranks[1] == ranks[2]:
		category = Category.PAIR
		var kicker := ranks[2] if ranks[0] == ranks[1] else ranks[0]
		tiebreak = ranks[1] * 15 + kicker
	else:
		tiebreak = _high_key(ranks)
	return category * CATEGORY_WEIGHT + tiebreak


static func category_of(score: int) -> int:
	return floori(score / float(CATEGORY_WEIGHT))


static func hand_name(cards: Array) -> String:
	return CATEGORY_NAMES[category_of(evaluate(cards))]


## 1 if a wins, -1 if b wins, 0 on a tie.
static func compare(a: Array, b: Array) -> int:
	return signi(evaluate(a) - evaluate(b))


static func new_deck(rng: RandomNumberGenerator) -> Array[int]:
	var deck: Array[int] = []
	for card in 52:
		deck.append(card)
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp
	return deck


## Monte Carlo chance that `my_cards` beats a random opponent hand that already shows `known_opponent`.
## Ties count as half a win.
static func estimate_equity(my_cards: Array, known_opponent: Array, samples: int, rng: RandomNumberGenerator) -> float:
	var used := {}
	for card in my_cards:
		used[card] = true
	for card in known_opponent:
		used[card] = true
	var remaining: Array[int] = []
	for card in 52:
		if not used.has(card):
			remaining.append(card)

	var my_score := evaluate(my_cards)
	var wins := 0.0
	for i in samples:
		var opponent: Array = known_opponent.duplicate()
		var picked := {}
		while opponent.size() < 3:
			var card := remaining[rng.randi_range(0, remaining.size() - 1)]
			if not picked.has(card):
				picked[card] = true
				opponent.append(card)
		var their_score := evaluate(opponent)
		if my_score > their_score:
			wins += 1.0
		elif my_score == their_score:
			wins += 0.5
	return wins / float(maxi(samples, 1))


static func _high_key(ranks: Array[int]) -> int:
	return ranks[0] * 225 + ranks[1] * 15 + ranks[2]
