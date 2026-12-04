class_name BettingRound
extends RefCounted
## One heads-up betting round (pure logic, no nodes).
## Seat 0 is the player, seat 1 the opponent. Antes are taken when the round is created.
## Every game in the castle (hold'em, blackjack, liar's dice, odd-even) reuses this.

enum Action { FOLD, CALL, RAISE, ALL_IN }

const MAX_RAISES := 3

var stacks: Array[int] = [0, 0]
var committed: Array[int] = [0, 0]
var antes := 0
var actor := 0
var acted: Array[bool] = [false, false]
var raises := 0
var folded := -1
var finished := false
## Each entry: [seat, action, chips_paid]
var history: Array = []


## `carried_pot` brings in chips already in the middle from an earlier betting round of the
## same hand (for example the preflop bets when the flop round starts). It counts toward pot() and payout().
func _init(player_stack: int, opponent_stack: int, ante: int, first_actor: int = 0, carried_pot: int = 0) -> void:
	var ante0 := mini(ante, player_stack)
	var ante1 := mini(ante, opponent_stack)
	stacks = [player_stack - ante0, opponent_stack - ante1]
	antes = ante0 + ante1 + carried_pot
	actor = first_actor
	if stacks[0] == 0 or stacks[1] == 0:
		finished = true


## Heads-up blinds: the small-blind seat (the button) posts `small`, the other seat posts `big`,
## and the small blind acts first. Call right after creating the round with ante 0.
func post_blinds(small_seat: int, small: int, big: int) -> void:
	_pay(small_seat, small)
	_pay(1 - small_seat, big)
	actor = small_seat
	acted = [false, false]
	if stacks[small_seat] == 0 and committed[small_seat] <= committed[1 - small_seat]:
		_finish()


func pot() -> int:
	return antes + committed[0] + committed[1]


func to_call(seat: int = -1) -> int:
	if seat < 0:
		seat = actor
	return maxi(0, committed[1 - seat] - committed[seat])


## Extra chips on top of the call that the other seat can still match.
func max_raise(seat: int = -1) -> int:
	if seat < 0:
		seat = actor
	return maxi(0, mini(stacks[seat] - to_call(seat), stacks[1 - seat]))


func can_raise(seat: int = -1) -> bool:
	if seat < 0:
		seat = actor
	return not finished and raises < MAX_RAISES and max_raise(seat) > 0


func apply(action: int, amount: int = 0) -> void:
	if finished:
		push_warning("BettingRound.apply called after the round finished")
		return
	var seat := actor
	if action == Action.FOLD:
		folded = seat
		history.append([seat, action, 0])
		finished = true
		return

	if action == Action.RAISE or action == Action.ALL_IN:
		var extra := max_raise(seat) if action == Action.ALL_IN else clampi(amount, 1, max_raise(seat))
		if can_raise(seat) and extra > 0:
			var paid := _pay(seat, to_call(seat) + extra)
			raises += 1
			acted[seat] = true
			acted[1 - seat] = false
			history.append([seat, action, paid])
			_advance()
			return
		# Cannot raise any more: an all-in or raise becomes a call.
		action = Action.CALL

	var call_paid := _pay(seat, to_call(seat))
	acted[seat] = true
	history.append([seat, Action.CALL, call_paid])
	_advance()


## Final stacks after the pot goes to `winner` (0 or 1). winner = -1 splits the pot.
func payout(winner: int) -> Array[int]:
	var result: Array[int] = [stacks[0], stacks[1]]
	var total := pot()
	if folded >= 0:
		winner = 1 - folded
	if winner < 0:
		var half := floori(total / 2.0)
		result[0] += total - half
		result[1] += half
	else:
		result[winner] += total
	return result


func _pay(seat: int, chips: int) -> int:
	var paid := mini(chips, stacks[seat])
	stacks[seat] -= paid
	committed[seat] += paid
	return paid


func _advance() -> void:
	var someone_all_in := stacks[0] == 0 or stacks[1] == 0
	if acted[0] and acted[1] and (committed[0] == committed[1] or someone_all_in):
		_finish()
		return
	actor = 1 - actor
	if stacks[actor] == 0 and to_call(actor) == 0:
		_finish()


func _finish() -> void:
	# Return chips the other seat could never match (a short all-in call).
	if committed[0] != committed[1]:
		var high := 0 if committed[0] > committed[1] else 1
		var excess := committed[high] - committed[1 - high]
		committed[high] -= excess
		stacks[high] += excess
	finished = true
