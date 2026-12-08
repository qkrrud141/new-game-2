class_name RestFloor
extends RefCounted
## Floor 5, the rest floor: four small games played against the house for a few soul chips.
## Every game shares one bet range (BET_MIN..BET_CAP per round). Each game's odds live in its
## own file: horse_race.gd, slot_machine.gd, big_small.gd, scratch_ticket.gd.
##
## Why these numbers: by floor 5 a run holds roughly 80-150 soul chips (start 30, bounties
## 8+8, 20+20, 32+32). Floor 3's ante is 3 (6 with a double), so a 5-chip cap means one rest
## round never risks more than one table hand. Every game pays back 87-98% on average, so the
## floor is a breather and a long shot, not a farm: grinding slowly loses chips.

const BET_MIN := 1
const BET_CAP := 5
const SCENE := "res://scenes/rest_games.tscn"
const FLOOR_SCENE := "res://scenes/rest_floor_2d.tscn"
const GAMES := ["horse", "slots", "dice", "scratch"]
const GAME_NAMES := {"horse": "경마", "slots": "슬롯", "dice": "대소 주사위", "scratch": "스크래치 복권"}


## The bet a player may actually place: at least BET_MIN, at most the cap or what they hold.
## 0 when they hold nothing.
static func clamp_bet(want: int, chips: int, cap: int = BET_CAP) -> int:
	if chips <= 0:
		return 0
	return clampi(want, BET_MIN, mini(cap, chips))


## True when `want` is more than the player may bet this round (the cap is what stops them).
static func over_cap(want: int, cap: int = BET_CAP) -> bool:
	return want > cap


## Key for "this run already took its free scratch ticket on this floor".
static func free_ticket_key(run: int, floor_number: int) -> String:
	return "rest_free_ticket_%d_%d" % [run, floor_number]
