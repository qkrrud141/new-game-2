class_name OpeningStory
extends RefCounted
## The opening cutscene's script: six short scenes, each a picture plus one or two lines in the
## hero's cocky first-person voice (pure data and helpers, no nodes).
## The owner's text, split into scenes (wording polished, meaning unchanged):
##   "마족 침공으로 인해 모든걸 잃고 피폐해져 도박이나 하면서 살아가던 내가 여신의 선택을 받아 용사로
##    뽑히게된다. 이러나저러나 힘든 삶, 마왕성에 침투했더니 싸움이 아니라 도박으로 승부를 본다?
##    이건 내가 잘하지. 바로 마왕까지 잡아보자."
## Art: tools/make_opening_art.py. Look and feel: src/ui/opening_scene.gd.

## Typewriter speed, characters per second.
const CHARS_PER_SECOND := 26.0

## "fx" picks the drifting specks over the picture: ember (rising sparks), mote (falling light),
## dust (slow floating dust) or "" for none.
const SCENES: Array[Dictionary] = [
	{
		"image": "res://assets/opening/scene_1.png",
		"lines": ["마족이 쳐들어온 날, 나는 모든 걸 잃었다.", "집도, 고향도, 남은 건 아무것도 없었다."],
		"fx": "ember",
	},
	{
		"image": "res://assets/opening/scene_2.png",
		"lines": ["그 뒤로는 하루하루 도박판에서 버텼다.", "잃을 것도 없는 놈이 겁낼 게 뭐 있겠어."],
		"fx": "dust",
	},
	{
		"image": "res://assets/opening/scene_3.png",
		"lines": ["그런 나를 여신이 골랐단다.", "용사님이라나 뭐라나."],
		"fx": "mote",
	},
	{
		"image": "res://assets/opening/scene_4.png",
		"lines": ["어차피 힘든 삶, 밑져야 본전이지.", "그래서 마왕성에 숨어들었다."],
		"fx": "",
	},
	{
		"image": "res://assets/opening/scene_5.png",
		"lines": ["그런데 이게 웬걸, 칼 대신 칩을 밀어 주네?", "여긴 싸움이 아니라 도박으로 승부를 본단다."],
		"fx": "",
	},
	{
		"image": "res://assets/opening/scene_6.png",
		"lines": ["이건 내가 잘하지.", "좋아, 바로 마왕까지 잡아 보자고."],
		"fx": "",
	},
]


static func scene_count() -> int:
	return SCENES.size()


## One scene's text, its lines joined by a line break.
static func scene_text(index: int) -> String:
	return "\n".join(SCENES[index]["lines"] as Array)


## How many characters of the text the typewriter has shown after `elapsed` seconds.
static func visible_count(text: String, elapsed: float) -> int:
	return clampi(int(elapsed * CHARS_PER_SECOND), 0, text.length())


## True when the opening should play before a new game (once per save).
static func should_play(story_seen: bool) -> bool:
	return not story_seen
