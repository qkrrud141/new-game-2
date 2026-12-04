class_name OpponentAI
extends RefCounted
## Monster gambler brain (pure logic, no nodes). Game-agnostic: it reasons from equity.
## At the deal the monster picks a plan from its hand strength. The plan drives its bets
## and its tell (a visible habit). Each personality has one signature tell that is
## usually, but not always, honest. Reading that tell is the core skill of the game.

enum Personality { CALCULATOR, BLUFFER, SKELETON, BAT }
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
	Personality.SKELETON: {
		"label": "계산꾼",
		"bluff_rate": 0.15,
		"looseness": 0.02,
		# Rattles its jaw when it likes its hand.
		"tell": "rattle",
		"tell_when_true": 0.8,
		"tell_when_false": 0.12,
		"tell_means": Plan.STRONG,
	},
	Personality.BAT: {
		"label": "허세꾼",
		"bluff_rate": 0.45,
		"looseness": 0.1,
		# Flaps its wings when bluffing.
		"tell": "flap",
		"tell_when_true": 0.75,
		"tell_when_false": 0.15,
		"tell_means": Plan.BLUFF,
	},
}

const TELL_TEXT := {
	"tap": "손가락으로 탁자를 톡톡 두드린다",
	"look_away": "슬쩍 눈을 피한다",
	"rattle": "턱뼈를 딱딱 부딪친다",
	"flap": "날개를 파닥거린다",
	"": "딱히 눈에 띄는 버릇이 없다",
}

const TELL_SHORT := {
	"tap": "탁자 두드리기",
	"look_away": "눈 피하기",
	"rattle": "턱 부딪치기",
	"flap": "날개 파닥임",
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
	Personality.SKELETON: {
		"greet": ["딸깍… 앉게, 산 자여.", "내 뼈는 거짓말을 못 하지. 아마도."],
		"raise": ["판을 키워 보지.", "딸깍딸깍. 올린다."],
		"call": ["받겠다.", "그 정도는 무덤까지 가져가지."],
		"check": ["서두를 것 없다. 시간은 많으니.", "넘기지."],
		"fold": ["이번 생은 접지.", "흠. 내려놓겠다."],
		"win": ["죽은 자가 이기는군.", "딸깍. 예상대로."],
		"lose": ["뼈가 시리군…", "이런, 갈비뼈가 아프다."],
		"tilt": ["무덤에서 일어난 보람이 없잖나!", "다 걸겠다. 딸깍딸깍!"],
	},
	Personality.BAT: {
		"greet": ["끼끼! 반짝이는 칩이다!", "어둠 속에선 내가 왕이지, 끼끼."],
		"raise": ["끼끼! 더 걸어!", "날 따라올 수 있겠어?"],
		"call": ["좋아, 받아 주지!", "끼끼, 그 정도야?"],
		"check": ["음~ 넘길게.", "끼… 네 차례."],
		"fold": ["치사하게! 날아가 버릴 테다.", "끼잉… 이번만."],
		"win": ["끼끼끼! 내 거다!", "반짝반짝, 다 내 거!"],
		"lose": ["끼이잉!", "내 칩… 내 반짝이…"],
		"tilt": ["끼아악! 전부 다 걸어!", "열받아서 거꾸로 매달리겠네!"],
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
