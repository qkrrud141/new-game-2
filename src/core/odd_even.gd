class_name OddEven
extends RefCounted
## Odd-even (홀짝) for one monster, pure logic with no nodes.
##
## Rounds alternate. The hider secretly holds 1 to 5 soul marbles under a bowl; the guesser
## calls odd (홀) or even (짝) and bets. A right guess takes the bet from the hider, a wrong
## one pays it. The mind games:
## - When the monster hides, its habit gives away the parity (mostly, not always).
## - When the player hides, the monster reads the player's pattern: a player who keeps
##   repeating, or keeps switching, gets caught.

const ODD := 1
const EVEN := 0
const MAX_MARBLES := 5

## How each monster hides and which parity its habit betrays.
## repeat: chance it hides the same parity as last time. tell_parity: what its habit means.
## bold: how big it bets when guessing (0 careful .. 1 reckless).
const STYLES := {
	OpponentAI.Personality.CALCULATOR: {"repeat": 0.4, "tell_parity": EVEN, "bold": 0.3},
	OpponentAI.Personality.BLUFFER: {"repeat": 0.6, "tell_parity": ODD, "bold": 0.8},
	# The careful mimic likes to keep doing what worked; its lid rattles when it holds odd.
	OpponentAI.Personality.MIMIC: {"repeat": 0.62, "tell_parity": ODD, "bold": 0.25},
	# The reckless imp flips back and forth; it giggles when it holds even.
	OpponentAI.Personality.IMP: {"repeat": 0.35, "tell_parity": EVEN, "bold": 0.85},
}
const TELL_WHEN_TRUE := 0.75
const TELL_WHEN_FALSE := 0.15

var ai: OpponentAI
var rng := RandomNumberGenerator.new()
## Parities the monster hid, oldest first.
var monster_history: Array[int] = []
## Parities the player hid, oldest first (what the monster studies).
var player_history: Array[int] = []


func _init(opponent: OpponentAI, seed_value: int = 0) -> void:
	ai = opponent
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


static func parity_of(count: int) -> int:
	return ODD if count % 2 == 1 else EVEN


static func parity_name(parity: int) -> String:
	return "홀" if parity == ODD else "짝"


func style() -> Dictionary:
	return STYLES.get(ai.personality, STYLES[OpponentAI.Personality.CALCULATOR])


## The monster picks how many marbles to hide. A tilted monster stops following its habit.
func monster_hide() -> int:
	var wanted := rng.randi_range(0, 1)
	if not monster_history.is_empty() and ai.tilt == 0:
		var last: int = monster_history.back()
		wanted = last if rng.randf() < style()["repeat"] else 1 - last
	monster_history.append(wanted)
	var choices := [1, 3, 5] if wanted == ODD else [2, 4]
	return choices[rng.randi_range(0, choices.size() - 1)]


## The habit the monster shows while hiding `parity`: its own tell, or "" for none.
func tell_for(parity: int) -> String:
	var chance := ai.tell_chance(parity == style()["tell_parity"], TELL_WHEN_TRUE, TELL_WHEN_FALSE)
	return ai.profile()["tell"] if rng.randf() < chance else ""


## The monster's read of the player before it guesses: {"parity", "confidence" 0..1}.
## It weighs how often the player repeats the last parity, and which parity they like.
func read_player() -> Dictionary:
	var n := player_history.size()
	if n < 2:
		return {"parity": rng.randi_range(0, 1), "confidence": 0.0}
	var repeats := 0
	for i in range(1, n):
		if player_history[i] == player_history[i - 1]:
			repeats += 1
	var repeat_rate := (repeats + 1.0) / (n - 1 + 2.0)
	var odd_rate := 0.0
	for p in player_history:
		odd_rate += p
	odd_rate = (odd_rate + 1.0) / (n + 2.0)
	var last: int = player_history.back()
	var p_repeat := repeat_rate
	var p_odd_from_pattern := p_repeat if last == ODD else 1.0 - p_repeat
	var p_odd := (p_odd_from_pattern * 2.0 + odd_rate) / 3.0
	var parity := ODD if p_odd >= 0.5 else EVEN
	var confidence := clampf(absf(p_odd - 0.5) * 2.0 * minf(1.0, n / 6.0), 0.0, 1.0)
	return {"parity": parity, "confidence": confidence}


## How much the monster bets on its guess, between min_bet and max_bet.
func monster_bet(confidence: float, min_bet: int, max_bet: int) -> int:
	if max_bet <= min_bet:
		return max_bet
	var push: float = confidence * 0.7 + float(style()["bold"]) * 0.3 + 0.15 * ai.tilt
	# The bold ones sometimes bet big on nothing, to rattle the player.
	if rng.randf() < style()["bold"] * 0.3:
		push = maxf(push, rng.randf_range(0.6, 1.0))
	var span := max_bet - min_bet
	return clampi(min_bet + roundi(span * clampf(push, 0.0, 1.0)), min_bet, max_bet)


func remember_player(parity: int) -> void:
	player_history.append(parity)
