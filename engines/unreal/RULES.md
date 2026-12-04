# Unreal Engine rules (engines/unreal/RULES.md)

Load this only when `python3 scripts/detect-engine.py` reports **unreal**. General rules in `AGENTS.md` still apply.

## Before you write code
1. Read the `.uproject` (`EngineAssociation` = engine version) and the `Source/*/*.Build.cs` module files. Do not use APIs newer than that version.
2. Find the engine root (`$UE_ROOT` or ask the user). Do not guess paths. See `skills/vendor/unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-project`.
3. Decide C++ vs Blueprint: follow what the project already does; see `skills/vendor/unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-blueprint-boundary`.

## Verify (after every C++ change, and read the output)
- Compile from the terminal: `skills/vendor/unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-compile-loop` (build command, how to read the first real error; a zero exit alone proves nothing). If the editor is open, use Live Coding or close it and rebuild, as that skill explains.
- Tests: `skills/vendor/unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-automation-tests` and `skills/vendor/unreal/quodsoler-unreal-engine-skills/ue-testing-debugging`.
- Logs/config: `skills/vendor/unreal/tipoLi5890-game-studio-unreal-dev/skills/unreal-config-logs`.
- Editor control through MCP (optional): `skills/vendor/unreal/EpicGames-unreal-engine-skills-for-claude-code-plugin/unreal-mcp` and `docs/SETUP_AGENT.md` ("Optional tools").

## Which skills to start with
See the "Unreal" and "기능별" sections of `skills/INDEX.md` (gameplay framework, Gameplay Ability System, character movement, enhanced input, UMG, audio, save games, replication).
