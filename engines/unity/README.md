# Unity AI Starter (Unity 전용 부분 · 예전 README)

> 이 문서는 예전 Unity 전용 README입니다. 경로가 `engines/unity/` 아래로 옮겨졌고 일부 옛 경로(`docs/SETUP_AGENT.md`, `scripts/`, `skills/`)는 `engines/unity/SETUP.md`, `engines/unity/scripts/`, `engines/unity/skills/`로 읽으세요. 공통 시작은 루트의 `README.md`와 `START_HERE.md`.

## 자동 시작

파일을 프로젝트 루트에 복사하고 AI 도구(Cursor, Claude Code, Codex, Gemini CLI, Copilot)로 프로젝트를 열기만 하면 돼요. 각 도구가 자동으로 읽는 파일(`AGENTS.md`, `CLAUDE.md`, `.cursor/rules/000-bootstrap.mdc`, `GEMINI.md`, `.github/copilot-instructions.md`)이 모두 `START_HERE.md`를 가리켜서, 첫 세션에 `.ai/setup-done`이 없으면 AI가 알아서 세팅과 테스트까지 하고 시작해요. 세팅을 다시 하고 싶으면 `.ai/setup-done`을 지우세요.


소규모 인디/캐주얼 Unity 프로젝트용 시작 키트입니다. Cursor, Claude Code, Codex 같은 코딩 에이전트가 **프로젝트 루트에 이 파일들을 복사한 뒤**, 규칙을 읽고, 도구를 설치하고, 코드를 짠 다음 **사람이 코드를 리뷰하지 않아도** 컴파일·테스트로 스스로 확인할 수 있게 합니다.

이 폴더의 내용을 Unity 프로젝트 루트(`Assets/`, `ProjectSettings/`가 있는 곳)에 합치면 됩니다.

검증 기준일: **2026-12-04 19:00경 (Asia/Seoul, KST)**. 아래 저장소는 GitHub API로 존재·스타·최근 푸시를 확인했습니다. 명령어와 패키지 URL은 해당 저장소 README 또는 공식 문서에서 가져왔습니다.

## 5단계 로드맵

1. **규칙 문서** — 루트의 `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/`를 에이전트가 매번 읽게 합니다. C# 컨벤션, 금지 패턴, 그리고 **테스트가 초록색이 되기 전에는 완료라고 말하지 않는** 검증 루프가 들어 있습니다.
2. **인덱싱** — `scripts/index-assets.py`로 `Assets/**/*.meta` GUID와 씬/프리팹/에셋 YAML 참조를 `docs/asset-index.json`에 만듭니다. 에디터가 열려 있으면 MCP로 씬을 읽는 편이 더 정확합니다.
3. **스킬** — 공식 Unity 스킬을 설치하고, 이 키트의 `skills/`(기능 추가, 버그 수정 루프, 플레이 QA)를 반복 작업에 씁니다.
4. **테스트 / CI** — 로컬은 `scripts/run-tests.sh`(또는 `.ps1`)로 EditMode·PlayMode를 돌립니다. GitHub에는 `.github/workflows/unity-tests.yml`(`game-ci/unity-test-runner@v4`)을 씁니다.
5. **QA 에이전트** — MCP로 플레이 모드와 스크린샷을 확인하고, 실패는 PlayMode 테스트로 고정합니다. 독립적인 대형 플레이테스트 에이전트 저장소는 아직 성숙하지 않았습니다.

권장 시작 조합: 이 키트의 규칙 문서 + [CoplayDev/unity-mcp](https://github.com/CoplayDev/unity-mcp) 또는 [IvanMurzak/Unity-MCP](https://github.com/IvanMurzak/Unity-MCP) + [Unity-Technologies/skills](https://github.com/Unity-Technologies/skills) + `game-ci/unity-test-runner@v4`. 자세한 설치는 에이전트용 `docs/SETUP_AGENT.md`를 따르세요.

## 스킬 (에이전트가 작업을 고를 때)

벤더된 공개 스킬과 이 키트의 로컬 스킬 목록은 [`skills/INDEX.md`](skills/INDEX.md)에 있습니다. 에이전트는 작업 전에 이 목록을 보고 맞는 스킬을 읽어야 합니다. 유니티 공식 스킬은 Companion License라 복사하지 않았고, `docs/SETUP_AGENT.md`대로 설치합니다.

## 사람이 할 일 (설치)

1. 이 zip을 풀고, **안의 파일/폴더를 Unity 프로젝트 루트에 복사**합니다. 이미 `.github/`나 `Assets/Tests/`가 있으면 덮어쓰기 전에 비교하세요.
2. Unity를 열어 `Assets/Tests` 템플릿이 임포트되는지 확인하고, 콘솔 에러가 없으면 샘플 테스트를 한 번 실행해 보세요.
3. 코딩 에이전트에게 이렇게 말하세요.

> `docs/SETUP_AGENT.md`를 읽고 MCP와 Unity 스킬을 설치한 뒤, `AGENTS.md`의 검증 루프를 항상 따라. 코드 리뷰를 나한테 맡기지 말고 테스트가 통과할 때까지 직접 고쳐.

4. CI를 쓰려면 GitHub 저장소 Secrets에 Unity 라이선스 값을 넣으세요. 방법은 워크플로 파일과 [GameCI Activation](https://game.ci/docs/github/activation)을 보세요.
5. `UNITY_EDITOR`(또는 `UNITY_PATH`) 환경 변수에 에디터 실행 파일 경로를 넣거나, Unity Hub 기본 경로에 프로젝트와 같은 버전이 설치되어 있으면 로컬 테스트 스크립트가 찾습니다.

에이전트(Cursor / Claude Code / Codex)는 루트의 `AGENTS.md`를 읽습니다. Claude Code는 `CLAUDE.md`가 `AGENTS.md`를 가리킵니다.

## 검증된 저장소

스타 수와 마지막 푸시는 2026-12-04 19:00경(KST) GitHub API 기준입니다.

### MCP (에디터를 에이전트가 조작)

| 저장소 | 스타 | 마지막 푸시 (KST) | 이 키트에서의 역할 |
| --- | --- | --- | --- |
| [CoplayDev/unity-mcp](https://github.com/CoplayDev/unity-mcp) | 16,408 | 2026-11-18 00:17 | 가장 많이 쓰이는 Unity MCP. 씬·에셋·스크립트·테스트. 기본 추천. `justinpbarnett/unity-mcp`는 여기로 리다이렉트됩니다. |
| [IvanMurzak/Unity-MCP](https://github.com/IvanMurzak/Unity-MCP) | 4,782 | 2026-12-03 09:59 | MCP + CLI + 스킬 생성, 씬 조회(RQL), 테스트·스크린샷. 도구를 한 패키지로 쓰고 싶을 때. |
| [CoderGamester/mcp-unity](https://github.com/CoderGamester/mcp-unity) | 2,022 | 2026-10-11 21:20 | Node 기반 대안. 테스트/플레이 모드 제어가 있음. 업데이트는 두 달 전이라 1순위는 아님. |

### 규칙 / 공식 스킬

| 저장소 | 스타 | 마지막 푸시 (KST) | 이 키트에서의 역할 |
| --- | --- | --- | --- |
| [Unity-Technologies/skills](https://github.com/Unity-Technologies/skills) | 1,356 | 2026-12-04 07:49 | 공식 스킬. `npx skills add Unity-Technologies/skills` |
| [Unity-Technologies/unity-agent-plugin](https://github.com/Unity-Technologies/unity-agent-plugin) | 700 | 2026-12-04 07:18 | 같은 스킬을 Claude Code 등 플러그인으로 설치. Play Mode 검증 문서 포함. |
| [scoyoc5/unity-ai-agent-rules](https://github.com/scoyoc5/unity-ai-agent-rules) | 6 | 2026-11-20 05:28 | MIT. 이 키트의 C# 가드레일(using 유지, 가짜 API 금지, 버전별 API)을 이 저장소에서 각색했습니다. 스타는 작지만 최근에 유지됩니다. |

### 테스트 / CI / QA

| 저장소 | 스타 | 마지막 푸시 (KST) | 이 키트에서의 역할 |
| --- | --- | --- | --- |
| [game-ci/unity-test-runner](https://github.com/game-ci/unity-test-runner) | 272 | 2026-11-28 11:25 | GitHub Actions에서 UTF 테스트 실행. 공식 문서는 `@v4`를 사용합니다. `@v4`는 확인 당시 `v4.4.0`과 같은 커밋입니다. |
| [game-ci/unity-builder](https://github.com/game-ci/unity-builder) | 1,118 | 2026-11-28 11:46 | 플랫폼 빌드가 필요할 때 같이 쓰면 됩니다. 이 키트 워크플로에는 아직 넣지 않았습니다. |
| [FunplayAI/funplay-unity-mcp](https://github.com/FunplayAI/funplay-unity-mcp) | 340 | 2026-12-03 20:22 | 플레이 모드, 입력 시뮬레이션, 스크린샷. QA 단계를 더 키울 때. 기본 설치 대상은 아닙니다. |

### GUID 인덱싱

이 분야는 아직 스타가 적은 초기 도구뿐입니다. 에디터가 열려 있으면 MCP로 씬/프리팹을 읽는 것을 우선하세요.

| 저장소 | 스타 | 마지막 푸시 (KST) | 이 키트에서의 역할 |
| --- | --- | --- | --- |
| [JVinceW/uasset-reference-memory-mcp](https://github.com/JVinceW/uasset-reference-memory-mcp) | 5 | 2026-08-24 18:45 | `.meta` GUID SQLite/MCP 그래프. 더 정밀한 인덱스가 필요할 때 참고. 이 키트는 가벼운 `scripts/index-assets.py`를 포함합니다. |

제외한 것: 아카이브/deprecated MCP, 2023년 이후 방치된 `game-ci/unity-actions`, 스타 0~2짜리 해커톤성 플레이테스트 에이전트.

## 폴더 구조

```
AGENTS.md                          모든 에이전트용 규칙 (검증 루프 포함)
CLAUDE.md                          AGENTS.md를 가리키는 포인터
.cursor/rules/*.mdc                Cursor 규칙
docs/SETUP_AGENT.md                에이전트용 설치 절차 (공식 명령)
docs/VERIFY.md                     로컬 컴파일·테스트 검증 방법
docs/PROJECT.md                    프로젝트 규칙 초안 (채워 쓰세요)
docs/licenses/scoyoc5-LICENSE.txt  각색 원본의 MIT 라이선스
scripts/run-tests.sh|.ps1          EditMode/PlayMode 배치 테스트
scripts/parse-test-results.py      NUnit XML 요약, 실패 시 종료 코드
scripts/build.sh                   배치 플레이어 빌드
scripts/index-assets.py            GUID → 경로 + YAML 참조 인덱스
.github/workflows/unity-tests.yml  game-ci 테스트 CI
Assets/Tests/                      EditMode/PlayMode 샘플 테스트
skills/                            반복 작업 절차
```

## 라이선스와 출처

키트에서 새로 작성한 파일은 MIT로 사용할 수 있습니다. C# 가드레일의 상당 부분은 [scoyoc5/unity-ai-agent-rules](https://github.com/scoyoc5/unity-ai-agent-rules) (MIT, Copyright (c) 2026 John V)를 각색했습니다. 원본 라이선스 전문은 `docs/licenses/scoyoc5-LICENSE.txt`에 있습니다. 유니티, Coplay, IvanMurzak, GameCI 등은 각 저장소의 라이선스를 따릅니다. 이 키트는 Unity Technologies와 무관합니다.
