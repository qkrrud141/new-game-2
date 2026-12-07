class_name Blackjack
extends RefCounted
## Heads-up blackjack for one monster, pure logic with no nodes.
##
## Both sides ante, then get two cards: one face up, one face down (only its owner sees it).
## The player acts first (hit / stand / double / surrender), then the monster. Closest to 21
## wins; over 21 is a bust. Both bust is a push. A natural (ace + ten on the first two cards)
## beats any other 21. If the face-up cards alone go over 21, that side loses on the spot.
## Double: only on the first two cards. The stake doubles and exactly one more card comes,
## face down. The other side answers: take it (match the stake) or surrender.
## Surrender: on your first two cards, or when answering a double. You lose half your stake.
##
## The mind games, both ways:
## - The face-down cards mean neither side knows the other's total.
## - The monster's habit (a body movement) gives away its hand when it looks at its cards
##   and when it doubles. A double on a weak hand is a bluff.
## - The monster remembers the player: where they stop, whether their doubles were bluffs,
##   and whether they fold to its doubles. It hits, calls and bluffs accordingly.

const BUST_OVER := 21
## Average points of a card nobody has seen yet (ten-cards make it a bit over 7).
const UNSEEN_CARD := 7.3
const STAND_PRIOR := 17.0
const STAND_PRIOR_WEIGHT := 2.0

## How each monster plays. stand_on: stops hitting at this total. chase: how readily it hits
## past that to beat what it reads from the player. double_strong: doubles a 9-11.
## bluff_double: doubles a weak hand on a bluff plan. call: base will to take a double.
const STYLES := {
	OpponentAI.Personality.ARMOR: {"stand_on": 17, "chase": 0.3, "double_strong": 0.6, "bluff_double": 0.55, "call": 0.4},
	OpponentAI.Personality.CERBERUS: {"stand_on": 16, "chase": 0.8, "double_strong": 0.85, "bluff_double": 0.85, "call": 0.62},
}
const DEFAULT_STYLE := {"stand_on": 17, "chase": 0.5, "double_strong": 0.6, "bluff_double": 0.6, "call": 0.5}

var ai: OpponentAI
var rng := RandomNumberGenerator.new()
var deck: Array[int] = []
var _next := 0
## Cards dealt before the shuffled deck, first one first. Only tests and screenshots set it.
var stacked: Array[int] = []

# What the monster has learned about the player. Only showdowns show the player's real total.
## The player's real total each time they stood without doubling (busts not included).
var stand_totals: Array[int] = []
## Player doubles that reached a showdown, and how many of them were weak (under 17 or bust).
var doubles_seen := 0
var double_bluffs := 0
## Times the monster surrendered to a player's double in a row; it gets stubborn.
var surrender_streak := 0
## How the player answered the monster's doubles.
var faced_doubles := 0
var player_surrenders := 0


func _init(opponent: OpponentAI, seed_value: int = 0) -> void:
	ai = opponent
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func style() -> Dictionary:
	return STYLES.get(ai.personality, DEFAULT_STYLE)


# ---------------------------------------------------------------- cards and totals

## A fresh shuffled deck for every hand (counting cards is a later floor's trick).
func shuffle() -> void:
	deck = Cards.new_deck(rng)
	_next = 0


func draw() -> int:
	if not stacked.is_empty():
		return stacked.pop_front()
	if _next >= deck.size():
		shuffle()
	_next += 1
	return deck[_next - 1]


func peek_next() -> int:
	if not stacked.is_empty():
		return stacked[0]
	if _next >= deck.size():
		shuffle()
	return deck[_next]


static func points(card: int) -> int:
	var rank := Cards.rank_of(card)
	if rank == 14:
		return 11
	return mini(rank, 10)


static func total(cards: Array) -> int:
	var sum := 0
	var aces := 0
	for card in cards:
		sum += points(card)
		if Cards.rank_of(card) == 14:
			aces += 1
	while sum > BUST_OVER and aces > 0:
		sum -= 10
		aces -= 1
	return sum


## True when an ace still counts 11 (the hand can take a card without busting).
static func is_soft(cards: Array) -> bool:
	var hard := 0
	var has_ace := false
	for card in cards:
		if Cards.rank_of(card) == 14:
			hard += 1
			has_ace = true
		else:
			hard += points(card)
	return has_ace and hard + 10 <= BUST_OVER


static func is_bust(cards: Array) -> bool:
	return total(cards) > BUST_OVER


static func is_natural(cards: Array) -> bool:
	return cards.size() == 2 and total(cards) == BUST_OVER


## 1 when `mine` wins, -1 when `theirs` wins, 0 for a push.
static func compare(mine: Array, theirs: Array) -> int:
	var my_bust := is_bust(mine)
	var their_bust := is_bust(theirs)
	if my_bust and their_bust:
		return 0
	if my_bust:
		return -1
	if their_bust:
		return 1
	var my_natural := is_natural(mine)
	var their_natural := is_natural(theirs)
	if my_natural != their_natural:
		return 1 if my_natural else -1
	var a := total(mine)
	var b := total(theirs)
	return 0 if a == b else (1 if a > b else -1)


## What surrendering costs: half the stake, rounded up.
static func surrender_cost(stake: int) -> int:
	return ceili(stake / 2.0)


static func hand_text(cards: Array) -> String:
	if cards.is_empty():
		return ""
	if is_natural(cards):
		return "블랙잭"
	var t := total(cards)
	if t > BUST_OVER:
		return "%d 버스트" % t
	return ("소프트 %d" if is_soft(cards) and t < BUST_OVER else "%d") % t


## Rough chance a two-card hand wins, for the monster's plan (and its habit).
static func strength(cards: Array) -> float:
	if is_natural(cards):
		return 0.95
	var t := total(cards)
	if t > BUST_OVER:
		return 0.0
	if t >= 21:
		return 0.9
	if t == 20:
		return 0.82
	if t == 19:
		return 0.74
	if t == 18:
		return 0.6
	if t == 17:
		return 0.48
	if is_soft(cards):
		return 0.52
	if t == 10 or t == 11:
		return 0.62
	if t == 9:
		return 0.52
	if t <= 8:
		return 0.44
	return 0.32  # hard 12..16, the bust zone


## Plan for the habit after a double, when the monster has seen its final hand.
static func plan_for_final(cards: Array) -> int:
	var t := total(cards)
	if t > BUST_OVER or t < 17:
		return OpponentAI.Plan.BLUFF
	if t >= 19:
		return OpponentAI.Plan.STRONG
	return OpponentAI.Plan.MEDIUM


# ---------------------------------------------------------------- the monster reads the player

## Where the player usually stops, from what showdowns revealed (starts at 17).
func stand_line() -> float:
	var sum := STAND_PRIOR * STAND_PRIOR_WEIGHT
	for t in stand_totals:
		sum += t
	return sum / (STAND_PRIOR_WEIGHT + stand_totals.size())


## 0..1, how often the player's doubles turned out to be bluffs, blended with the castle's
## view of the player as a bluffer (`reputation`, 0..1).
func double_bluff_rate(reputation: float = 0.5) -> float:
	var own := (double_bluffs + 1.0) / (doubles_seen + 3.0)
	var weight := minf(1.0, doubles_seen / 3.0)
	return lerpf(reputation * 0.7, own, maxf(weight, 0.35))


## 0..1, how often the player surrenders when the monster doubles.
func surrender_rate() -> float:
	return (player_surrenders + 1.0) / (faced_doubles + 2.0)


## The monster's guess at the player's final total from what it can see.
## `visible`: the player's face-up cards. `hidden`: how many of theirs are face down.
func estimate_player(visible: Array, hidden: int, stood: bool) -> float:
	var guess := float(total(visible)) + UNSEEN_CARD * hidden
	if stood and hidden > 0:
		guess = maxf(guess, stand_line())
	return clampf(guess, 4.0, 20.5)


## Does the monster take another card? It only knows the player's face-up cards.
func should_hit(own: Array, player_guess: float) -> bool:
	var t := total(own)
	if t >= BUST_OVER:
		return false
	var stand_on: int = style()["stand_on"]
	if t < stand_on:
		return true
	# Past its stopping point: keep going only to beat what it reads, and never on 20.
	if t >= 20 or float(t) >= player_guess:
		return false
	var chase: float = style()["chase"] + 0.15 * ai.tilt
	# The further behind it thinks it is, the more it wants a card.
	return rng.randf() < chase * clampf((player_guess - t) / 3.0, 0.3, 1.0)


## Does the monster double on its first two cards? `plan` is its plan from the deal.
func wants_double(own: Array, plan: int) -> bool:
	if own.size() != 2:
		return false
	var t := total(own)
	if plan == OpponentAI.Plan.BLUFF:
		# Players who fold to doubles get bluffed more.
		return rng.randf() < style()["bluff_double"] * (0.5 + surrender_rate())
	if (t == 10 or t == 11) and not is_soft(own):
		return rng.randf() < style()["double_strong"]
	return false


## The player doubled: does the monster take it (true) or surrender (false)?
## It knows its own two cards and the player's face-up card.
func answer_double(own: Array, reputation: float) -> bool:
	var s := strength(own)
	var bluff := double_bluff_rate(reputation)
	var nerve: float = style()["call"] + 0.12 * ai.tilt + 0.08 * surrender_streak
	var score := s * 0.85 + bluff * 0.55 + nerve * 0.35
	var take := score >= 0.66 or rng.randf() < 0.08
	surrender_streak = 0 if take else surrender_streak + 1
	return take


## Learns from a showdown. `player_cards`: all of them. `doubled`: the player doubled.
func learn_showdown(player_cards: Array, doubled: bool) -> void:
	var t := total(player_cards)
	if doubled:
		doubles_seen += 1
		if t > BUST_OVER or t < 17:
			double_bluffs += 1
	elif t <= BUST_OVER:
		stand_totals.append(t)


## Learns how the player answered one of its doubles.
func learn_answer(player_surrendered: bool) -> void:
	faced_doubles += 1
	if player_surrendered:
		player_surrenders += 1


## Which read the monster is acting on right now, for its speech line ("" for none).
## "read_double": it took the double because the player's doubles were bluffs.
## "read_scared": it doubled at a player who keeps surrendering.
## "read_stand": the player stops low, so it stops low too.
func read_kind(situation: String) -> String:
	match situation:
		"answer":
			return "read_double" if doubles_seen >= 1 and double_bluffs * 2 >= doubles_seen else ""
		"double":
			return "read_scared" if faced_doubles >= 2 and surrender_rate() >= 0.6 else ""
		"stand":
			return "read_stand" if stand_totals.size() >= 3 and stand_line() < 16.5 else ""
	return ""
