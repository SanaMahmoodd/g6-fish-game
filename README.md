# Group 6 Fish Game

A multiplayer fish game developed by Group 6 using Godot 4.7.

Two players guide an orange fish and a blue fish through four underwater stages. The goal in each stage is to collect five pearls for the team and bring both fish to the exit before the shared 90-second timer runs out. In the final stage, a shark can end the attempt for both players if it catches either fish.

**The UI/UX prototype** is ready to preview on the `role-ui-ux` branch. The menus and screen transitions work in Godot. The stage scenes show how the game will present objectives, hazards, and results during play. Gameplay logic, networking, and shark behavior are planned for integration.

## Team roles

| Role | Responsibility | Work documented so far |
| --- | --- | --- |
| UI/UX | Design the player journey and make the team’s goal, progress, and next action clear on every screen. | Interface prototype completed. |
| GDScript | Implement fish movement, collisions, pearl collection, switches, gates, the timer, and stage outcomes. | — |
| Multiplayer | Connect hosts and guests through room codes and keep both players’ positions, ready states, pearls, timer, and results in sync. | — |
| AI | Implement the shark’s patrol and its response when a player swims within reach. | — |

## UI/UX implementation

Sana Saleh designed the interface on `role-ui-ux`.

| Area | What is ready to preview |
| --- | --- |
| Instructions and main menu | How to Play explains the two-player goal, the four stages, and the exit rules. The main menu includes animated fish and bubbles, settings, and keyboard hints for Tab and Enter. |
| Multiplayer lobby | The host and join screens show nickname entry, the room code, the player list, and the Ready and Start Game controls. In the background, one fish follows the other. |
| Stage selection and in-game display | Four selectable maps show the players, pearls, and exit. The side panel displays team pearls, shared time, and how many fish have reached the exit. |
| Waiting, pause, and results | The waiting screen shows why the first fish at the exit needs its partner. Pause offers Resume and Back to lobby. Stage clear and Game Over show the team’s result. |
| Exit confirmation | Exit game opens a confirmation with Keep playing and Exit game. Keyboard focus starts on Keep playing. |
| Visuals and audio | The interface uses a shared game font, button and focus styles, animated swimmers, background music, and sound effects for menu and stage feedback. |

### Four stages

| Stage | What the layout introduces |
| --- | --- |
| 1 · Sunlit Shoals | Open water introduces shared pearl collection and the team exit. |
| 2 · Kelp Crossing | Coral divides the map into channels so the two fish can take separate routes. |
| 3 · Moonlit Grotto | A pressure switch and shell key introduce a cooperative gate. The final pearl is reached by swimming around the barrier through an open passage. |
| 4 · Fangtooth Trench | A shark patrols the crossing. The players must time their passage after opening the gate. |

### Preview the interface

1. Open `project.godot` in Godot 4.7 on the `role-ui-ux` branch.
2. Open [the UI preview scene](fish_ui/ui_preview.tscn) in the FileSystem panel and choose **Run Current Scene** (F6).
3. Start with **How to play**, return to the main menu, then choose **Play** to explore the lobby. The **Screens** button also lets you jump directly to a stage selector, a result screen, or the optional **Gameplay HUD** preview.

The UI handoff lives in [fish_ui](fish_ui/). Its screens use Godot scenes, resources, and built-in signal connections. The UI package contains no `.gd` files.
