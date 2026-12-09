# Group 6 Fish Game

A multiplayer fish game developed by Group 6 using Godot 4.7.

Two players guide an orange fish and a blue fish through four underwater stages. The goal in each stage is to collect five pearls for the team and bring both fish to the exit before the shared 90-second timer runs out.

**Current build.** All four stages are playable on `main` with two players sharing one keyboard. The UI prototype also shows how players will host and join a room. Connecting two devices through a room code is planned for the multiplayer role.

## Team roles

| Role | Responsibility | Work documented so far |
| --- | --- | --- |
| UI/UX | Design the player journey and make the team’s goal, progress, and next action clear on every screen. | Interface prototype completed. |
| GDScript | Implement fish movement, collisions, pearl collection, switches, gates, the timer, and stage outcomes. | Hala integrated all four stages into the local two-player game on `main`. |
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

1. Open `project.godot` in Godot 4.7 on the `main` branch.
2. Open [the UI preview scene](fish_ui/ui_preview.tscn) in the FileSystem panel and choose **Run Current Scene** (F6).
3. Start with **How to play**, return to the main menu, then choose **Play** to explore the lobby. The **Screens** button also lets you jump directly to a stage selector, a result screen, or the optional **Gameplay HUD** preview.

The UI handoff lives in [fish_ui](fish_ui/). Its screens use Godot scenes, resources, and built-in signal connections. The UI package contains no `.gd` files.

## GDScript implementation

Hala connected the existing stage scenes to the game rules on `role-gd`. The team merged her work into `main` in [pull request #4](https://github.com/SanaMahmoodd/g6-fish-game/pull/4).

| Feature | What happens during play |
| --- | --- |
| Movement and collisions | Player 1 steers the orange fish with **WASD**. Player 2 steers the blue fish with the **arrow keys**. Both can move at the same time. Walls and closed gates block movement. |
| Shared pearls and exit | Either fish can collect a pearl for the team. Once the pair collects all five pearls and opens any required gate, the exit activates. The clock keeps running while the first fish waits. Both fish must be at the exit together to clear the stage. |
| Cooperative gates | In stages 3 and 4, one fish holds the pressure plate while the other carries the shell key to the gate. The key holder can press **E** beside the gate to open it. |
| Timer and results | Each stage starts at 90 seconds. **Esc** pauses or resumes the countdown. Running out of time triggers **Game Over** for both players. The game saves the team's best clear time for each stage. |
| Stage 4 shark | The shark patrols the crossing. Contact sends the fish it catches back to its starting position and takes three seconds off the team clock. The planned rule of an immediate team loss on contact is still pending. |

### Play the local game

1. On `main`, open `project.godot` in Godot 4.7 and press **F5** to run the project.
2. Choose **Play**, then **Play locally**. Select **Ready**, press **Start Game**, and open **Sunlit Shoals**.
3. Hold **D** to swim right with the orange fish, then hold **Right Arrow** to move the blue fish. Swim over a pearl and watch the shared counter change from **0/5** to **1/5**.
