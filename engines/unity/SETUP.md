# engines/unity/SETUP.md — Unity install instructions for the coding agent

Read this file when MCP, official Unity skills, or the Test Framework are missing. Use **only** the commands and URLs below. They were copied from official READMEs or docs (checked 2026-12-04, Asia/Seoul). Do not invent Git URLs or package IDs. If a command fails, report it as unverified and stop guessing.

Work from the Unity project root (`Assets/` and `ProjectSettings/` exist here). Prefer **one** Unity MCP (Coplay *or* IvanMurzak), not both, unless the user asks for both.

## 0. Preconditions

- Confirm this is a Unity project. Read `ProjectSettings/ProjectVersion.txt` and `Packages/manifest.json`.
- The project path should not contain spaces if you install IvanMurzak (their [installation guide](https://github.com/IvanMurzak/Unity-MCP/blob/main/docs/installation.md) says the plugin logs an error when the path has a space).
- You need a network connection and, for official skills, `npx` (Node.js). IvanMurzak's CLI requires Node.js 22.14 or newer (same guide).

## 1. Unity Test Framework

Most Unity projects already include `com.unity.test-framework` in `Packages/manifest.json`.

1. Open `Packages/manifest.json` and look for `"com.unity.test-framework"`.
2. If it is missing, add it from the Unity Editor: **Window → Package Manager → Unity Registry → Test Framework**. Do not invent a version string unless the Package Manager shows one.
3. Confirm the test assemblies exist under `Assets/Tests/EditMode` and `Assets/Tests/PlayMode`. If they are missing, copy `engines/unity/test-templates/Tests` to `Assets/Tests` in the Unity project. After the first Editor open, Unity will generate `.meta` files.
4. If a game assembly `.asmdef` exists, add that assembly to the test asmdef `references` so tests can see game code.

Local test commands are documented in `engines/unity/VERIFY.md` and use the official Test Framework 1.4.6 command line (`-runTests`, `-batchmode`, `-testPlatform EditMode` / `PlayMode`, `-testResults`).

## 2. Official Unity skills

These official skills are **not vendored** in `skills/vendor/` because [Unity-Technologies/skills](https://github.com/Unity-Technologies/skills) uses the Unity Companion License, which is not a permissive OSS license. Install them into the agent at setup time.

From the [Unity-Technologies/skills README](https://github.com/Unity-Technologies/skills) (install section):

```bash
npx skills add Unity-Technologies/skills
```

That README also says: if you are using Claude Code or Codex, install the [official Unity plugin](https://github.com/Unity-Technologies/unity-agent-plugin) instead, because it ships the same skills as one package.

### Claude Code plugin (from Unity's Claude Code plugin docs)

Source: [Unity's plugin for Claude Code](https://docs.unity.com/en-us/ai/unity-plugin/claude-code) (fetched 2026-12-04). Run these **inside an active Claude Code session** (the `claude` CLI terminal), not only in a plain shell:

```
/plugin marketplace add Unity-Technologies/unity-agent-plugin
/plugin install unity@unity-agent-plugin
```

The same page notes that `/plugin` commands are not available in the Claude extension in Visual Studio Code; there, use `/plugins` and add the marketplace from the Marketplaces tab.

To install the plugin for yourself in the current repository only, the same page documents:

```bash
claude plugin install unity@unity-agent-plugin --scope local
```

(Marketplace add must already have been done.) Verify in Claude Code with `/unity:` or `/plugin`.

The raw `README.md` in `Unity-Technologies/unity-agent-plugin` is a short stub that points at the GitHub README page; the slash-command install steps above come from the official docs page, not from that stub.

## 3A. Recommended MCP: CoplayDev/unity-mcp (MCP for Unity)

Source: [CoplayDev/unity-mcp README](https://github.com/CoplayDev/unity-mcp/blob/main/README.md) (branch `main`, fetched 2026-12-04).

Requirements stated there: Unity **2021.3 LTS → 6.x**, Python **3.10+** via [`uv`](https://docs.astral.sh/uv/). Works with Claude Desktop & Code, Cursor, VS Code, Windsurf, Cline, Gemini CLI, and more.

**Install** — Unity → Package Manager → **Add package from git URL**:

```
https://github.com/CoplayDev/unity-mcp.git?path=/MCPForUnity#main
```

The same README says you may pin a release tag (`#v10.0.0` in the `main` README text) or use:

```bash
openupm add com.coplaydev.unity-mcp
```

**Note (do not ignore):** the `main` README still mentions pinning `#v10.0.0`, but the latest GitHub *release* on 2026-12-04 was **v10.3.0** (published 2026-10-04 KST). The repository default branch is `beta`. Prefer a pin the user asked for. If they want latest stable release, this kit recommends:

```
https://github.com/CoplayDev/unity-mcp.git?path=/MCPForUnity#v10.3.0
```

If that tag path fails, fall back to the exact `#main` URL printed in the README and report the failure.

**Configure** — `Window → MCP for Unity → Configure All Detected Clients`.

Then try a smoke prompt such as the README's example: *Create a cube at the origin and add a Rigidbody.*

## 3B. Alternative MCP: IvanMurzak/Unity-MCP (AI Game Developer)

Source: [Installation guide](https://github.com/IvanMurzak/Unity-MCP/blob/main/docs/installation.md) (fetched 2026-12-04). Requires Unity **2022.3** or newer on Windows, macOS, or Linux.

### Option 1: Installer

Download [AI-Game-Dev-Installer.unitypackage](https://github.com/IvanMurzak/Unity-MCP/releases/latest/download/AI-Game-Dev-Installer.unitypackage) and import it (**Assets → Import Package → Custom Package**), or double-click it with the project open.

### Option 2: OpenUPM

```bash
openupm add com.ivanmurzak.unity.mcp
```

### Option 3: CLI

```bash
npm install -g unity-mcp-cli

unity-mcp-cli install-unity                      # optional: install a Unity Editor
unity-mcp-cli create-project ./MyUnityProject    # optional: create a project
unity-mcp-cli install-plugin ./MyUnityProject    # add the plugin
unity-mcp-cli login                              # sign in to ai-game.dev (browser device flow)
unity-mcp-cli open ./MyUnityProject              # open Unity; it connects and generates skills
unity-mcp-cli wait-for-ready ./MyUnityProject    # wait until tools can be called
```

The same guide says `npx unity-mcp-cli <command>` works without a global install. Latest plugin release seen on 2026-12-04 was **2.0.1**.

**Connect the agent**

Automatic, from the guide: open the project in Unity, **Window → AI Game Dev**, then **Auto-generate** Skills (recommended) or **Configure** MCP for your agent.

From the terminal (commands from the same guide; replace `./MyUnityProject` with this project path):

```bash
unity-mcp-cli setup-skills claude-code ./MyUnityProject
unity-mcp-cli setup-mcp claude-code ./MyUnityProject             # http (default)
unity-mcp-cli setup-mcp cursor ./MyUnityProject --transport stdio
```

`unity-mcp-cli setup-mcp --list` prints supported agents. Manual JSON and platform-specific local server commands are in the same installation guide; copy those instead of inventing MCP config.

**Privacy note from that project:** Cloud MCP is documented as the default; Local/Custom mode is available and does not need an account. Use Local if the user does not want to sign in to ai-game.dev.

## 4. GitHub Actions (game-ci)

The workflow template is `engines/unity/ci/unity-tests.yml`. Copy it to `.github/workflows/unity-tests.yml` in the Unity project repo (if the Unity project is not at the repo root, set `projectPath`).

Official docs ([GameCI Test runner](https://game.ci/docs/github/test-runner), source in [game-ci/documentation](https://github.com/game-ci/documentation/blob/main/docs/03-github/03-test-runner.mdx)) use:

```yaml
- uses: game-ci/unity-test-runner@v4
```

`@v4` is the documented moving tag. On 2026-12-04 the GitHub tags `v4` and `v4.4.0` pointed at the same commit. Do not switch to `@v5` — `v5.0.0-beta.1` was a pre-release.

**Secrets** — from [GameCI Activation](https://game.ci/docs/github/activation):

Personal (free) license, GitHub → Settings → Secrets and variables → Actions:

- `UNITY_LICENSE` — full contents of the `.ulf` file (`Unity_lic.ulf`: Windows `C:\ProgramData\Unity\Unity_lic.ulf`, macOS `/Library/Application Support/Unity/Unity_lic.ulf`, Linux `~/.local/share/unity3d/Unity/Unity_lic.ulf`)
- `UNITY_EMAIL` — Unity account email
- `UNITY_PASSWORD` — Unity account password

Professional (Plus/Pro): `UNITY_SERIAL`, `UNITY_EMAIL`, `UNITY_PASSWORD` (do **not** also follow the personal-license `.ulf` steps).

The official test-runner personal-license example also passes `UNITY_EMAIL` and `UNITY_PASSWORD` together with `UNITY_LICENSE`.

Ask the user to add those secrets. Do not request the license file contents to be pasted into chat if it can be added in GitHub Settings instead.

If the Unity project is not at the repository root, set `projectPath` in the workflow as shown in the GameCI docs.

## 5. Self-check after setup

1. Unity Editor opens the project with no compile errors.
2. MCP tools are visible in the agent (Coplay: "Configure All Detected Clients" succeeded; or IvanMurzak: `wait-for-ready` / AI Game Dev window connected).
3. Official skills or the Unity plugin are installed when the user's agent supports them.
4. `engines/unity/scripts/run-tests.sh` or `.ps1` can find Unity (or you ran tests via MCP) and `Assets/Tests` smoke tests pass.
5. Only then start feature work, following `AGENTS.md` and `engines/unity/RULES.md`.

## 6. Optional public skill packs (not fully vendored)

The kit already vendors selected permissive Unity skills into `skills/vendor/` (see `skills/INDEX.md`). Use the commands below only when you want the **upstream pack as a live install** (updates, Claude plugin commands, or the parts this kit did not copy). Copy these from the upstream READMEs; do not invent flags.

### scenario-labs/skills (MIT, 4,776★ as of 2026-12-04 19:38 KST)

Unity expert skills (14) and a few game-art kit skills are already vendored. To install the same Unity family from upstream, or to also get the Scenario image/video SaaS skills (needs the Scenario MCP and an account):

```bash
# Official Unity expert family (from skills/game-engines/unity/README.md)
npx skills add scenario-labs/skills --skill scenario-unity-expert scenario-unity-2d scenario-unity-animation scenario-unity-architecture scenario-unity-gameplay scenario-unity-mobile scenario-unity-performance scenario-unity-pipeline-automation scenario-unity-rendering-lighting scenario-unity-shaders scenario-unity-ui scenario-unity-vfx scenario-unity-web scenario-unity-world-building

# Interactive picker (select groups before pressing enter)
npx skills add scenario-labs/skills
```

Scenario MCP (from the repo README), only if you use the image/video skills:

```bash
claude mcp add --transport http scenario https://mcp.scenario.com/mcp
```

### Nice-Wolf-Studio/unity-claude-skills (MIT, 41★)

35 Unity 6.3 knowledge skills are already vendored. For the Claude Code plugin (slash commands `/unity:<skill>`), the repo README says:

```bash
# If this plugin is listed in a marketplace you've added:
/plugin install unity

# Direct (local testing)
git clone https://github.com/Nice-Wolf-Studio/unity-claude-skills.git
claude --plugin-dir ./unity-claude-skills
```

Verify with `/help` (should show `unity:*` skills).

### owoevan-dev/sfx-skill (MIT, 75★)

The `sound-effects` skill is already vendored (asset synthesis, not an AudioManager class). Upstream install from the README:

```
# Claude Code
/plugin marketplace add owoevan-dev/sfx-skill
/plugin install sfx-skill@sfx-skill

# Codex and other agents
npx skills add owoevan-dev/sfx-skill
```

### luccacerfz/character-factory-skills (MIT, 46★)

The seven character pipeline skills are already vendored (concept → Tripo/Blender MCP → Unity prefab; not a gameplay character-creation/stats system). Upstream plugin install from the README:

```bash
claude plugin marketplace add luccacerfz/character-factory-skills
claude plugin install character-factory@character-factory-skills
```

Or copy `plugins/character-factory/skills/*` into the project's `.claude/skills/`.

### Donchitos/Claude-Code-Game-Studios (MIT, popular template)

**Do not treat this as a Unity hitbox/controller recipe pack.** The README describes a **browser-game** studio: clone the repo, open Claude Code, run `/prototype` (or `/start`). It can later `/setup-engine unity`, but the documented, tested path is a playable browser game. The engine route (Godot, Unity, Unreal) is listed as "not yet shown" in the README.

```bash
git clone https://github.com/Donchitos/Claude-Code-Game-Studios.git my-game
cd my-game
claude
```

Then `/prototype` with the game idea, or `/start`.

### OpenDCAI/GameFactory-3A (Apache-2.0)

`game-feel` and `create-vfx-effects` are already vendored. The rest of the repo is a large asset/game-generation harness, not copied here. The README's agent entry is: open a coding agent inside a clone, then ask it to read `agent_skills/setting_overview.md` first.

