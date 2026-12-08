# 인수인계 (다음 작업자에게)

Soul Stakes (마왕성의 도박사): 마왕성 40층을 도박으로 올라가는 로그라이크. Godot 4.7.2, GDScript, GL Compatibility 렌더러.
기획 전체는 [GDD.md](GDD.md), 코드 구조는 [PROJECT.md](PROJECT.md)에 있다. 사용자에게는 **한국어**로 답한다.

## 지금 된 것

- 첫 화면: 3D 테이블에 캐릭터 5명, 픽셀 로고, START 글자 버튼, 기록 패널 (`src/ui/title_screen.gd`)
- 1층 홀덤 (고블린, 쥐) — `src/table/table_3d.gd` (공용 테이블 씬, 다른 게임이 상속)
- 2층 홀짝 (미믹, 임프) — `src/table/oddeven_3d.gd`, 규칙/AI는 `src/core/odd_even.gd`
- 3층 블랙잭 (갑옷 파수꾼, 케르베로스 삼둥이) — `src/table/blackjack_3d.gd`, 규칙/AI는 `src/core/blackjack.gd`. 화면 승인됨. 몬스터 3D는 Tripo 모델(`assets/models/armor.glb`, `cerberus.glb`, `table_3d.gd`의 `MODELS`/`MODEL_TUNING`에 등록)이다. `tools/model_shrink/rig.gd`의 `armor`/`cerberus` 항목으로 엉덩이·척추·머리 뼈만 넣었고(팔 뼈는 메시에서 떨어진 곳에 둔 빈 뼈), 버릇(투구 벗김·꼬리 흔들기)은 `_play_tell`의 기본 뼈 포즈(`lid`/`giggle`)로 돌아간다. 2D/초상화는 임시(`tools/make_floor3_art.py`). 임시 모형 코드(`placeholder_monsters.gd`)는 `ARTS`가 비어 안 쓰이지만 아직 안 지웠다 — 4층 모델까지 확인한 뒤 지운다
- 4층 라이어 다이스 (아라크네 사서, 가고일 꼬마) — `src/table/liars_dice_3d.gd`, 규칙/AI는 `src/core/liars_dice.gd`. 화면 승인됨(PR #4 · 브랜치 `floor4-liars-dice`). 몬스터 3D는 Tripo 모델(`assets/models/arachne.glb`, `gargoyle.glb`, `MODELS`에 등록)이다. `rig.gd`의 `arachne`/`gargoyle` 항목으로 엉덩이·척추·머리 뼈만 넣었다(팔 뼈는 빈 뼈). 모델은 컵을 쥔 채 굳어 있어서 버릇(안경·날개)은 기본 버릇(`tap`/`giggle`) 뼈 포즈로 돌아간다 — 날개·팔을 따로 움직이려면 뼈를 더 넣어야 한다. 2D/초상화/주사위 그림은 `tools/make_floor4_art.py`. 임시 모형(`placeholder_monsters.gd`)은 이제 `ARTS`가 비어 안 쓰인다. 지워도 된다(`blackjack_3d.gd`·`liars_dice_3d.gd`의 `_build_opponent` 오버라이드와 `_parts` 처리도 같이)
- 5층 휴식층 마왕군 오락실 (브랜치 `floor5-rest`, 화면 승인됨) — 몬스터 없음, 동료만 따라다닌다. 2D 층 `src/explore/rest_floor_2d.gd`(부스 4개) → 3D 게임 화면 `src/rest/rest_games.gd`(공용 틀) + 게임별 보드 `horse_board.gd`(경마), `slot_board.gd`(슬롯), `dice_board.gd`(대소 주사위), `scratch_board.gd`(스크래치 복권). 3D 공용 방/조명은 `src/rest/rest_world.gd`(table_3d 스타일). 규칙·확률은 `src/core/`(`rest_floor.gd`, `horse_race.gd`, `slot_machine.gd`, `big_small.gd`, `scratch_ticket.gd`, 전부 시드 고정)이고 테스트는 `tests/rest_tests.gd`. 한 판 최대 5칩(`RestFloor.BET_CAP`), 층의 첫 복권은 공짜, 결과는 팝업 없이 화면에 바로 뜬다. 경마는 1등이 결승선을 넘기까지 10초(`horse_board.gd` `WINNER_TIME`), 승자는 `HorseRace.finishing_order`로 먼저 정해지고 중간에 선두가 바뀐다. **아직 임시**: 흑염 말(1번 레인)만 Tripo 모델(`assets/models/steed_black.glb`)이고, 청염·홍염·자염 말 3마리, 슬롯 기계, 주사위 컵, 복권 카드는 기본 도형으로 만든 모형이다. 심볼·복권 그림은 2D 픽셀(`tools/make_floor5_art.py`). 악몽마 Tripo 프롬프트는 `/workspace/soulstakes_tripo_prompts/v2_not_cute.txt`(조율자 보관, 저장 이름 `assets/models/steed_<black|blue|red|green>.glb`). `horse_board.gd`의 `_make_steed`는 `assets/models/steed_<이름>.glb`가 있으면 그 모델(옆으로 `STEED_YAW`도 돌리고 길이 `STEED_LENGTH`m로 맞춤, 질주 때 위아래·좌우로 흔들림)을 쓰고 없으면 도형 모형을 쓴다. 모델 파일만 넣으면 자동으로 바뀐다(새 모델의 진행 방향이 +X에서 틀어져 있으면 `STEED_YAW`를 고친다). 6층부터는 아직 없다(`LAST_BUILT_FLOOR = 5`)
- 판 사이 흐름(홀덤·블랙잭·라이어 다이스): 판이 끝나면 배너만 뜨고 `_after_hand`가 다음 판을 저절로 돌린다. 결과 카드는 승부가 끝날 때만. 판 중간에 나가는 건 `_get_up_button`
- 층 화면 2D 픽셀 (`src/explore/floor_2d.gd`), 계단, 따라다니는 동료, 1층 악명 제단
- 성장: 현상금, 층별 판돈, 악명 영구 강화(저장), 동료 능력(런 전체에서 한 번씩만)
- 3D 캐릭터: 사용자가 Tripo로 뽑은 GLB를 `tools/model_shrink`로 줄이고 뼈대를 넣어 `assets/models/`에 둠
- 음악(`tools/make_music.py`), 효과음, 버튼 스킨(`src/ui/ui_style.gd`, 아트는 `tools/make_table_art.py`)

## 층 계획 (사용자와 확정)

| 층 | 내용 |
|---|---|
| 1 | 홀덤 (완료) |
| 2 | 홀짝 (완료) |
| 3 | **블랙잭** (화면 승인됨 · 브랜치 `floor3-blackjack`) |
| 4 | **라이어 다이스** (화면 승인됨 · 브랜치 `floor4-liars-dice`) |
| 5 | **휴식층**: 경마, 슬롯, 대소 주사위, 스크래치 복권. 영혼 칩을 조금씩 건다(한 판 최대 5칩). 화면 승인됨 · 브랜치 `floor5-rest` |
| 6~9 | 1~4층 게임 순서 반복, 더 센 몬스터 |
| 10 | 보스: 포커(홀덤). 보스 전용 스킬, 더 강한 심리전 |

`src/autoload/game.gd`의 `FLOOR_GAMES`, `GAME_SCENES`, `FLOORS`에 층을 추가한다. 새 게임은 `oddeven_3d.gd`처럼 `table_3d.gd`를 상속해서 훅(`_game_id`, `_game_title`, `_tutorial_pages`, `_rules_text`, `_pot_amount`, `_shown_stacks`, `_stakes`, `_start_hand`, `_update_ui`, `_update_actions`, `_can_use_companion`, `_apply_companion`)만 바꾼다.

새 게임마다 꼭 넣을 것:
- 처음 앉으면 딜러가 규칙을 설명하는 튜토리얼 페이지
- 몬스터 버릇은 **몸짓으로만** 보여 주기 (글로 쓰지 않는다). 결판 뒤 버릇 수첩에만 기록
- 심리전 요소 (몬스터가 플레이어 패턴을 읽는 등)
- 동료 4명의 그 게임용 능력 (`_apply_companion`)
- `tests/test_runner.gd`에 규칙/AI 단위 테스트, `tests/smoke_play.gd`에 실제 플레이 몇 판

## 사용자 취향 (중요)

- **화면이 바뀌는 작업은 먼저 시안(스크린샷)을 보여 주고 승인 받은 뒤 적용한다.** 확인 없이 바꿨다가 혼난 적 있음.
- 게임성 최우선. 촌스러운 장식 싫어함 (버튼 뿔 장식은 삭제 요청받음).
- 화면을 어지럽히는 것 싫어함: 버릇 설명 글, 딜러 귀띔, 큰 네모 칸 다 없앰. 말칸은 말할 때만 3초 뜨고 사라짐. 몬스터 이름은 머리 위에 떠 있음.
- 폰 버전(웹)은 **요청할 때만** 만든다. PC는 윈도우 exe.
- 일반 몬스터는 귀엽거나 2등신으로 만들지 않는다. 1·2층 고블린·쥐·미믹·임프 느낌이 기준이고, 다크 판타지에 교활하거나 음흉한 표정, 거친 질감으로 간다. 보스·사천왕·마왕은 무섭게. "해골/박쥐 같은 흔한 몬스터" 싫어함 → 마왕성다운 출연진(GDD 출연진 표).
- 3D 모델은 사용자가 Tripo로 뽑아 준다 (Smart Low Poly, 2만 폴리곤, PBR 끔, 리깅 끔, GLB). 프롬프트는 300자 이내. 새 Tripo 프롬프트는 조율자가 보관하는 `/workspace/soulstakes_tripo_prompts/v2_not_cute.txt`.

## 명령어

```
# 테스트 (단위 + 실제 플레이)
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/smoke_play.gd

# 스크린샷 (리눅스 가상 화면)
xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot.gd

# 아트/음악 다시 만들기 (주의: 전부 다시 돌리면 기존 PNG가 바이트 단위로 바뀐다. 필요한 것만)
python3 tools/make_sprites.py && python3 tools/make_table_art.py && python3 tools/make_title_art.py && python3 tools/make_music.py
python3 tools/make_floor3_art.py   # 3층 배경, 갑옷/케르베로스 2D와 임시 초상화만
python3 tools/make_floor4_art.py   # 4층 배경, 아라크네/가고일 2D, 임시 초상화, 주사위 그림만

# 3층 시안 스크린샷 (덱을 쌓아서 같은 장면을 찍는다)
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor3.gd -- /workspace/soulstakes_f3_mockups
# 4층 시안 (주사위를 쌓아서 찍는다)
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor4.gd -- /workspace/soulstakes_f4_mockups

# 오프닝 시안 (새 게임 START 때 나오는 컷신)
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_opening.gd -- /workspace/soulstakes_opening_mockups

# 5층 시안 (결과를 쌓아서 15장을 찍는다)
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor5.gd -- /workspace/soulstakes_f5_mockups

# 윈도우 exe (export_presets.cfg의 "Windows Desktop", windows 템플릿 필요). 출력 폴더는 저장소 밖에 둔다
godot --headless --path . --export-release "Windows Desktop" /workspace/soulstakes_exports/<이름>/SoulStakes.exe

# 웹(폰) 빌드 — 요청 있을 때만
GODOT=godot tools/build_web.sh
```

오프닝은 새 게임 START에서 한 번만 나오고(`Game.story_seen`, 저장 파일 `meta.cfg`에 기록), 이후에는 건너뛰어요. 타이틀의 "오프닝" 버튼으로 다시 볼 수 있어요.
컷 그림 6장은 아트 디렉터가 그린 도트입니다. `assets/opening/scene_1.png` ~ `scene_6.png`(320×180)만 교체하면 되고, 코드로 다시 그리지 마세요.

헤드리스/`--script` 실행에서는 저장 파일(`user://meta.cfg`)을 읽고 쓰지 않는다 (`Game.persist`).
