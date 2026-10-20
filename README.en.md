# OBIEKT '84

**Polski:** [README.md](README.md)

**A puzzle game about planning a night watch.** You defend a secret facility against intruders who walk fixed routes that you can see in advance. You set your guards' patrols and a camera, run the night, see where the defence broke, and fix the plan. The simulation is deterministic: the same plan always produces the same night.

**Play in your browser:** <https://emsior.github.io/obiekt84/> — nothing to install, a mouse is enough.

The in-game text is in Polish. These are the labels you need:

| On screen | Meaning |
|---|---|
| `PLAN OBRONY` | defence plan — the planning phase |
| `Uruchom noc [Spacja]` | run the night (Space) |
| `Wróć do planu [P]` | back to planning, with your plan kept (P) |
| `Plan domyślny [R]` | restore the level's default plan (R) |
| `Odrzucone: …` | your edit was rejected, followed by the reason |
| `NAMIERZONY` | marked by the camera |
| `OBIEKT ZABEZPIECZONY` | facility secured — you won |
| `DANE WYKRADZIONE` | data stolen — an intruder reached the target; with several intruders it names which one (`intruz 2`) |

## How to play

1. **Plan.** The game opens in the planning phase of level 1. **Every level's default plan loses.** The board shows each guard's patrol (four numbered nodes joined by dashed paths; with several guards each has its own colour and nodes are numbered `k.i` — guard k, node i), the camera, the view cones and the full intruder routes.
   - **Drag a node** to move a patrol point. Each guard starts on its node 1.
   - **Drag the camera** to move it.
   - **Click the camera** to turn it 90° clockwise.

   Dropping a piece off the board, the camera on an intruder route or a patrol node, or a node on the camera is rejected: the piece snaps back and a red reason shows for 2 seconds.
2. **Night.** Press `Uruchom noc`. The night plays out by itself; you watch.
3. **Result.** `Wróć do planu` takes you back to planning with your plan intact — adjust it and run the night again. You can also go back in the middle of a night.

**The one rule to learn: the camera marks, a guard stops.** The camera never catches anyone on its own. When it sees an intruder, it marks them (`NAMIERZONY`). From then on, a guard only has to see that intruder for one tick to raise the alarm; an unmarked intruder has to be seen for two ticks in a row. So every win needs a guard.

During the night, click the timeline under the board to jump to any tick, or use `◀ krok [,]` and `krok [.] ▶` to step one tick back or forward — handy for stopping at the exact tick a guard makes its decision. Keyboard shortcuts are listed in the [Polish README](README.md#sterowanie--plan).

## Levels

| Level | Cast | What it teaches |
|---|---|---|
| 1 · Kamera i patrol (Camera and patrol) | 1 guard, 1 intruder, camera | the camera marks, the guard stops |
| 2 · Synchronizacja (Synchronisation) | 2 guards, 2 intruders on the same road, camera | a guard on alarm is busy — two guards on one intruder means one of them is wasted |
| 3 · Finał (Finale) | 2 guards, 3 intruders, camera | one guard has to stop two intruders in the same tick; the camera helps, because a marked intruder only needs to be seen once |

The buttons above the board switch levels (only while planning). Switching starts the level from its default plan; the previous level's plan is not kept.

| Level | Default plan | Night with the default plan | Night after fixing the plan |
|---|---|---|---|
| 1 | ![Level 1, default plan](docs/media/01_l0_plan.png) | ![Level 1: data stolen, tick 40](docs/media/02_l0_dane_wykradzione_t40.png) | ![Level 1: facility secured, tick 32](docs/media/03_l0_obiekt_zabezpieczony_t32.png) |
| 2 | ![Level 2, default plan](docs/media/04_l1_plan.png) | ![Level 2: data stolen by intruder 2, tick 42](docs/media/05_l1_dane_wykradzione_t42.png) | ![Level 2: facility secured, tick 40](docs/media/06_l1_obiekt_zabezpieczony_t40.png) |
| 3 | ![Level 3, default plan](docs/media/07_final_plan.png) | ![Level 3: data stolen by intruder 1, tick 25](docs/media/08_final_dane_wykradzione_t25.png) | ![Level 3: facility secured, tick 21](docs/media/09_final_obiekt_zabezpieczony_t21.png) |

Spoiler — the fixes in the screenshots: level 1, camera to `(12,9)` facing down and node 3 from `(16,7)` to `(16,8)`; level 2, node 2.2 from `(17,9)` to `(17,8)`; level 3, node 1.1 from `(10,9)` to `(8,9)`. The screenshots are 1280 × 800, recorded with Godot's built-in Movie Maker.

## How it is built

Godot 4.7 and GDScript, with no downloaded art or sound — the board and the actors are drawn in `_draw()`. The code is split into a simulation core that does not depend on the scene and a thin presentation layer that only reads the core's state.

- **Deterministic core.** Domain classes extend `RefCounted`: no nodes, no `SceneTree`, no `delta`, no system clock, no randomness. The core runs and is tested headless.
- **Fixed 10 Hz logical tick.** The preview speed (0.5× / 1× / 2×) only changes the interval between `step()` calls, never the result.
- **Integer field of view:** `dist² ≤ range²`, `dot > 0`, `cross² ≤ dot²` — no engine physics and no `atan2()`.
- **Several guards and intruders,** processed in a fixed ID order in each of the nine phases of a tick.
- **Rewind by re-simulation.** There is no state history and no undo stack: going to tick N builds a fresh simulation from that night's data and runs N steps. Determinism is a game feature here, not just a property of the tests.
- **Levels as data.** The three levels are JSON files in `levels/` with a closed set of fields; a fourth file, `l0_incident.json`, is used only by tests. JSON numbers arrive as floats, so the parser converts them explicitly and rejects non-integers instead of rounding them.
- **Golden logs.** 11 approved, canonical run records (event log plus final state) in `tests/fixtures/`. A red golden log means a regression or a deliberate rule change — never a reason to regenerate the file.
- **A second implementation of the rules.** `tools/replica/` reimplements the rules in Python (standard library only) and reproduces all 11 golden logs byte for byte. Changing a single rule in it (the visibility threshold for a marked intruder, 1 → 2) breaks 4 of the 11.
- **Exhaustive probes in the tests.** With the default patrols, the camera alone wins in none of its 1420 placements on level 1, 1396 on level 2 and 1280 in the finale. In the finale, 67 of 3184 single-node patrol moves win.
- **Checked equivalence when the core changed.** The switch to multiple actors was compared tick by tick with the previous version: 4610 runs, 0 differences.
- **CI and hosting.** Every push to `main` runs the GdUnit4 tests headless, exports the Web build and publishes it to GitHub Pages (`.github/workflows/ci.yml`). The build is single-threaded, so it runs on plain static hosting without COOP/COEP headers.

Details, in Polish: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/DECISIONS.md](docs/DECISIONS.md).

## Running the tests

You need Godot 4.7.2. The test framework, GdUnit4 6.2.1, is vendored in `addons/gdUnit4/`, so there is nothing to download. Set the path to your Godot binary first — the repository deliberately contains no user paths.

```bat
:: Windows, CMD
set "GODOT_BIN=C:\path\to\Godot_v4.7.2-stable_win64_console.exe"
```

```powershell
# Windows, PowerShell
$env:GODOT_BIN = 'C:\path\to\Godot_v4.7.2-stable_win64_console.exe'
```

Then, from the repository root (CMD syntax):

```bat
"%GODOT_BIN%" --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests --ignoreHeadlessMode
```

`--ignoreHeadlessMode` is required because GdUnit4 refuses to run headless by default. After adding a script with a new `class_name`, refresh the global class cache once with `"%GODOT_BIN%" --headless --path . --import`; CI does this before the tests.

Last recorded result (`report_102`, iteration I4, 2026-09-30): **246 test cases, 0 errors, 0 failures, 0 flaky, 0 skipped, 0 orphans, exit code 0.**

The rules replica needs only Python 3.8 or newer; exit code 0 means every golden log matches:

```bash
python tools/replica/check_golden.py
```

## Deliberate cuts

- **The editor changes only patrols and the camera.** Intruder routes, ranges, the number of guards and waypoints, and the tick limit come from the level file. The player's plan cannot be saved. All three levels are open from the start.
- **No live actions during the night** — you plan and watch; the night runs by itself.
- No pathfinding: an intruder has a complete list of cells, and a guard walks along the X axis first, then the Y axis. No AStar, NavMesh or `NavigationAgent2D`.
- No walls or blocked cells, so there is no occlusion or line-of-sight algorithm — the field of view is a pure cone test.
- No sound, animation, shaders, saving, economy, meta-progression or procedural generation.
- The placeholder graphics jump from cell to cell; interpolation would be purely cosmetic.
- **No playtests with players.** The project was closed as a portfolio game before a round of tests, so the criteria that need people — such as how quickly a player gets back to the plan, or whether the rule is clear from the screen — remain unverified. See the [closing entry (I5) in docs/DECISIONS.md](docs/DECISIONS.md#2026-10-03--projekt-zamknięty-jako-gra-do-portfolio-i5).

## License

Game code and data: [MIT](LICENSE) (Proch PC). Third-party components keep their own licenses: GdUnit4 in `addons/gdUnit4/` (MIT, `addons/gdUnit4/LICENSE`) and the DejaVu fonts in `assets/fonts/` (Bitstream Vera license, `assets/fonts/LICENSE_DejaVu.txt`).

---

Made by **Proch PC (PPC)**.
