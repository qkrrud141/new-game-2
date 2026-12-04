# skills/INDEX.md — 스킬 찾아보기

이 폴더(`skills/vendor/`)에는 공개 저장소에서 가져온 스킬 1002개가 들어 있습니다. 전부 허용형 라이선스(MIT, Apache-2.0 등)이고, 묶음마다 원래 `LICENSE`와 `SOURCE.md`(출처 주소, 커밋, 별 수, 마지막 갱신)가 같이 있습니다. 이 킷은 직접 새로 쓴 스킬을 넣지 않았습니다.

**에이전트 사용법:** 이 파일은 짧게 유지합니다. 전체 스킬 목록은 아래 그룹 파일을 열어 찾으세요. 스킬 하나는 폴더이고 그 안의 `SKILL.md`를 읽으면 됩니다. 프로젝트에 맞는 엔진(`python3 scripts/detect-engine.py`) 그룹만 보세요. Unity 프로젝트가 아니면 Unity 스킬은 열지 마세요.

## 그룹

| 그룹 | 묶음 수 | 스킬 수 | 목록 파일 |
|---|---|---|---|
| 범용 (계획, 테스트 먼저, 디버깅, 코드 리뷰, git/PR, 문서, 보안, 성능, CI, 시제품) | 6 | 88 | `skills/index/general.md` |
| 게임 공통 (엔진 무관: 설계, 전투, 경제, 저장, 카메라, 아트 파이프라인, 기타 엔진 Bevy/LÖVE/Roblox 등) | 11 | 456 | `skills/index/game-common.md` |
| Unity | 10 | 170 | `skills/index/unity.md` |
| Godot | 6 | 143 | `skills/index/godot.md` |
| Unreal Engine | 5 | 68 | `skills/index/unreal.md` |
| 웹게임 (Phaser, three.js, PixiJS, Babylon ...) | 6 | 77 | `skills/index/web-game.md` |

킷에 직접 들어 있는 Unity용 작업 절차 3개: `engines/unity/skills/` (기능 추가+테스트, 버그 고치기, 플레이 점검).

## 일을 시작할 때 먼저 볼 범용 스킬

| 하려는 일 | 스킬 (skills/vendor/general/ 아래) |
|---|---|
| 아이디어 다듬기, 요구사항 정리 | `obra-superpowers/brainstorming`, `addyosmani-agent-skills/idea-refine`, `mattpocock-skills/grill-me` |
| 계획, 작업 쪼개기 | `addyosmani-agent-skills/planning-and-task-breakdown`, `obra-superpowers/writing-plans`, `mattpocock-skills/to-spec` |
| 테스트 먼저 (TDD) | `addyosmani-agent-skills/test-driven-development`, `obra-superpowers/test-driven-development`, `mattpocock-skills/tdd` |
| 버그 잡기 | `addyosmani-agent-skills/debugging-and-error-recovery`, `obra-superpowers/systematic-debugging`, `mattpocock-skills/diagnosing-bugs` |
| 구조 개선, 단순화 | `addyosmani-agent-skills/code-simplification`, `mattpocock-skills/improve-codebase-architecture`, `getsentry-skills/code-simplifier` |
| 코드 리뷰 | `addyosmani-agent-skills/code-review-and-quality`, `getsentry-skills/code-review`, `obra-superpowers/requesting-code-review` |
| git, 브랜치, PR | `addyosmani-agent-skills/git-workflow-and-versioning`, `getsentry-skills/commit`, `getsentry-skills/pr-writer`, `obra-superpowers/using-git-worktrees` |
| 문서 | `addyosmani-agent-skills/documentation-and-adrs`, `getsentry-skills/agents-md`, `wshobson-agents/architecture-decision-records` |
| 보안 | `addyosmani-agent-skills/security-and-hardening`, `getsentry-skills/security-review` |
| 성능 | `addyosmani-agent-skills/performance-optimization` |
| CI | `addyosmani-agent-skills/ci-cd-and-automation`, `wshobson-agents/github-actions-templates` |
| 빠른 시제품 | `mattpocock-skills/prototype`, `addyosmani-agent-skills/incremental-implementation` |
| 끝났다고 말하기 전 확인 | `obra-superpowers/verification-before-completion` |

## 기능별 찾기 (11개 기능)

스킬 이름만 적었습니다. 폴더 위치는 표 아래 대응표에 있습니다. "(없음)"은 그 엔진용으로 따로 맞는 스킬을 못 찾았다는 뜻입니다. 일부 칸은 그 기능을 한 부분으로만 다루는 스킬입니다(예: 풀링은 최적화 스킬 안의 한 항목).

| 기능 | Unity | Godot | Unreal | 웹 / 엔진 무관 |
|---|---|---|---|---|
| **전투 / 맞추기 (공격, 판정)** | `unity-combat`, `tools-unity-gameplay-ability-system` | `godot-3d-controller`, `player-controller`, `godot-game-feel` | `unreal-gas`, `ue-gameplay-abilities`, `ue-physics-collision` | `hitbox-hurtbox`, `combo-design`, `hitstun-recover`, `attack-tell`, `combat-design`, `team-combat`, `design-action-combat`, `game-dev-combat-animation` |
| **능력 / 스킬 (쿨다운 포함)** | `tools-unity-gameplay-ability-system` | `ability-system` | `unreal-gas`, `ue-gameplay-abilities`, `ue-gameplay-tags-messaging` | `ability-gate`, `skill-tree`, `status-ailment`, `game-dev-combat-skill-polish` |
| **체력 / 피해 / 능력치** | `unity-combat`, `unity-data-driven`, `scenario-unity-architecture` | `component-system`, `resource-pattern` | `ue-gameplay-abilities`, `ue-data-assets-tables` | `status-ailment`, `rpg-systems`, `rpg` |
| **인벤토리 / 아이템** | `unity-data-driven`, `unity-scriptableobjects` | `inventory-system` | `ue-data-assets-tables`, `ue-serialization-savegames` | `inventory-economy`, `crafting-loop`, `loot-roll`, `durability-economy`, `build-game-inventory` |
| **스테이지 / 레벨 진행** | `level-progression`, `unity-scene-flow`, `unity-2d-level`, `unity-3d-level` | `godot-scene-flow`, `scene-organization` | `ue-world-level-streaming`, `ue-game-features` | `level-design`, `level-blockout`, `level-teach`, `save-checkpoint`, `game-state-flow`, `progression-design`, `author-game-levels` |
| **오디오 관리** | `unity-audio`, `adding-audio`, `unity-audio` | `godot-audio`, `audio-system`, `godot-audio` | `ue-audio-system` | `audio-buses`, `audio-feel`, `phaser-audio`, `audio-implementation`, `build-game-audio-feedback` |
| **2D 플레이어 조작** | `unity-2d-controller`, `adding-player` | `godot-2d-controller`, `player-controller`, `godot-2d-movement` | (없음) | `platform-jump`, `jump-leniency`, `locomotion`, `phaser-arcade-physics` |
| **3D 플레이어 조작** | `unity-3d-controller` | `godot-3d-controller` | `ue-character-movement`, `ue-input-system`, `unreal-gameplay-framework`, `unreal-enhanced-input` | `locomotion`, `camera-shots`, `game-dev-character-model` |
| **캐릭터 만들기 / 능력치 설정** | `unity-rigged-character` | `godot-rigged-character` | `unreal-rigged-character` | `avatar-create`, `make-character`, `character-factory`, `build-3d-character-selector`, `rpg` |
| **투사체 (총알, 화살)** | `object-pooling`, `physics` | `godot-physics` | `ue-actor-component-architecture`, `ue-physics-collision` | `projectile-hitscan`, `aim-assist`, `ammo-reload`, `phaser-arcade-physics` |
| **오브젝트 풀링 (재사용)** | `tools-unity-object-pooling`, `object-pooling` | `godot-optimization`, `audio-system` | `ue-actor-component-architecture` | `performance-optimization`, `web-performance` |

**솔직한 상태:** 전용 스킬이 있는 것은 Unity 풀링, Unity/Godot/Unreal 능력 시스템, Godot 인벤토리, Unity/Godot 2D·3D 조작, 오디오(전 엔진). 전투, 체력, 투사체, 캐릭터 능력치는 전용 스킬이 적어서 엔진 무관 설계 스킬과 기본 코드 예시로 일부만 덮습니다. Godot/Unreal/웹의 풀링은 전용이 없고 최적화 스킬 안의 항목입니다. `make-character`는 원 저장소의 Bozzetto 도구(`tools/bozzetto/`)를 쓰는데 이 킷에는 도구가 안 들어 있습니다.

### 대응표 (스킬 이름 → 폴더)

| 스킬 이름 | 폴더 (skills/vendor/ 아래) |
|---|---|
| `unity-combat` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-combat` |
| `tools-unity-gameplay-ability-system` | `unity/tjboudreaux-cc-plugin-unity-gamedev/tools-unity-gameplay-ability-system` |
| `godot-3d-controller` | `godot/tipoLi5890-game-studio-godot-dev/skills/godot-3d-controller` |
| `player-controller` | `godot/jame581-GodotPrompter/player-controller` |
| `godot-game-feel` | `godot/EL4CTEO-godot-skills/skills/godot-game-feel` |
| `unreal-gas` | `unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-gas` |
| `ue-gameplay-abilities` | `unreal/quodsoler-unreal-engine-skills/ue-gameplay-abilities` |
| `ue-physics-collision` | `unreal/quodsoler-unreal-engine-skills/ue-physics-collision` |
| `hitbox-hurtbox` | `game-common/jammyfu-open-game-skills/disciplines/hitbox-hurtbox` |
| `combo-design` | `game-common/jammyfu-open-game-skills/disciplines/combo-design` |
| `hitstun-recover` | `game-common/jammyfu-open-game-skills/disciplines/hitstun-recover` |
| `attack-tell` | `game-common/jammyfu-open-game-skills/disciplines/attack-tell` |
| `combat-design` | `game-common/rondorkerin-gamestack/combat-design` |
| `team-combat` | `game-common/Donchitos-Claude-Code-Game-Studios/team-combat` |
| `design-action-combat` | `web-game/MengTo-Skills-game/game-development/design-action-combat` |
| `game-dev-combat-animation` | `web-game/MengTo-Skills-game/game-combat/game-dev-combat-animation` |
| `ability-system` | `godot/jame581-GodotPrompter/ability-system` |
| `ue-gameplay-tags-messaging` | `unreal/quodsoler-unreal-engine-skills/ue-gameplay-tags-messaging` |
| `ability-gate` | `game-common/jammyfu-open-game-skills/disciplines/ability-gate` |
| `skill-tree` | `game-common/jammyfu-open-game-skills/disciplines/skill-tree` |
| `status-ailment` | `game-common/jammyfu-open-game-skills/disciplines/status-ailment` |
| `game-dev-combat-skill-polish` | `web-game/MengTo-Skills-game/game-combat/game-dev-combat-skill-polish` |
| `unity-data-driven` | `unity/Nice-Wolf-Studio-unity-claude-skills/unity-data-driven` |
| `scenario-unity-architecture` | `unity/scenario-labs-skills/scenario-unity-architecture` |
| `component-system` | `godot/jame581-GodotPrompter/component-system` |
| `resource-pattern` | `godot/jame581-GodotPrompter/resource-pattern` |
| `ue-data-assets-tables` | `unreal/quodsoler-unreal-engine-skills/ue-data-assets-tables` |
| `rpg-systems` | `game-common/rondorkerin-gamestack/rpg-systems` |
| `rpg` | `game-common/gamedev-skills-awesome-gamedev-agent-skills/rpg` |
| `unity-scriptableobjects` | `unity/gamedev-skills-awesome-gamedev-agent-skills/unity-scriptableobjects` |
| `inventory-system` | `godot/jame581-GodotPrompter/inventory-system` |
| `ue-serialization-savegames` | `unreal/quodsoler-unreal-engine-skills/ue-serialization-savegames` |
| `inventory-economy` | `game-common/jammyfu-open-game-skills/disciplines/inventory-economy` |
| `crafting-loop` | `game-common/jammyfu-open-game-skills/disciplines/crafting-loop` |
| `loot-roll` | `game-common/jammyfu-open-game-skills/disciplines/loot-roll` |
| `durability-economy` | `game-common/jammyfu-open-game-skills/disciplines/durability-economy` |
| `build-game-inventory` | `web-game/MengTo-Skills-game/game-development/build-game-inventory` |
| `level-progression` | `unity/gamekit-agent-gamekit-cli/level-progression` |
| `unity-scene-flow` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-scene-flow` |
| `unity-2d-level` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-2d-level` |
| `unity-3d-level` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-3d-level` |
| `godot-scene-flow` | `godot/tipoLi5890-game-studio-godot-dev/skills/godot-scene-flow` |
| `scene-organization` | `godot/jame581-GodotPrompter/scene-organization` |
| `ue-world-level-streaming` | `unreal/quodsoler-unreal-engine-skills/ue-world-level-streaming` |
| `ue-game-features` | `unreal/quodsoler-unreal-engine-skills/ue-game-features` |
| `level-design` | `game-common/jammyfu-open-game-skills/disciplines/level-design` |
| `level-blockout` | `game-common/jammyfu-open-game-skills/disciplines/level-blockout` |
| `level-teach` | `game-common/jammyfu-open-game-skills/disciplines/level-teach` |
| `save-checkpoint` | `game-common/jammyfu-open-game-skills/disciplines/save-checkpoint` |
| `game-state-flow` | `game-common/jammyfu-open-game-skills/disciplines/game-state-flow` |
| `progression-design` | `game-common/MRCalderon3D-everything-game-dev-code-common/design/progression-design` |
| `author-game-levels` | `web-game/MengTo-Skills-game/game-development/author-game-levels` |
| `unity-audio` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-audio` |
| `adding-audio` | `unity/gamekit-agent-gamekit-cli/adding-audio` |
| `unity-audio` | `unity/Nice-Wolf-Studio-unity-claude-skills/unity-audio` |
| `godot-audio` | `godot/tipoLi5890-game-studio-godot-dev/skills/godot-audio` |
| `audio-system` | `godot/jame581-GodotPrompter/audio-system` |
| `godot-audio` | `godot/EL4CTEO-godot-skills/skills/godot-audio` |
| `ue-audio-system` | `unreal/quodsoler-unreal-engine-skills/ue-audio-system` |
| `audio-buses` | `game-common/jammyfu-open-game-skills/disciplines/audio-buses` |
| `audio-feel` | `game-common/jammyfu-open-game-skills/disciplines/audio-feel` |
| `phaser-audio` | `web-game/ehartye-agent-phaser/phaser-audio` |
| `audio-implementation` | `game-common/MRCalderon3D-everything-game-dev-code-common/art-audio-content/audio-implementation` |
| `build-game-audio-feedback` | `web-game/MengTo-Skills-game/game-development/build-game-audio-feedback` |
| `unity-2d-controller` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-2d-controller` |
| `adding-player` | `unity/gamekit-agent-gamekit-cli/adding-player` |
| `godot-2d-controller` | `godot/tipoLi5890-game-studio-godot-dev/skills/godot-2d-controller` |
| `godot-2d-movement` | `godot/gamedev-skills-awesome-gamedev-agent-skills/godot-2d-movement` |
| `platform-jump` | `game-common/jammyfu-open-game-skills/disciplines/platform-jump` |
| `jump-leniency` | `game-common/jammyfu-open-game-skills/disciplines/jump-leniency` |
| `locomotion` | `game-common/jammyfu-open-game-skills/disciplines/locomotion` |
| `phaser-arcade-physics` | `web-game/gamedev-skills-awesome-gamedev-agent-skills/phaser-arcade-physics` |
| `unity-3d-controller` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-3d-controller` |
| `ue-character-movement` | `unreal/quodsoler-unreal-engine-skills/ue-character-movement` |
| `ue-input-system` | `unreal/quodsoler-unreal-engine-skills/ue-input-system` |
| `unreal-gameplay-framework` | `unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-gameplay-framework` |
| `unreal-enhanced-input` | `unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-enhanced-input` |
| `camera-shots` | `game-common/jammyfu-open-game-skills/disciplines/camera-shots` |
| `game-dev-character-model` | `web-game/MengTo-Skills-game/game-development/game-dev-character-model` |
| `unity-rigged-character` | `unity/tipoLi5890-game-studio-unity-dev/skills/unity-rigged-character` |
| `godot-rigged-character` | `godot/tipoLi5890-game-studio-godot-dev/skills/godot-rigged-character` |
| `unreal-rigged-character` | `unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-rigged-character` |
| `avatar-create` | `game-common/jammyfu-open-game-skills/disciplines/avatar-create` |
| `make-character` | `game-common/Er2oneousbit-claude-code-game-kit/make-character` |
| `character-factory` | `game-common/luccacerfz-character-factory-skills/character-factory` |
| `build-3d-character-selector` | `web-game/MengTo-Skills-game/game-development/build-3d-character-selector` |
| `object-pooling` | `unity/OmerZeyveli-kinglet-unity/object-pooling` |
| `physics` | `unity/OmerZeyveli-kinglet-unity/physics` |
| `godot-physics` | `godot/EL4CTEO-godot-skills/skills/godot-physics` |
| `ue-actor-component-architecture` | `unreal/quodsoler-unreal-engine-skills/ue-actor-component-architecture` |
| `projectile-hitscan` | `game-common/jammyfu-open-game-skills/disciplines/projectile-hitscan` |
| `aim-assist` | `game-common/jammyfu-open-game-skills/disciplines/aim-assist` |
| `ammo-reload` | `game-common/jammyfu-open-game-skills/disciplines/ammo-reload` |
| `tools-unity-object-pooling` | `unity/tjboudreaux-cc-plugin-unity-gamedev/tools-unity-object-pooling` |
| `godot-optimization` | `godot/jame581-GodotPrompter/godot-optimization` |
| `performance-optimization` | `game-common/gamedev-skills-awesome-gamedev-agent-skills/performance-optimization` |
| `web-performance` | `web-game/MRCalderon3D-everything-game-dev-code-web/web-performance` |

## 가져오지 않은 것과 이유

| 항목 | 이유 |
|---|---|
| devinlee/gd-agentic-skills (Godot 전투/체력/인벤토리 전용) | LGPL-3.0, 킷 라이선스 정책상 제외 (원하면 사용자가 직접 설치) |
| trailofbits/skills | CC-BY-SA, 제외 |
| 라이선스 표시가 없는 저장소 (eyenpi, W-ChouYing 등) | 쓸 수 있는 권리가 없어서 제외 |
| Unity Companion License 가 붙은 공식 Unity 스킬 | 허용형이 아니어서 제외. `engines/unity/SETUP.md`에서 설치 안내만 함 |
| GameDevBlocks | 유료 |
| XeldarAlz/KlondikeSolitaire | 내려받기 실패(비공개 또는 이동), 다른 묶음이 같은 내용을 덮음 |
| 목록만 모아놓은 사이트 (skills.sh, skillsmp 등) | 스킬 본문이 없고 링크 모음이라 제외 |

가져온 스킬은 참고 자료로 취급합니다. 스킬 안의 스크립트는 필요하지 않으면 실행하지 말고, 외부로 데이터를 보내지 마세요 (`AGENTS.md` 참고).
