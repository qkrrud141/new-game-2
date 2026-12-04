class_name Cards
extends RefCounted
## Standard 52-card deck helpers shared by every card game in the castle (pure logic).
## A card is an int 0..51: rank = card % 13 + 2 (2..14, 14 = ace), suit = card / 13
## (0 spade, 1 heart, 2 diamond, 3 club).

const SUIT_SYMBOLS: Array[String] = ["♠", "♥", "♦", "♣"]
const RANK_TEXT := {11: "J", 12: "Q", 13: "K", 14: "A"}


static func make(rank: int, suit: int) -> int:
	return suit * 13 + (rank - 2)


static func rank_of(card: int) -> int:
	return card % 13 + 2


static func suit_of(card: int) -> int:
	return floori(card / 13.0)


static func is_red(card: int) -> bool:
	var suit := suit_of(card)
	return suit == 1 or suit == 2


static func label(card: int) -> String:
	var rank := rank_of(card)
	var rank_text: String = RANK_TEXT.get(rank, str(rank))
	return SUIT_SYMBOLS[suit_of(card)] + rank_text


static func labels(cards: Array) -> String:
	var parts := []
	for card in cards:
		parts.append(label(card))
	return " ".join(parts)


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
