extends Control
## Base for the four rest-floor games. The screen (rest_games.gd) owns the chips and the bet;
## a board shows its game, says which buttons it needs, takes the stake when a round starts
## and reports what it hands back.

## Chips handed back to the player (stake included; 0 on a loss) and a short line about it.
signal finished(payout: int, line: String)
signal actions_changed
signal sound(key: String)
## A click on the board itself asks for one of its actions (e.g. tapping the 대 zone).
signal request_action(id: String)

const BOARD_SIZE := Vector2(1000, 440)

var rng: RandomNumberGenerator
var busy := false


func game_id() -> String:
	return ""


func rules() -> Array:
	return []


## [{"id": String, "text": String, "variant": String}] for the action buttons, left to right.
func actions() -> Array:
	return []


## Chips taken from the player when `action` starts (normally the bet).
func cost(bet: int, _action: String) -> int:
	return bet


## True when the board cannot start `action` right now (beyond being busy).
func action_disabled(_action: String) -> bool:
	return busy


func act(_bet: int, _action: String) -> void:
	pass


## While true the bet cannot change and the player cannot leave.
func locked() -> bool:
	return busy
