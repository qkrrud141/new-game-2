class_name TellNotebook
extends RefCounted
## The player's notebook of habits (pure logic, no nodes).
## A tell is written down only when the hand reaches a showdown, because only then does the
## player see what the monster really had. Over a run this turns "reading" into a skill the
## player can see growing.

## opponent_id -> tell_id -> {"seen": int, "bluff": int, "strong": int, "normal": int}
var entries := {}


func record(opponent_id: String, tell_id: String, plan: int) -> void:
	if tell_id == "":
		return
	if not entries.has(opponent_id):
		entries[opponent_id] = {}
	var by_tell: Dictionary = entries[opponent_id]
	if not by_tell.has(tell_id):
		by_tell[tell_id] = {"seen": 0, "bluff": 0, "strong": 0, "normal": 0}
	var row: Dictionary = by_tell[tell_id]
	row["seen"] += 1
	match plan:
		OpponentAI.Plan.BLUFF:
			row["bluff"] += 1
		OpponentAI.Plan.STRONG:
			row["strong"] += 1
		_:
			row["normal"] += 1


## Odd-even: a habit seen while the monster hid, and the parity it turned out to hold.
func record_parity(opponent_id: String, tell_id: String, parity: int) -> void:
	if tell_id == "":
		return
	if not entries.has(opponent_id):
		entries[opponent_id] = {}
	var by_tell: Dictionary = entries[opponent_id]
	if not by_tell.has(tell_id):
		by_tell[tell_id] = {"seen": 0, "odd": 0, "even": 0}
	var row: Dictionary = by_tell[tell_id]
	row["seen"] += 1
	if not row.has("odd"):
		row["odd"] = 0
		row["even"] = 0
	row["odd" if parity == 1 else "even"] += 1


func count(opponent_id: String, tell_id: String, key: String) -> int:
	if not entries.has(opponent_id) or not entries[opponent_id].has(tell_id):
		return 0
	return entries[opponent_id][tell_id].get(key, 0)


## Korean lines for the notebook panel, one per tell seen.
func summary(opponent_id: String) -> Array[String]:
	var lines: Array[String] = []
	if not entries.has(opponent_id):
		return lines
	for tell_id in entries[opponent_id]:
		var row: Dictionary = entries[opponent_id][tell_id]
		if row.has("odd"):
			lines.append("%s %d번 → 홀 %d · 짝 %d" % [OpponentAI.tell_short(tell_id), row["seen"], row["odd"], row["even"]])
		else:
			lines.append("%s %d번 → 허세 %d · 강한 패 %d · 보통 %d" % [
				OpponentAI.tell_short(tell_id), row["seen"], row["bluff"], row["strong"], row["normal"]])
	return lines
