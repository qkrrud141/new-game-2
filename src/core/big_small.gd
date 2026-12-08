class_name BigSmall
extends RefCounted
## Floor 5 big/small dice (대소): three dice under a cup. Small is a total of 4-10, big 11-17.
## A right call pays double; any triple (all three the same) loses both bets.

enum Side {SMALL, BIG}
const PAYS := 2
const SIDE_NAMES := ["소", "대"]


static func roll(rng: RandomNumberGenerator) -> Array[int]:
	var dice: Array[int] = []
	for i in 3:
		dice.append(rng.randi_range(1, 6))
	return dice


static func total(dice: Array) -> int:
	return int(dice[0]) + int(dice[1]) + int(dice[2])


static func is_triple(dice: Array) -> bool:
	return dice[0] == dice[1] and dice[1] == dice[2]


## Side.SMALL, Side.BIG, or -1 for a triple (the house takes it).
static func outcome(dice: Array) -> int:
	if is_triple(dice):
		return -1
	return Side.BIG if total(dice) >= 11 else Side.SMALL


static func payout(side: int, dice: Array, bet: int) -> int:
	return bet * PAYS if outcome(dice) == side else 0


## Exact average chips back per chip bet on one side.
static func expected_return(side: int) -> float:
	var wins := 0
	for a in range(1, 7):
		for b in range(1, 7):
			for c in range(1, 7):
				if outcome([a, b, c]) == side:
					wins += 1
	return wins / 216.0 * PAYS
