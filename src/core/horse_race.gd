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
## Race length in animation steps. On-screen duration is set by the board
## (about 10 s to the winner); this is only the path's resolution.
const STEPS := 150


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
## Mid-race waypoints swap the lead and bunch the field, so the run is not a straight crawl.
static func tracks(order: Array[int], rng: RandomNumberGenerator) -> Array:
	var finish := {}
	var t := int(STEPS * 0.70) + rng.randi_range(0, 4)
	for rank in order.size():
		finish[order[rank]] = t
		t += rng.randi_range(6, 12)
	var win: int = finish[order[0]]
	var marks: Array[int] = [
		clampi(int(win * 0.24) + rng.randi_range(-2, 2), 8, win - 20),
		clampi(int(win * 0.48) + rng.randi_range(-3, 3), 20, win - 12),
		clampi(int(win * 0.72) + rng.randi_range(-3, 3), 32, win - 5),
	]
	marks[1] = maxi(marks[1], marks[0] + 10)
	marks[2] = clampi(maxi(marks[2], marks[1] + 10), marks[1] + 10, win - 5)
	# Three lead changes: a mid-odds horse often jumps out, someone else bursts, then the winner takes over.
	var leaders: Array[int] = []
	leaders.append(order[2] if rng.randf() < 0.65 else order[1 if rng.randf() < 0.5 else 3])
	var mid_lead: int = order[3] if leaders[0] != order[3] and rng.randf() < 0.55 else order[1]
	if mid_lead == leaders[0]:
		mid_lead = order[0] if leaders[0] != order[0] else order[2]
	leaders.append(mid_lead)
	leaders.append(order[0] if rng.randf() < 0.8 else order[1])
	var pack_at := [0.20, 0.46, 0.70]
	var lead_gap := [0.12, 0.09, 0.08]
	var spread := [0.16, 0.13, 0.11]
	var result: Array = []
	result.resize(HORSES.size())
	for horse in HORSES.size():
		var points: Array[Vector2] = [Vector2(0, 0)]
		for m in marks.size():
			var rest: Array[int] = []
			for h in HORSES.size():
				if h != leaders[m]:
					rest.append(h)
			var ranks: Array[int] = [leaders[m]]
			ranks.append_array(_shuffle(rest, rng))
			var rank := ranks.find(horse)
			var p: float = pack_at[m] + lead_gap[m] if rank == 0 else pack_at[m] + lead_gap[m] * 0.2 - spread[m] * float(rank) / float(HORSES.size() - 1)
			p = clampf(p, 0.04, 0.94)
			p = maxf(p, points[points.size() - 1].y + 0.05)
			p = minf(p, 0.94)
			points.append(Vector2(marks[m], p))
		points.append(Vector2(finish[horse], 1.0))
		if finish[horse] < STEPS:
			points.append(Vector2(STEPS, 1.0 + 0.012 * (STEPS - finish[horse])))
		var line := PackedFloat32Array()
		line.resize(STEPS + 1)
		var p := 0
		for k in STEPS + 1:
			while p + 1 < points.size() and k > int(points[p + 1].x):
				p += 1
			if p + 1 >= points.size():
				line[k] = points[points.size() - 1].y
			else:
				var a := points[p]
				var b := points[p + 1]
				var f := 0.0 if b.x == a.x else clampf((float(k) - a.x) / (b.x - a.x), 0.0, 1.0)
				f = f * f * (3.0 - 2.0 * f)
				line[k] = lerpf(a.y, b.y, f)
		line[0] = 0.0
		line[finish[horse]] = 1.0
		result[horse] = line
	return result


static func _shuffle(items: Array[int], rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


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
