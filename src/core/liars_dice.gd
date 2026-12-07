class_name LiarsDice
extends RefCounted
## Heads-up liar's dice (라이어 다이스) for one monster, pure logic with no nodes.
##
## Both sides roll five dice under a cup and see only their own. Turns alternate, each one
## either raises the bid ("of all ten dice, at least Q show face F") or calls it a lie.
## A raise has more dice, or the same number of a higher face. Ones are wild: they count as
## every face, so nobody bids on ones (faces 2..6 only).
## On "lie!" both cups open: if the bid holds, the side that doubted loses; otherwise the
## side that bid loses. Each side's stake starts at the ante and grows by one chip with
## every bid after the first, so long rounds get expensive.
##
## The mind games, both ways:
## - The monster's habit (a body movement) shows when it bids: it gives away whether its own
##   dice back the bid (strong) or the bid leans on dice it cannot see (a bluff).
## - The monster remembers the player: whether the faces they name are faces they hold,
##   how often they inflate a bid past their own dice, and how often they say "lie!".
##   It doubts, trusts and bluffs accordingly.

const DICE := 5
const TOTAL := 10
const WILD := 1
const LOW_FACE := 2
const HIGH_FACE := 6
## Chance one die the monster cannot see shows a given face or a wild one.
const BASE_P := 1.0 / 3.0

## How each monster plays. doubt: calls "lie!" when the bid looks less likely than this.
## bluff: chance to bid on dice it does not hold. push: how much it likes high quantities.
const STYLES := {
	OpponentAI.Personality.ARACHNE: {"doubt": 0.42, "bluff": 0.16, "push": 0.0},
	OpponentAI.Personality.GARGOYLE: {"doubt": 0.3, "bluff": 0.46, "push": 0.6},
}
const DEFAULT_STYLE := {"doubt": 0.38, "bluff": 0.3, "push": 0.3}

var ai: OpponentAI
var rng := RandomNumberGenerator.new()
## Rolls handed out before random ones, first one first (five dice each). Tests and
## screenshots set it so the same scene comes up every time.
var stacked: Array = []

# What the monster has learned about the player. Only an opened cup shows the player's dice.
## Player bids seen with the cups open.
var bids_seen := 0
## ...of those, bids on a face the player held none of (wilds included).
var face_lies := 0
## ...of those, bids that leaned on two or more of the monster's dice (inflated).
var inflated := 0
## Player turns, and how many of them were "lie!".
var player_turns := 0
var player_doubts := 0


func _init(opponent: OpponentAI, seed_value: int = 0) -> void:
	ai = opponent
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func style() -> Dictionary:
	return STYLES.get(ai.personality, DEFAULT_STYLE)


# ---------------------------------------------------------------- dice and bids

func roll() -> Array[int]:
	var dice: Array[int] = []
	if not stacked.is_empty():
		dice.assign(stacked.pop_front())
		return dice
	for i in DICE:
		dice.append(rng.randi_range(1, 6))
	return dice


## Dice in `dice` that count for `face`: that face or a wild one.
static func count(dice: Array, face: int) -> int:
	var n := 0
	for d in dice:
		if d == face or d == WILD:
			n += 1
	return n


## True when `bid` (Vector2i quantity, face) is a legal bid after `prev` (ZERO: none yet).
static func is_raise(bid: Vector2i, prev: Vector2i) -> bool:
	if bid.x < 1 or bid.x > TOTAL or bid.y < LOW_FACE or bid.y > HIGH_FACE:
		return false
	if prev == Vector2i.ZERO:
		return true
	return bid.x > prev.x or (bid.x == prev.x and bid.y > prev.y)


static func can_raise(prev: Vector2i) -> bool:
	return prev == Vector2i.ZERO or prev.x < TOTAL or prev.y < HIGH_FACE


## The smallest legal quantity for `face` after `prev`, or 0 when there is none.
static func min_quantity(face: int, prev: Vector2i) -> int:
	if prev == Vector2i.ZERO:
		return 1
	var q := prev.x if face > prev.y else prev.x + 1
	return q if q <= TOTAL else 0


## Legal bids after `prev` up to `max_quantity` dice, lowest first.
static func raises(prev: Vector2i, max_quantity: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for q in range(1, mini(max_quantity, TOTAL) + 1):
		for f in range(LOW_FACE, HIGH_FACE + 1):
			var bid := Vector2i(q, f)
			if is_raise(bid, prev):
				out.append(bid)
	return out


static func bid_text(bid: Vector2i) -> String:
	return "%s %d개" % [face_subject(bid.y), bid.x] if bid != Vector2i.ZERO else ""


## A face with its subject particle, read the Korean way: 삼이, 육이, but 이가, 사가, 오가.
static func face_subject(face: int) -> String:
	return "%d%s" % [face, "이" if face == 1 or face == 3 or face == 6 else "가"]


## Chance that at least `need` of `n` dice hit, each with chance `p`.
static func chance_at_least(need: int, n: int, p: float) -> float:
	if need <= 0:
		return 1.0
	if need > n:
		return 0.0
	var total := 0.0
	for k in range(need, n + 1):
		total += _choose(n, k) * pow(p, k) * pow(1.0 - p, n - k)
	return clampf(total, 0.0, 1.0)


static func _choose(n: int, k: int) -> float:
	var r := 1.0
	for i in k:
		r = r * (n - i) / (i + 1)
	return r


## What a bid means for the side holding `own`: STRONG when its own dice already make it
## true, MEDIUM when it needs one hidden die, BLUFF when it needs two or more, or names a
## face (wilds included) the bidder does not hold at all.
static func plan_for(bid: Vector2i, own: Array) -> int:
	var mine := count(own, bid.y)
	var need := bid.x - mine
	if need <= 0:
		return OpponentAI.Plan.STRONG
	if need >= 2 or mine == 0:
		return OpponentAI.Plan.BLUFF
	return OpponentAI.Plan.MEDIUM


## The face `dice` hold most of (wilds count for all), higher face on a tie.
static func best_face(dice: Array) -> int:
	var best := HIGH_FACE
	for f in range(HIGH_FACE, LOW_FACE - 1, -1):
		if count(dice, f) > count(dice, best):
			best = f
	return best


# ---------------------------------------------------------------- the monster reads the player

## 0..1, how often the faces the player names turn out to be in their cup.
func face_honesty() -> float:
	return (bids_seen - face_lies + 1.0) / (bids_seen + 2.0)


## 0..1, how often the player's bids lean on dice they cannot see (blended with the
## castle's view of the player as a bluffer, `reputation` 0..1, until enough is seen).
func inflate_rate(reputation: float = 0.5) -> float:
	var own := (inflated + 1.0) / (bids_seen + 2.0)
	return lerpf(reputation * 0.8, own, minf(1.0, bids_seen / 4.0))


## 0..1, how often the player says "lie!" on their turn.
func doubt_rate() -> float:
	return (player_doubts + 1.0) / (player_turns + 3.0)


## Chance per hidden player die of showing `face` (or a wild). Faces the player named this
## round are more likely to be there, as much as the player has been honest so far.
func belief(face: int, player_faces: Array) -> float:
	var p := BASE_P
	if face in player_faces:
		p += 0.25 * (face_honesty() - 0.35)
	return clampf(p, 0.15, 0.7)


## How likely the monster thinks `bid` is true, from its own dice and what it reads.
func chance_true(bid: Vector2i, own: Array, player_faces: Array) -> float:
	var need := bid.x - count(own, bid.y)
	return chance_at_least(need, DICE, belief(bid.y, player_faces))


## Does the monster say "lie!" to the player's `bid`?
func should_doubt(bid: Vector2i, own: Array, player_faces: Array, reputation: float = 0.5) -> bool:
	if bid == Vector2i.ZERO:
		return false
	if not can_raise(bid):
		return true
	var line: float = style()["doubt"] + (inflate_rate(reputation) - 0.4) * 0.45 + 0.05 * ai.tilt
	return chance_true(bid, own, player_faces) < line


## The monster's next bid after `prev`: {"bid": Vector2i, "plan": int, "bluff": bool}.
## Honest: the likeliest bid (the pushy gargoyle reaches a bit higher). Bluff: a face it
## barely holds, to steer the player wrong. It bluffs more at a player who rarely doubts.
func choose_bid(prev: Vector2i, own: Array, player_faces: Array) -> Dictionary:
	var top := 4 if prev == Vector2i.ZERO else mini(TOTAL, prev.x + 2)
	var options := raises(prev, top)
	if options.is_empty():
		options = raises(prev, TOTAL)
	var bluff_chance: float = style()["bluff"] + 0.15 * ai.tilt
	if player_turns >= 4 and doubt_rate() < 0.25:
		bluff_chance += 0.25
	var pick: Vector2i = options[0]
	var bluffing := rng.randf() < bluff_chance
	if bluffing:
		# The face it holds least of, as low as the rules allow.
		var fewest := 99
		for bid in options:
			var mine := count(own, bid.y)
			if mine < fewest or (mine == fewest and bid.x < pick.x):
				fewest = mine
				pick = bid
	else:
		var best_score := -1.0
		for bid in options:
			var score := chance_true(bid, own, player_faces)
			# A bid on its own strong face keeps the story straight; pushers like big numbers.
			score += 0.04 * count(own, bid.y) + float(style()["push"]) * 0.05 * (bid.x - options[0].x)
			if score > best_score + 0.0001:
				best_score = score
				pick = bid
	return {"bid": pick, "plan": plan_for(pick, own), "bluff": bluffing}


## Counts one player turn (`doubted`: they said "lie!").
func note_player_turn(doubted: bool) -> void:
	player_turns += 1
	if doubted:
		player_doubts += 1


## Learns from an opened cup: the player's dice and every bid they made this round.
func learn_showdown(player_dice: Array, player_bids: Array) -> void:
	for bid in player_bids:
		bids_seen += 1
		if count(player_dice, bid.y) == 0:
			face_lies += 1
		if bid.x - count(player_dice, bid.y) >= 2:
			inflated += 1


## Which read the monster is acting on right now, for its speech line ("" for none).
## "read_liar": it doubts because the player's bids keep being inflated.
## "read_honest": it builds on the player's face because the player names what they hold.
## "read_timid": it bluffs because the player hardly ever says "lie!" (situation "bluff").
func read_kind(situation: String, bid: Vector2i = Vector2i.ZERO, player_faces: Array = []) -> String:
	match situation:
		"doubt":
			return "read_liar" if bids_seen >= 3 and inflate_rate() >= 0.5 else ""
		"bluff":
			return "read_timid" if player_turns >= 4 and doubt_rate() < 0.25 else ""
		"bid":
			if bids_seen >= 3 and face_honesty() >= 0.7 and bid.y in player_faces:
				return "read_honest"
	return ""
