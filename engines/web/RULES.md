# Web game / Node rules (engines/web/RULES.md)

Load this when `python3 scripts/detect-engine.py` reports **web-game**, **node** or a browser-based project (Phaser, three.js, PixiJS, Babylon, plain HTML canvas). General rules in `AGENTS.md` still apply.

## Before you write code
1. Read `package.json` (scripts, dependencies and their versions) and the lockfile type (npm / pnpm / yarn / bun). Use the package manager that the lockfile shows. Use only libraries already installed; ask before adding one.
2. Read the engine/library version (for example Phaser 3 vs 4, three.js `r` version) before using its API. Do not mix versions.
3. Find the existing commands: `npm run` lists them (dev, build, test, lint, typecheck).

## Verify (after every change, and read the output)
1. Type-check / lint / build with the project's scripts (for example `npm run build`, `npm run lint`, `npx tsc --noEmit` if TypeScript is used).
2. Run the unit tests (`npm test`). For new logic add a test first when a runner exists (Vitest / Jest).
3. Run the game once and look at it: start the dev server, open it in a headless browser (Playwright if present), check the console for errors, take a screenshot, press a few keys. Skills: `skills/vendor/web-game/ehartye-agent-phaser/phaser-verification` (Phaser), `skills/vendor/web-game/MengTo-Skills-game/game-development/test-playable-web-games`, `skills/vendor/web-game/majidmanzarpour-threejs-game-skills/threejs-qa-release`, `skills/vendor/web-game/MRCalderon3D-everything-game-dev-code-web/web-testing`.
4. Report which of these you ran.

## Which skills to start with
See the "웹게임" and "기능별" sections of `skills/INDEX.md`. Engine-neutral game systems (combat, inventory, saves, input) are in "게임 공통", especially `skills/vendor/game-common/jammyfu-open-game-skills` (engine adapters for Phaser, PixiJS, three.js and Cocos are inside it).
