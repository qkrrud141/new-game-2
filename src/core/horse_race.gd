class_name HorseRace
extends RefCounted
## Floor 5 horse race: four chibi nightmare steeds with fixed odds. Pick one, it wins or not.
## The finishing order is drawn first (weighted by `chance`); tracks() then makes a race that
## ends in that order, with the lead changing on the way.

const HORSES := [
	{"name": "흑염", "chance": 0.46, "pays": 2},
	{"name": "청염", "chance": 0.30, "pays": 3},
	{"name": "홍염", "chance": 0.15, "pays": 6},
	{"name": "자염", "chance": 0.09, "pays": 10},
]
## Race length in animation steps.
const STEPS := 60


## Every horse in finishing order (index 0 won). Weighted draw without replacement.
static func finishing_order(rng: RandomNumberGenerator) -> Array[int]:
	var left: Array[int] = []
	for i in HORSES.size():
		left.append(i)
	var order: Array[int] = []
	while not left.is_empty():
		var total := 0.0
		for i in left:
			total += float(HORSES[i]["chance"])
		var roll := rng.randf() * total
		var pick: int = left[left.size() - 1]
		for i in left:
			roll -= float(HORSES[i]["chance"])
			if roll < 0.0:
				pick = i
				break
		order.append(pick)
		left.erase(pick)
	return order


## Progress of each horse (index = horse) at every step 0..STEPS: 0 at the gate, 1 at the
## finish, a little past 1 after crossing. Never goes backwards. Horses cross in `order`.
static func tracks(order: Array[int], rng: RandomNumberGenerator) -> Array:
	var finish := {}
	var t := int(STEPS * 0.75) + rng.randi_range(0, 3)
	for rank in order.size():
		finish[order[rank]] = t
		t += rng.randi_range(2, 4)
	var result: Array = []
	result.resize(HORSES.size())
	for horse in HORSES.size():
		var end: int = finish[horse]
		# Random pace per step, with one burst somewhere, so leads change mid-race.
		var pace: Array[float] = []
		var burst := rng.randi_range(int(end * 0.3), int(end * 0.8))
		var total := 0.0
		for k in end:
			var p := rng.randf_range(0.55, 1.45)
			if absi(k - burst) <= 3:
				p += 0.9
			pace.append(p)
			total += p
		var line := PackedFloat32Array()
		var at := 0.0
		line.append(0.0)
		for k in range(1, STEPS + 1):
			if k <= end:
				at += pace[k - 1] / total
				if k == end:
					at = 1.0
			else:
				at += 0.012
			line.append(at)
		result[horse] = line
	return result


## First step at which a horse reaches the finish line.
static func crossing_step(line: PackedFloat32Array) -> int:
	for k in line.size():
		if line[k] >= 1.0:
			return k
	return line.size()


## Chips handed back for a bet on `pick` (stake included). 0 when another horse won.
static func payout(pick: int, winner: int, bet: int) -> int:
	return bet * int(HORSES[pick]["pays"]) if pick == winner else 0


## Average chips back per chip bet on one horse.
static func expected_return(pick: int) -> float:
	return float(HORSES[pick]["chance"]) * float(HORSES[pick]["pays"])
