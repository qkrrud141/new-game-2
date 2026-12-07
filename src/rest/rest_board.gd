extends Node
## Base for the four rest-floor games. The screen (rest_games.gd) owns the chips, the bet and
## the 3D room (RestWorld); a board builds its game into the room (world.view) plus any small
## overlay it needs (ui), says which buttons it needs, takes the stake when a round starts and
## reports what it hands back.

## Chips handed back to the player (stake included; 0 on a loss) and a short line about it.
signal finished(payout: int, line: String)
signal actions_changed
signal sound(key: String)
## A click on the board itself asks for one of its actions (e.g. tapping the 대 zone).
signal request_action(id: String)

const TABLE_Y := RestWorld.TABLE_Y

var rng: RandomNumberGenerator
var world: RestWorld
var ui: Control
var busy := false


func game_id() -> String:
	return ""


## [camera position, point it looks at] for this game.
func camera_pose() -> Array:
	return [Vector3(0, 1.62, 1.6), Vector3(0, 1.0, -0.75)]


## Where the hanging lamp goes.
func lamp_at() -> Vector3:
	return Vector3(0, 2.4, -0.4)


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


## Screen-space rectangle (UI pixels) around a flat rectangle on a surface in the room.
func screen_rect(center: Vector3, half: Vector2) -> Rect2:
	var rect := Rect2(world.screen_of(center), Vector2.ZERO)
	for corner in [Vector3(-half.x, 0, -half.y), Vector3(half.x, 0, -half.y), Vector3(-half.x, 0, half.y), Vector3(half.x, 0, half.y)]:
		rect = rect.expand(world.screen_of(center + corner))
	return rect


func _tapped(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
