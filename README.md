# Group 6 Fish Game · Pearl Quest

Two divers share a keyboard and a 90-second timer. Swim through four reefs, collect five team pearls, then bring both fish to the lit exit. The game opens on Role 1's original main menu.

## Run in Godot

1. Open Godot **4.7.x Standard Edition**. Import this repository's `project.godot` from the Project Manager and wait for the assets to import. The project uses the Compatibility renderer.
2. Press **F5**. Choose **Play**, **Play locally**, **Ready**, and **Start Game**. Choose any of the four stages.
3. Player 1 (orange) uses **WASD**. Player 2 (blue) uses the **arrow keys**. Hold a direction to keep swimming. Use **Esc** or the **Pause** button to pause, resume, restart, or return to the lobby.
4. When the beacon lights up, bring both fish to the same exit cell. If one arrives first, the timer keeps running. **Retry stage** starts a fresh attempt after a timeout. **All stages** returns to the map selector.

| Stage | Objective |
| --- | --- |
| Sunlit Shoals | Split up for the pearls and swim around the rocks. |
| Kelp Crossing | Take different routes around the coral, then meet at the exit. |
| Moonlit Grotto | Pick up the shell key with one fish. Park the other fish on the pressure plate. With the key holder next to the gate, press **E** or swim into the gate. The gate stays open after the other fish leaves the plate. |
| Fangtooth Trench | Open the gate the same way, then time your crossing or use a side channel. A shark hit returns only the affected fish to its spawn and costs three seconds. The crew keeps its pearls and puzzle progress. |

Settings and each stage's best elapsed time live in `user://pearl_quest.cfg`. A valid best time also marks that stage complete. All stages are selectable from the start.

### UI preview and optional plugin

Open `fish_ui/ui_preview.tscn` and press **F6** for the original screen picker and design demos. The playable game uses the stage-side HUD shown with each map in the walkthrough. The full-screen HUD demo remains available in the picker.

The gameplay does not depend on NobodyWho. A checkout without its Git LFS Windows DLL will report a GDExtension load error while still launching the game. If your team needs the addon, hydrate its binaries with `git lfs pull` using a normal checkout with repository access. The Role 2 branch does not add AI models or binaries.

## Team integration

### Role 1 · UI and stage design

`gameplay/Game.tscn` hosts the existing screens. `Game.gd` binds the original menu, settings, lobby, selector, pause and result buttons. `LevelController.gd` populates each stage's `Info` and `SharedClock` panels and uses the existing `Info/Routes` label for live puzzle and partner messages. The runtime pins the English screens and numeric labels to left-to-right so the board, UI markers and fish remain aligned in right-to-left system locales.

For playable layout changes, edit the original `fish_ui/stages/stage_0*.tscn` and `map_0*.tscn` scenes. The level controller reads the `Board/Map/Seabed` dimensions and tile size, the `ReefDetails` tiles, and the `PlayerStarts` and `PearlPositions` markers. It maps the centers of the stage-root `ExitBeacon`, `Gate`, `KeyToken`, and `PressurePad` graphics to cells. In stages 1–3, the second seabed atlas row represents walls. Rocks and Kelp Crossing's foreground coral are solid. Fangtooth Trench uses a single illustrated board atlas, so changes to its walkable corridors also need matching edits to `TRENCH_TERRAIN` in `LevelController.gd`. That same script holds the per-stage timer durations, trench patrol waypoints, speed and penalty.

### Role 3 · Multiplayer

- Replace the runtime lobby bindings in `Game.gd` with your host/join and readiness integration. Keep the map and result UI. A local Ready toggle stands in for the two-player readiness check in this build.
- Disable keyboard polling with `GameManager.local_input_enabled = false`. Map authenticated peers to stable diver IDs 1 and 2, then submit `GameManager.request_move(player_id, direction)` or `request_interact(player_id)` on the authority. Treat a false result as a rejected command. The movement command validates the diver, active attempt state, cardinal direction, in-flight movement, walls, and gates. The server should enforce attempt IDs, sender identity, command ordering and rate limits before forwarding.
- Run the simulation on the host only. Its physics callback calls `GameManager.advance(delta)`. For an external fixed-step scheduler, call `set_physics_process(false)` on the manager and advance it once per simulation tick. Pause is a session state controlled by the host.
- `GameManager.snapshot()` is JSON-safe. It carries the attempt and stage, state enum, duration and remaining time, committed player cells and in-flight moves, collected pearl IDs, key and plate holders, gate cells, exit status, and shark pose and patrol progress. Coordinates are `[x, y]`; shark position is in map-local pixels and diver cells are grid coordinates. Use the manager signals to drive event feedback or schedule snapshots. The receiving client's snapshot application, interpolation, transport, peer-role management, and reconnect protocol belong in Role 3.
- Keep `Grid` as the source of logical occupancy. Update game state through authoritative commands. The visual stage scenes can be instantiated separately for display.

### Role 4 · AI

`AIService.get_gameplay_context()` returns the current read-only gameplay snapshot. You can subscribe to `GameManager` signals for semantic events. `Shark.gd` runs the deterministic waypoint patrol in Role 2. Keep AI requests out of the gameplay clock and route any future gameplay changes through the authoritative simulation.

## Validation

Run the smoke scene from the project directory using the 4.7.x console executable or your `godot` command:

```powershell
godot --headless --path . --quit-after 600 res://tests/GameSmoke.tscn
```

On Godot **4.7.2 Standard for Windows**, the automated suite started each stage through the selector and reached Stage Clear in all four maps with zero failures. It exercised menu flow, both players' physical bindings, interpolation, tile and grid alignment, wall and bounds checks, simultaneous claiming of the same pearl, the shared clock, pausing while waiting at the exit, both sluices, shark recovery, timeout, both restart paths, snapshot serialization, and settings and best-time persistence. The suite also verifies that changing a live visual tile leaves logical collision intact and leaving the dive clears the shared attempt. It writes a separate `user://pearl_quest_role2_smoke.cfg`.

The main menu, lobby, waiting room, stage selector, all four boards, pause and Game Over were rendered using OpenGL Compatibility. A separate automated graphical check injected physical keyboard events for both fish and verified movement, idle and swim animation speeds, Esc pause, and exit confirmation. For a manual pass, follow **Run in Godot** above with a second player, verify the live counters with one fish at the beacon, and let one attempt run out so you can check **Retry stage**.

## Windows export

1. In Godot **4.7.2 Standard**, open **Editor → Manage Export Templates** and download and install the matching templates. If you already have the 4.7.2 template `.tpz`, choose **Install from File**.
2. Open **Project → Export** and select the included **Windows Desktop** preset. It targets x86_64, embeds the resource pack, and excludes `tests/*` and `addons/nobodywho/*` from the standalone Role 2 build.
3. Choose **Export Project** and save the release executable outside the source tree. The console equivalent is `godot --headless --path . --export-release "Windows Desktop" "C:/path/to/build/PearlQuest.exe"`.
4. Launch the exported executable, choose **Play locally**, and start a dive. Verify music and effects and change a setting to check that it persists after relaunch.

The preset was verified with `--export-pack`. The resulting PCK launched with `--main-pack` in OpenGL Compatibility and excluded the tests and optional addon. The Windows executable export was attempted and stopped at Godot's missing-template check for the 4.7.2 x86_64 debug and release executables.

## Role 2 files

| Paths | Responsibility |
| --- | --- |
| `project.godot` | Runtime entry point, autoloads, and physical key bindings. |
| `autoload/Constants.gd`, `Grid.gd`, `GameManager.gd`, `AIService.gd` | Shared configuration, board occupancy, simulation and signals, AI context. |
| `gameplay/Game.tscn`, `Game.gd`, `LevelController.gd` | Screen navigation, audio, HUD, and authored map binding. |
| `gameplay/Player.gd`, `LocalInputController.gd`, `Shark.gd` | Fish presentation, keyboard input, and shark movement and hit detection. |
| `gameplay/SaveManager.gd` | Validated settings and stage records. |
| `tests/GameSmoke.gd`, `GameSmoke.tscn` | Runtime regression checks. |
| `export_presets.cfg` | Standalone Windows x86_64 export configuration. |
| `README.md` | Setup, controls, validation, export, and team handoff. |

Godot's generated `.gd.uid` sidecars accompany the scripts. The original UI handoff and credits remain with Role 1, Sana Saleh.
