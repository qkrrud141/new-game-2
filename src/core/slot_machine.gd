class_name SlotMachine
extends RefCounted
## Floor 5 slot machine: three reels, one payline. Three of a kind pays big, two pays a little.
## Every reel has the same weighted strip; spins are independent.

const SYMBOLS := ["chip", "potion", "key", "crown", "eye"]
const NAMES := ["영혼 칩", "물약", "열쇠", "왕관", "마왕의 눈"]
const WEIGHTS := [8, 5, 4, 2, 1]
## Chips back per chip bet: three of the symbol, or exactly two of it.
const TRIPLE := [4, 8, 10, 15, 20]
const PAIR := [0, 1, 2, 3, 4]


static func random_symbol(rng: RandomNumberGenerator) -> int:
	var total := 0
	for w in WEIGHTS:
		total += w
	var roll := rng.randi_range(0, total - 1)
	for i in WEIGHTS.size():
		roll -= WEIGHTS[i]
		if roll < 0:
			return i
	return 0


static func spin(rng: RandomNumberGenerator) -> Array[int]:
	var reels: Array[int] = []
	for i in 3:
		reels.append(random_symbol(rng))
	return reels


static func multiplier(reels: Array) -> int:
	if reels[0] == reels[1] and reels[1] == reels[2]:
		return TRIPLE[reels[0]]
	for s in SYMBOLS.size():
		if reels.count(s) == 2:
			return PAIR[s]
	return 0


static func payout(reels: Array, bet: int) -> int:
	return bet * multiplier(reels)


## Exact average chips back per chip bet (every reel combination, weighted).
static func expected_return() -> float:
	var total := 0.0
	for w in WEIGHTS:
		total += w
	var ev := 0.0
	for a in SYMBOLS.size():
		for b in SYMBOLS.size():
			for c in SYMBOLS.size():
				var p: float = WEIGHTS[a] / total * WEIGHTS[b] / total * WEIGHTS[c] / total
				ev += p * multiplier([a, b, c])
	return ev
