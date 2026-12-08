class_name FearLines
extends RefCounted
## Lines a monster says as its chips run out (pure logic, no nodes). Written by the game
## planner in assets/data/monster_fear_lines.json (first10min.md §6), keyed by monster id,
## not by personality, so it stays apart from opponent_ai.gd's LINES. Swap that file to
## change the lines; no code change needed.
##
## ratio = monster chips now / its start chips (Game.opponents[id].chips):
##   calm      ratio >= 0.5
##   shaken    0.25 <= ratio < 0.5
##   terrified ratio < 0.25
## Triggers (the tables): one line when the band changes, checked after the pot is settled;
## one last_allin line right before the monster pushes its last chips in.
## A monster with no entry (or no lines for a band) just says nothing extra.

const PATH := "res://assets/data/monster_fear_lines.json"
const BANDS: Array[String] = ["calm", "shaken", "terrified"]
const LAST_ALLIN := "last_allin"

static var _by_id := {}
static var _loaded := false
## monster id -> band -> index of the last line used (no repeat twice in a row).
static var _last := {}


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_by_id = {}
	var text := FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	if not (parsed is Dictionary):
		return
	for entry in (parsed as Dictionary).get("monsters", []):
		if entry is Dictionary and entry.has("id"):
			_by_id[String(entry["id"])] = entry.get("lines", {})


static func reload() -> void:
	_loaded = false
	_last = {}


static func has_monster(monster_id: String) -> bool:
	_ensure()
	return _by_id.has(monster_id)


static func band_for(chips: int, start_chips: int) -> String:
	var ratio := float(chips) / float(maxi(start_chips, 1))
	if ratio >= 0.5:
		return "calm"
	if ratio >= 0.25:
		return "shaken"
	return "terrified"


## Band rank: 0 calm, 1 shaken (the 50% milestone), 2 terrified (the 25% milestone).
static func rank_of(band: String) -> int:
	return maxi(BANDS.find(band), 0)


static func lines_for(monster_id: String, band: String) -> Array:
	_ensure()
	var lines: Dictionary = _by_id.get(monster_id, {})
	var list: Variant = lines.get(band, [])
	return list if list is Array else []


## One line for the band, never the same line twice in a row; "" when there is none.
static func pick(monster_id: String, band: String, rng: RandomNumberGenerator) -> String:
	var lines := lines_for(monster_id, band)
	if lines.is_empty():
		return ""
	var key := monster_id + "/" + band
	var last: int = _last.get(key, -1)
	var index := rng.randi_range(0, lines.size() - 1)
	if lines.size() > 1 and index == last:
		index = (index + 1) % lines.size()
	_last[key] = index
	return String(lines[index])


## The planner's sketch: fear_line(monster_id, ratio) / last_allin_line(monster_id).
static func fear_line(monster_id: String, ratio: float, rng: RandomNumberGenerator) -> String:
	return pick(monster_id, band_for(roundi(ratio * 1000.0), 1000), rng)


static func last_allin_line(monster_id: String, rng: RandomNumberGenerator) -> String:
	return pick(monster_id, LAST_ALLIN, rng)
