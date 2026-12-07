class_name ScratchTicket
extends RefCounted
## Floor 5 scratch ticket: six covered cells. Three of the same picture wins that picture's
## prize (price x mult). The result is decided when the ticket is bought; the cells are laid
## out to match (a losing ticket never shows three of anything, but often shows two).
## Pictures reuse the slot symbols 0..3 (chip, potion, key, crown).

const CELLS := 6
const PICTURES := 4
const PRIZES := [
	{"symbol": 0, "mult": 1, "chance": 0.22},
	{"symbol": 1, "mult": 2, "chance": 0.14},
	{"symbol": 2, "mult": 5, "chance": 0.05},
	{"symbol": 3, "mult": 10, "chance": 0.012},
]


## {"cells": Array[int] (6 pictures), "symbol": winning picture or -1, "mult": 0 when losing}
static func make(rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf()
	var win := -1
	var mult := 0
	for prize in PRIZES:
		roll -= float(prize["chance"])
		if roll < 0.0:
			win = prize["symbol"]
			mult = prize["mult"]
			break
	return {"cells": layout(win, rng), "symbol": win, "mult": mult}


## Six cells: three of `win` (if >= 0) and the rest with no picture reaching three.
static func layout(win: int, rng: RandomNumberGenerator) -> Array[int]:
	var counts := [0, 0, 0, 0]
	var cells: Array[int] = []
	if win >= 0:
		counts[win] = 3
		cells.append_array([win, win, win])
	while cells.size() < CELLS:
		var open: Array[int] = []
		for s in PICTURES:
			if s != win and counts[s] < 2:
				open.append(s)
		var pick: int = open[rng.randi_range(0, open.size() - 1)]
		counts[pick] += 1
		cells.append(pick)
	# Fisher-Yates with the seeded rng (Array.shuffle uses the global one).
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := cells[i]
		cells[i] = cells[j]
		cells[j] = tmp
	return cells


## The picture that shows three or more times, or -1.
static func winning_symbol(cells: Array) -> int:
	for s in PICTURES:
		if cells.count(s) >= 3:
			return s
	return -1


static func mult_for(symbol: int) -> int:
	for prize in PRIZES:
		if prize["symbol"] == symbol:
			return prize["mult"]
	return 0


## Chips handed back for a ticket bought at `price`.
static func payout(ticket: Dictionary, price: int) -> int:
	return price * mult_for(winning_symbol(ticket["cells"]))


static func expected_return() -> float:
	var ev := 0.0
	for prize in PRIZES:
		ev += float(prize["chance"]) * float(prize["mult"])
	return ev
