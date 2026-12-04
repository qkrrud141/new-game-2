# SETUP_AGENT.md — first-time setup for any engine

Read this when `.ai/setup-done` is missing (see `START_HERE.md`). Use **only** the commands in this kit's setup files; they were copied from the upstream READMEs/docs and checked on 2026-12-04 (Asia/Seoul). Do not invent URLs or package names. If a command fails, report it as unverified and stop guessing.

## 1. Detect

```bash
python3 scripts/detect-engine.py
```

## 2. Per-engine setup

| Detected | Do this |
|---|---|
| `unity` | Follow `engines/unity/SETUP.md` fully (test assemblies, one Unity MCP, optional official Unity skills, CI template). |
| `godot` | Find the Godot binary (`$GODOT_BIN` or ask the user). Run the `godot-verify` gate once (see `engines/godot/RULES.md`). Optional editor control: see "Optional tools" below. |
| `unreal` | Find the engine root (`$UE_ROOT` or ask). Build once with the `unreal-compile-loop` skill. Optional editor control: see "Optional tools". |
| `web-game` / `node` | Install dependencies with the lockfile's package manager (`npm ci` / `pnpm i --frozen-lockfile` / `yarn --frozen-lockfile`). Run `npm run build` and `npm test` once. |
| other / `general` | Read the README, find the build and test commands, run them once. |

## 3. New project (nothing detected, folder empty)

Ask the user one short Korean question: which engine/stack and what kind of game or app. Then create the project with the engine's own tool or `npm create` / the relevant official template, and re-run `scripts/detect-engine.py`. Use the matching skill from `skills/INDEX.md` (for example `unity-new-project`, `godot-new-project`, `unreal-project`, or a `game-common` prototyping skill).

## 4. CI (optional, ask the user first)

Unity: copy `engines/unity/ci/unity-tests.yml` to `.github/workflows/` (needs Unity license secrets, see `engines/unity/SETUP.md` section 4). Other stacks: add a workflow that runs the same build and test commands you wrote in `docs/PROJECT.md`; use `skills/vendor/general/wshobson-agents/github-actions-templates` as a starting point.

## 5. Optional tools (not vendored; need the user's OK)

These are public projects that go beyond skill files (editor add-ons / MCP servers). Install only what the user wants. Commands are from the upstream READMEs.

- **Godot editor control — hi-godot/godot-ai** (MIT, 3,869★ on 2026-12-04): needs Godot 4.7+ and `uv` (`curl -LsSf https://astral.sh/uv/install.sh | sh`, Windows: `irm https://astral.sh/uv/install.ps1 | iex`). Install the add-on from Godot's AssetLib tab or a GitHub release into `addons/godot_ai/`, enable it in Project → Project Settings → Plugins → Godot AI, then press **Configure** in the Godot AI dock for your agent client. Never extract a new version over an existing `addons/godot_ai/`; use the dock's Update button.
- **Unreal editor control — Epic's `unreal-engine-skills-for-claude-code-plugin`** (MIT, 2,067★): in Claude Code run `/plugin install unreal-engine-skills-for-claude-code@claude-plugins-official` (if the marketplace is missing: `/plugin marketplace add anthropics/claude-plugins-official`). Needs the Unreal editor with the **ModelContextProtocol** and **AllToolsets** plugins enabled and the MCP server started (`ModelContextProtocol.StartServer`). The `unreal-mcp` skill is already vendored under `skills/vendor/unreal/`.
- **Unity MCP / official Unity skills**: see `engines/unity/SETUP.md` (sections 2–3 and 6).
- **Full upstream packs** (if you want live updates instead of the vendored copies): `npx skills add gamedev-skills/awesome-gamedev-agent-skills`, `claude plugin marketplace add tipoLi5890/game-studio` then `claude plugin install unity-dev@game-studio` (also `godot-dev`, `unreal-dev`, `game-assets`), `npx skills add scenario-labs/skills` (Unity expert family, see `engines/unity/SETUP.md` §6).

## 6. Finish

Run the verify loop once (engine RULES), then write `.ai/setup-done` as described in `START_HERE.md`.
