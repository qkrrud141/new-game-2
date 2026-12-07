class_name OpponentAI
extends RefCounted
## Monster gambler brain (pure logic, no nodes). Game-agnostic: it reasons from equity.
## At the deal the monster picks a plan from its hand strength. The plan drives its bets
## and its tell (a visible habit). Each personality has one signature tell that is
## usually, but not always, honest. Reading that tell is the core skill of the game.

enum Personality { CALCULATOR, BLUFFER, MIMIC, IMP, ARMOR, CERBERUS, ARACHNE, GARGOYLE, ORC, GNOLL }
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
	# Floor 3 (blackjack): a by-the-book guard whose empty helmet hops when it lies,
	# and a three-headed pup that cannot keep its tail still on a good hand.
	Personality.ARMOR: {
		"label": "신중파",
		"bluff_rate": 0.14,
		"looseness": 0.0,
		"tell": "helmet",
		"tell_when_true": 0.8,
		"tell_when_false": 0.1,
		"tell_means": Plan.BLUFF,
	},
	Personality.CERBERUS: {
		"label": "허세꾼",
		"bluff_rate": 0.42,
		"looseness": 0.12,
		"tell": "wag",
		"tell_when_true": 0.78,
		"tell_when_false": 0.14,
		"tell_means": Plan.STRONG,
	},
	# Floor 4 (liar's dice) flips it back: the careful librarian pushes up her glasses when
	# her own dice back the bid, the stone gargoyle's wings flutter when it is lying.
	Personality.ARACHNE: {
		"label": "신중파",
		"bluff_rate": 0.16,
		"looseness": 0.0,
		"tell": "glasses",
		"tell_when_true": 0.8,
		"tell_when_false": 0.12,
		"tell_means": Plan.STRONG,
	},
	Personality.GARGOYLE: {
		"label": "허세꾼",
		"bluff_rate": 0.44,
		"looseness": 0.12,
		"tell": "wings",
		"tell_when_true": 0.78,
		"tell_when_false": 0.14,
		"tell_means": Plan.BLUFF,
	},
	# Floor 6 (hold'em with a face-down flop card): from here on a monster also has a fake tell,
	# a gesture that looks like its habit but means nothing. It shows with chance "fake_rate"
	# on a hand where the real habit did not show.
	Personality.ORC: {
		"label": "신중파",
		"bluff_rate": 0.15,
		"looseness": 0.0,
		"tell": "apron",
		"tell_when_true": 0.75,
		"tell_when_false": 0.15,
		"tell_means": Plan.STRONG,
		"fake_tell": "neck_crack",
		"fake_rate": 0.10,
	},
	Personality.GNOLL: {
		"label": "허세꾼",
		"bluff_rate": 0.45,
		"looseness": 0.12,
		"tell": "fang",
		"tell_when_true": 0.75,
		"tell_when_false": 0.15,
		"tell_means": Plan.BLUFF,
		"fake_tell": "ear",
		"fake_rate": 0.10,
	},
}

const TELL_TEXT := {
	"tap": "손가락으로 탁자를 톡톡 두드린다",
	"look_away": "슬쩍 눈을 피한다",
	"lid": "뚜껑을 덜컥거린다",
	"giggle": "어깨를 들썩이며 킥킥댄다",
	"helmet": "투구가 덜컥 들썩인다",
	"wag": "꼬리를 붕붕 흔든다",
	"glasses": "안경을 쓱 밀어 올린다",
	"wings": "돌날개를 파닥거린다",
	"apron": "가죽 앞치마 매듭을 만지작거린다",
	"neck_crack": "목을 우두둑 꺾는다",
	"fang": "송곳니를 날름 핥는다",
	"ear": "귀를 쫑긋 세운다",
	"": "딱히 눈에 띄는 버릇이 없다",
}

const TELL_SHORT := {
	"tap": "탁자 두드리기",
	"look_away": "눈 피하기",
	"lid": "뚜껑 덜컥",
	"giggle": "어깨 들썩",
	"helmet": "투구 들썩",
	"wag": "꼬리 흔들기",
	"glasses": "안경 올리기",
	"wings": "날개 파닥",
	"apron": "앞치마 매듭",
	"neck_crack": "목 우두둑",
	"fang": "송곳니 핥기",
	"ear": "귀 쫑긋",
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
	# Blackjack lines: raise = double, call = take a double, check = stand, fold = surrender.
	Personality.ARMOR: {
		"greet": ["철컹. 근무 중이다. 짧게 끝내지.", "규정대로 간다. 21을 넘기면 끝이다."],
		"raise": ["철컹. 판을 두 배로.", "두 배. 규정 위반은 아니다."],
		"call": ["받겠다.", "그 정도는 막아 낸다."],
		"check": ["여기서 멈춘다.", "정지."],
		"hit": ["한 장 더.", "보급 요청."],
		"fold": ["후퇴한다. 전술적으로.", "이번 판은 물러선다."],
		"win": ["임무 완수.", "규정대로다."],
		"lose": ["…갑옷에 금이 갔군.", "보고서에 적을 수 없는 결과다."],
		"tilt": ["철컹철컹! 돌격이다!", "규정 따위 집어치워!"],
		"read_double": ["네 더블, 지난번엔 빈 수레였지.", "그 더블, 믿지 않는다."],
		"read_scared": ["또 물러설 텐가?", "넌 두 배 앞에서 늘 물러서더군."],
		"read_stand": ["넌 일찍 멈추는 버릇이 있다.", "그 정도면 나도 멈춘다."],
	},
	Personality.CERBERUS: {
		"greet": ["멍! 우리 셋이랑 붙자고?", "왼쪽이 이긴대! 아니, 가운데가!"],
		"raise": ["두 배다 멍!", "크르릉, 더 걸어!"],
		"call": ["받는다 멍!", "셋이 합치면 안 무서워!"],
		"check": ["여기서 멈춰… 멈추라고!", "기다려! 착하지!"],
		"hit": ["한 장 더 멍!", "더 줘! 더!"],
		"fold": ["깨갱… 이번만이야.", "낑… 포기!"],
		"win": ["멍멍멍! 우리가 이겼다!", "간식 칩 냠냠!"],
		"lose": ["깨갱!", "가운데 탓이야! 아니, 왼쪽 탓이야!"],
		"tilt": ["크르르릉! 다 물어뜯어!", "세 배로 화났다!"],
		"read_double": ["킁킁, 그 더블 허세 냄새 나!", "또 뻥이지? 받는다 멍!"],
		"read_scared": ["또 도망갈 거지? 멍!", "겁쟁이 냄새 난다!"],
		"read_stand": ["너 맨날 일찍 멈추잖아!", "킁… 낮은 냄새야."],
	},
	# Liar's dice lines: raise = a bid, call = "lie!", fold = giving up a doubt it lost.
	Personality.ARACHNE: {
		"greet": ["쉿. 서고에서는 조용히. 주사위만 말하게 하죠.", "거짓말도 한 권의 책이에요. 끝까지 읽어 드리죠."],
		"raise": ["기록대로 부르겠어요.", "각주까지 확인했어요."],
		"call": ["거짓말. 그 문장은 틀렸어요.", "출처가 없군요. 거짓말!"],
		"check": ["조용히 넘기죠.", "다음 장으로."],
		"fold": ["…이번 장은 덮겠어요.", "오독이었군요."],
		"win": ["정정할 필요 없겠네요.", "기록과 일치해요."],
		"lose": ["이런… 오탈자가 있었네요.", "책장이 찢어졌어요."],
		"tilt": ["금서를 펼치게 만들었군요!", "여덟 다리 전부로 덤비죠!"],
		"read_liar": ["당신 선언은 늘 부풀려져 있었죠.", "그 숫자, 이번에도 각색이에요."],
		"read_honest": ["당신은 가진 눈만 부르더군요. 믿고 얹죠.", "정직한 저자시네요. 그 위에 쓰겠어요."],
		"read_timid": ["당신은 좀처럼 의심을 안 하죠.", "어차피 안 열어 볼 거잖아요?"],
	},
	Personality.GARGOYLE: {
		"greet": ["크하! 돌처럼 굳은 얼굴, 못 읽을걸?", "천 년 동안 지붕에서 거짓말 연습만 했다!"],
		"raise": ["더 불러! 크하하!", "올린다! 돌은 안 떨려!"],
		"call": ["거짓말! 컵 열어!", "크하, 뻥이지!"],
		"check": ["흥, 넘긴다.", "네 차례다, 말랑이."],
		"fold": ["쳇, 금 갔네.", "이번만 봐준다!"],
		"win": ["크하하! 돌머리가 이겼다!", "봤냐? 표정 하나 안 변했지?"],
		"lose": ["으악, 금 갔다!", "날개가 저려서 그래!"],
		"tilt": ["부숴 버리겠다! 다 불러!", "지붕째 떨어뜨려 주지!"],
		"read_liar": ["또 부풀렸지? 다 보인다!", "네 숫자는 늘 바람 들었어!"],
		"read_honest": ["넌 정직하잖아? 그 눈 믿고 간다!", "착한 말랑이, 네 말 위에 얹는다!"],
		"read_timid": ["넌 어차피 의심 안 하잖아? 크하!", "겁쟁이는 컵을 못 열지!"],
	},
	# Floor 6, the torture chamber.
	Personality.ORC: {
		"greet": ["앉게. 자네 습관부터 수첩에 적어 두지.", "서두를 것 없네. 여기선 시간이 넉넉하거든."],
		"raise": ["이만큼. 올리겠네.", "수첩에 적힌 대로야. 더 걸게."],
		"call": ["받지. 적어 두겠네.", "그 정도는 받아 주지."],
		"check": ["천천히 보세나.", "자네 차례일세."],
		"fold": ["이번 장은 접지.", "…기록해 두겠네."],
		"win": ["수첩 그대로군.", "또 한 줄 적었네."],
		"lose": ["…수첩에 없던 일이군.", "자네, 습관을 바꿨나?"],
		"tilt": ["수첩을 찢어 버리겠네!", "더는 점잖게 안 해!"],
	},
	Personality.GNOLL: {
		"greet": ["히히, 빚 받으러 왔다. 네 칩이 곧 내 빚이지.", "앉아, 앉아. 다 내놓고 가면 돼."],
		"raise": ["더 걸어! 깎아 주지 않는다!", "히히, 이자까지 올린다!"],
		"call": ["받는다. 어차피 내 몫이다.", "히힛, 따라 줄게."],
		"check": ["서두르지 마. 어차피 받아 갈 거니까.", "네 차례야."],
		"fold": ["쳇, 이번 이자는 봐준다.", "으르릉, 다음엔 두 배다."],
		"win": ["히히히! 수금 완료!", "고맙다, 영혼 칩!"],
		"lose": ["이, 이건 내 칩이야!", "으르릉… 장부에 없는 일이야!"],
		"tilt": ["다 내놔! 전부!", "이자 열 배다!"],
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
	if rng.randf() < chance:
		return p["tell"]
	# Floor 6 on: a look-alike gesture that means nothing, so a habit is not proof.
	if p.has("fake_tell") and rng.randf() < float(p["fake_rate"]):
		return p["fake_tell"]
	return ""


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
