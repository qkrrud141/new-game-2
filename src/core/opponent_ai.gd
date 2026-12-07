class_name OpponentAI
extends RefCounted
## Monster gambler brain (pure logic, no nodes). Game-agnostic: it reasons from equity.
## At the deal the monster picks a plan from its hand strength. The plan drives its bets
## and its tell (a visible habit). Each personality has one signature tell that is
## usually, but not always, honest. Reading that tell is the core skill of the game.

enum Personality { CALCULATOR, BLUFFER, MIMIC, IMP }
enum Plan { STRONG, MEDIUM, BLUFF, WEAK }

const PROFILES := {
	Personality.CALCULATOR: {
		"label": "계산꾼",
		"bluff_rate": 0.12,
		"looseness": 0.0,
		# Taps the table when bluffing.
		"tell": "tap",
		"tell_when_true": 0.8,
		"tell_when_false": 0.1,
		"tell_means": Plan.BLUFF,
	},
	Personality.BLUFFER: {
		"label": "허세꾼",
		"bluff_rate": 0.4,
		"looseness": 0.12,
		# Looks away when holding a strong hand.
		"tell": "look_away",
		"tell_when_true": 0.75,
		"tell_when_false": 0.15,
		"tell_means": Plan.STRONG,
	},
	# Floor 2 flips the lesson: a careful player whose habit means strength,
	# and a reckless one whose habit means a bluff.
	Personality.MIMIC: {
		"label": "신중파",
		"bluff_rate": 0.15,
		"looseness": 0.02,
		# Rattles its lid when it likes its hand.
		"tell": "lid",
		"tell_when_true": 0.8,
		"tell_when_false": 0.12,
		"tell_means": Plan.STRONG,
	},
	Personality.IMP: {
		"label": "허세꾼",
		"bluff_rate": 0.45,
		"looseness": 0.1,
		# Giggles, shoulders bouncing, when bluffing.
		"tell": "giggle",
		"tell_when_true": 0.75,
		"tell_when_false": 0.15,
		"tell_means": Plan.BLUFF,
	},
}

const TELL_TEXT := {
	"tap": "손가락으로 탁자를 톡톡 두드린다",
	"look_away": "슬쩍 눈을 피한다",
	"lid": "뚜껑을 덜컥거린다",
	"giggle": "어깨를 들썩이며 킥킥댄다",
	"": "딱히 눈에 띄는 버릇이 없다",
}

const TELL_SHORT := {
	"tap": "탁자 두드리기",
	"look_away": "눈 피하기",
	"lid": "뚜껑 덜컥",
	"giggle": "어깨 들썩",
}

const LINES := {
	Personality.CALCULATOR: {
		"greet": ["확률은 거짓말을 안 하지.", "계산은 끝났다. 앉아라."],
		"raise": ["기댓값이 충분하군. 올리지.", "숫자가 내 편이다."],
		"call": ["받아 주지.", "그 정도면 계산 안이다."],
		"check": ["지켜보겠다.", "서두를 필요 없지."],
		"fold": ["이번 판은 버린다.", "숫자가 안 맞는군."],
		"win": ["예상대로군.", "확률은 배신하지 않아."],
		"lose": ["…계산 착오다.", "있을 수 없는 확률이군."],
		"tilt": ["이건 통계적으로 말이 안 돼!", "다시 계산해… 다시!"],
	},
	Personality.BLUFFER: {
		"greet": ["크하하! 털어 주마!", "오늘 운이 좋아 보이는데? 내가 뺏어야지."],
		"raise": ["겁나냐? 더 걸어!", "크하하, 다 걸어 보라고!"],
		"call": ["재밌네, 받아 줄게!", "그걸로 날 겁줄 수 있을 것 같아?"],
		"check": ["흐흐… 네 차례야.", "뭘 망설여?"],
		"fold": ["쳇, 운 좋은 줄 알아.", "이번만 봐준다!"],
		"win": ["크하하! 내 말이 맞지?", "역시 난 천재야!"],
		"lose": ["뭐, 뭐야 이거!", "치사하게!"],
		"tilt": ["이번엔 진짜다! 다 걸어!", "열받네! 덤벼!"],
	},
	Personality.MIMIC: {
		"greet": ["철컥… 반짝이는 건 전부 내 상자에 들어가지.", "어서 와. 네 칩이 들어갈 자리는 비워 뒀어."],
		"raise": ["덜컥덜컥. 올린다.", "상자가 배고프군. 판을 키우지."],
		"call": ["받지. 철컥.", "그 정도는 삼켜 주지."],
		"check": ["뚜껑 닫고 지켜보지.", "서두를 것 없다. 상자는 안 도망가."],
		"fold": ["이번 건 뱉어 주지.", "흠, 맛이 없군. 내려놓겠다."],
		"win": ["덜컥! 잘 먹었다.", "역시 상자는 가득 채워야 제맛이지."],
		"lose": ["내 보물이… 텅 비었어.", "뚜껑이 안 닫히는군…"],
		"tilt": ["다 삼켜 버리겠다! 덜컥덜컥!", "내 상자를 비운 대가를 치러라!"],
	},
	Personality.IMP: {
		"greet": ["킥킥! 새 호구… 아니, 손님이다!", "악마랑 내기하면 뭐가 걸리는지 알지? 킥킥."],
		"raise": ["킥킥, 더 걸어 볼까?", "올린다! 무섭지? 무섭지?"],
		"call": ["좋아, 받아 주지! 킥킥.", "그 정도로 날 겁주려고?"],
		"check": ["음~ 넘길게. 킥.", "네 차례야, 손님."],
		"fold": ["쳇, 이번만 봐준다!", "킥… 오늘은 운이 좋네?"],
		"win": ["킥킥킥! 계약 성립!", "영혼 칩 잘 먹을게~"],
		"lose": ["이, 이건 반칙이야!", "킥… 킥… 하나도 안 웃겨."],
		"tilt": ["열받아! 다 걸어!", "악마를 화나게 했겠다?!"],
	},
}

const MAX_TILT := 2

var personality: int
var display_name: String
var rng := RandomNumberGenerator.new()
## 0 calm .. MAX_TILT furious. A tilted monster bluffs more and calls looser.
var tilt := 0


func _init(personality_id: int, name_text: String, seed_value: int = 0) -> void:
	personality = personality_id
	display_name = name_text
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func profile() -> Dictionary:
	return PROFILES[personality]


func make_plan(equity: float) -> int:
	if equity >= 0.72:
		return Plan.STRONG
	if equity >= 0.5:
		return Plan.MEDIUM
	if rng.randf() < profile()["bluff_rate"] + 0.15 * tilt:
		return Plan.BLUFF
	return Plan.WEAK


## On each new street: a bluff tends to keep its story going while the hand stays weak
## (a "barrel"); everything else re-plans from the new equity.
func replan(previous_plan: int, equity: float) -> int:
	if previous_plan == Plan.BLUFF and equity < 0.5 and rng.randf() < 0.7:
		return Plan.BLUFF
	return make_plan(equity)


func add_tilt(amount: int) -> void:
	tilt = clampi(tilt + amount, 0, MAX_TILT)


## Returns a tell id ("" when the monster shows nothing).
func tell_for(plan: int) -> String:
	var p := profile()
	var chance: float = p["tell_when_true"] if plan == p["tell_means"] else p["tell_when_false"]
	return p["tell"] if rng.randf() < chance else ""


## Chooses an action for seat 1. `player_bluff_reputation` is 0..1: how often the player's
## raises turned out to be bluffs. A known bluffer gets called more often.
func decide(plan: int, equity: float, to_call: int, pot: int, can_raise: bool, max_raise: int, player_bluff_reputation: float) -> Dictionary:
	var pot_odds := 0.0
	if to_call > 0:
		pot_odds = float(to_call) / float(pot + to_call)
	var looseness: float = profile()["looseness"] + (player_bluff_reputation - 0.5) * 0.3 + 0.08 * tilt
	var raise_size := clampi(maxi(2, floori(pot * 0.75)), 1, maxi(max_raise, 1))

	match plan:
		Plan.STRONG:
			if can_raise and rng.randf() < 0.75:
				return _act(BettingRound.Action.RAISE, raise_size)
			return _act(BettingRound.Action.CALL)
		Plan.BLUFF:
			if can_raise and (to_call == 0 or rng.randf() < 0.35):
				return _act(BettingRound.Action.RAISE, raise_size)
			if to_call > 0 and rng.randf() < 0.55:
				return _act(BettingRound.Action.FOLD)
			return _act(BettingRound.Action.CALL)
		Plan.MEDIUM:
			if to_call == 0:
				if can_raise and rng.randf() < 0.3:
					return _act(BettingRound.Action.RAISE, maxi(1, floori(raise_size / 2.0)))
				return _act(BettingRound.Action.CALL)
			if equity + looseness >= pot_odds + 0.05:
				return _act(BettingRound.Action.CALL)
			return _act(BettingRound.Action.FOLD)
		_:
			if to_call == 0:
				return _act(BettingRound.Action.CALL)
			if equity + looseness >= pot_odds + 0.1:
				return _act(BettingRound.Action.CALL)
			return _act(BettingRound.Action.FOLD)
	return _act(BettingRound.Action.CALL)


func line_for(kind: String) -> String:
	var options: Array = LINES[personality].get(kind, [""])
	return options[rng.randi_range(0, options.size() - 1)]


static func tell_text(tell_id: String) -> String:
	return TELL_TEXT.get(tell_id, "")


static func tell_short(tell_id: String) -> String:
	return TELL_SHORT.get(tell_id, tell_id)


func _act(action: int, amount: int = 0) -> Dictionary:
	return {"action": action, "amount": amount}
