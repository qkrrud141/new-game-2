# Soul Stakes — 마왕성의 도박사

칼 대신 칩을 들고 마왕성 20층을 오르는 도박 로그라이크입니다. 기획서: [docs/GDD.md](docs/GDD.md)

지금 들어 있는 것 (프로토타입, 마일스톤 1): 마왕성 1층. 2D로 돌아다니다가 테이블에 앉으면 3D로 넘어가 몬스터와 3장 포커를 칩니다. 상대는 둘입니다. 고블린 계산원(계산꾼)과 쥐 허풍쟁이(허세꾼)이고, 둘 다 이기면 계단이 열립니다.

## 실행하기

1. [Godot 4.7](https://godotengine.org/download)을 설치합니다 (표준 버전, .NET 아님).
2. Godot에서 이 폴더의 `project.godot`를 열고 F5를 누릅니다.

조작: WASD·방향키 또는 화면 탭으로 이동, 테이블을 탭하거나 다가가서 E로 앉기. 테이블에서는 폴드, 체크/콜, 레이즈, 올인 버튼을 누릅니다.

## 폰·브라우저 버전 만들기

Godot 웹 내보내기 템플릿(4.7.2)을 설치한 뒤 `GODOT=godot tools/build_web.sh`를 실행하면 `build/web-publish/`에 올릴 파일이 생깁니다. 폰은 가로로 돌려서 하세요.

## 테스트

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd   # 규칙 테스트, 실패하면 종료 코드 1
godot --headless --path . --script res://tests/smoke_play.gd    # 2D → 3D → 여러 판 → 2D 자동 플레이
```

---

# ai-dev-starter (이 저장소에 함께 들어 있는 AI 개발 킷)

어떤 AI 코딩 도구든 이 폴더를 열면 바로 일을 시작할 수 있게 만든 시작 키트입니다. 게임(Unity, Godot, Unreal, 웹게임)과 일반 소프트웨어 모두 쓸 수 있습니다.

## 사용법 (사람이 할 일)

1. 이 폴더의 **안쪽 파일과 폴더를 프로젝트 루트에 복사**합니다. (프로젝트가 아직 없으면 빈 폴더에 복사해도 됩니다.) 이미 `AGENTS.md`, `.github/`, `.cursor/`가 있으면 덮어쓰기 전에 비교하세요.
2. Cursor, Claude Code, Codex, Gemini CLI, Copilot 중 아무거나로 그 폴더를 엽니다.
3. 첫 세션에 AI가 `START_HERE.md`를 읽고 알아서 진행합니다: 엔진을 찾고(`scripts/detect-engine.py`), 맞는 규칙만 읽고, 빌드와 테스트가 되는지 확인한 뒤 `.ai/setup-done`을 만듭니다. 다시 세팅하려면 `.ai/setup-done`을 지우세요.
4. 그다음부터는 하고 싶은 일을 한국어로 말하면 됩니다. AI는 만든 것을 직접 실행해 확인한 뒤에 "끝났다"고 말하도록 되어 있습니다.

## 들어 있는 것

| 위치 | 내용 |
|---|---|
| `AGENTS.md` | 모든 도구가 읽는 공통 규칙, 엔진 찾는 방법, 스킬 고르는 순서, 스스로 확인하는 순서 |
| `START_HERE.md` | 첫 세션 시작 순서 |
| `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursor/rules/` | 각 도구가 `AGENTS.md`로 오게 하는 짧은 안내. Unity 규칙은 Unity 파일을 열었을 때만 켜집니다 |
| `engines/unity`, `godot`, `unreal`, `web`, `general` | 엔진별 규칙(`RULES.md`). Unity는 설치 안내, 테스트 스크립트, CI 틀도 있습니다 |
| `skills/INDEX.md` | 공개 저장소에서 가져온 스킬 1,002개의 찾아보기. 그룹: 범용 / 게임 공통 / Unity / Godot / Unreal / 웹게임. 11개 게임 기능별 표 포함 |
| `skills/vendor/` | 가져온 스킬 본문. 묶음마다 `LICENSE`와 `SOURCE.md`(출처, 커밋) |
| `docs/SETUP_AGENT.md`, `docs/PROJECT.md`, `docs/VERIFY.md` | 첫 설정 순서, 프로젝트 정보 칸, 확인 방법 모음 |
| `scripts/detect-engine.py` | 프로젝트 파일을 보고 엔진을 알려주는 스크립트 (Python 3만 있으면 됨) |

## 알아둘 점

- 가져온 스킬은 모두 허용형 라이선스(MIT, Apache-2.0 등)만 골랐습니다. LGPL, 라이선스 없음, CC-BY-SA는 뺐고 이유는 `skills/INDEX.md` 맨 아래에 있습니다.
- 가져온 스킬은 남이 쓴 글입니다. 안에 있는 스크립트는 필요할 때만 실행하세요.
- 정직한 한계: Unity 에디터와 Godot/Unreal 엔진은 이 킷을 만들 때 실행해보지 못했습니다. 엔진 감지 스크립트만 가짜 프로젝트 폴더로 시험했습니다. 가져온 스킬 대부분은 실제로 돌려보지 않았습니다.
- 스킬 목록의 별 수와 마지막 갱신 시각은 각 `SOURCE.md`에 2026-12-04 기준(한국 시간)으로 적혀 있습니다.
