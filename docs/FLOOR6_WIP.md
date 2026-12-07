# 6층 (고문실) 작업 메모 — WIP, 시안 단계

브랜치 `floor6-wip` (playtest-all 기준). 알 님 승인 전이라 PR은 없고, 아래는 **시안을 찍기 위한 최소 구현**이다. 기준 문서는 `docs/FLOORS_20.md` (PR #6, 브랜치 `gdd-style-20f`).

## 6층 요약
- 구역 고문실, 홀덤, 블라인드 6/12(n/2n). 몬스터: 오크 형리(칩 104·현상금 48, 신중파), 놀 수금꾼(칩 96·현상금 48, 허세꾼).
- 비틀기: 플랍 3장 중 한 장이 엎은 채 놓인다(`table_3d.gd`를 상속한 `src/table/holdem_down_3d.gd`가 `_deal_board`만 바꾼다). 턴 베팅이 끝나 리버가 깔리기 직전에 열리고, 둘 중 하나가 올인이면 턴 카드가 깔리는 순간 먼저 열린다. 결판은 5장 모두.
- 버릇: 진짜 + 가짜 하나씩(`OpponentAI` 프로필의 `fake_tell`/`fake_rate`). 오크 앞치마 매듭 = 강한 패 / 목 우두둑 = 가짜. 놀 송곳니 핥기 = 허세 / 귀 쫑긋 = 가짜.
- 임시 모형: `src/table/placeholder_monsters_f6.gd` (귀여움 금지, 다크 판타지). 2D·초상화 도트는 `tools/make_floor6_art.py`(임시, 아트 디렉터가 다시 그릴 것). 층 배경은 `tools/make_sprites.py`의 `floor6_bg`.
- 규칙·튜토리얼 창은 쪽 넘김 + 스크롤(`open_window`). 글이 길어도 고정 크기라 버튼 줄이 움직이지 않고, 전체 화면 막(딤)이 게임 버튼을 막는다.

## 아직 구현하지 않은 것 (승인 후)
- 읽기 속도(`read_window`/`adapt_loss`)에 따른 전략 전환 로직. 연출만 있다(`show_strategy_shift()`).
- 6층 동료 능력(임시 문구), 16~18층의 엎은 카드 2장, 7층 이후.
- 입장료(10층부터)·칩 장부.

## 시안 다시 찍기
```
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/screenshot_floor6.gd -- /workspace/soulstakes_f6_mockups
xvfb-run -a -s "-screen 0 1024x768x24" godot --path . --rendering-driver opengl3 --resolution 1024x768 --script res://tests/screenshot_floor6.gd -- /workspace/soulstakes_f6_mockups small
```

## 알 님 결정 (2026-12-07 18:58, 시안 승인)
- 6층 시안 승인. 다만 지금은 초반 재미 개선이 먼저라 6층 이후 구현은 여기서 보류.
- 동료 능력: 오크 형리 = 한 판에 한 번 엎인 카드 엿보기 / 놀 수금꾼 = 허세 판을 이기면 칩 +10%.
- 가짜 버릇: 규칙 창에는 "가짜 몸짓이 섞여 있다"는 것만 알린다(세부 확률·기억 설명은 빼기).
- 놀은 하이에나형 gnoll 유지.
- 폴드한 뒤에도 엎인 카드를 공개한다.
- 화난 몬스터는 0.5초만 떨고 원래 자세로 돌아온다(ui-qa-fixes와 같은 방식).
- 재개 시: 모델 교체가 들어간 playtest-all(2a68138 이후)과 ui-qa-fixes를 먼저 merge하고 smoke_play 재실행. 최종 도트는 아트 디렉터에게.
