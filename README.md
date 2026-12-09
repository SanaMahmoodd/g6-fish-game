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
| AI | Integrate a local LLM-powered chatbot and dynamic gameplay companion. | Ocean Guide implemented and tested by Osaid on `role-ai-interation`. |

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


## AI Integration

Osaid Motawi implemented the Ocean Guide AI companion on the `role-ai-interation` branch using NobodyWho and a locally running Qwen3-1.7B model.

### AI Features

| Feature | Implementation |
| --- | --- |
| Local LLM | Qwen3-1.7B with GGUF quantization, running locally on the CPU. |
| AI Chatbot | Players can ask questions about game rules, objectives, and their current progress. |
| Dynamic Companion | Automatically generates reactions to gameplay events. |
| Game Context | Provides the model with the current stage, players, pearls, timer, gates, and other gameplay information. |
| Hint Engine | Generates rule-based hints from the current game state to improve response accuracy. |
| Prompt Engineering | Defines the companion's personality, response rules, and gameplay constraints. |
| Asynchronous Generation | Generates responses without freezing gameplay or stopping the timer. |
| JSON Validation | Validates structured model responses before displaying them. |
| Response Caching | Stores successful player responses for 30 seconds, with a maximum of 50 entries. |
| Rate Limiting | Applies a two-second interval between player requests. |
| Timeout and Fallback | Handles unavailable models, invalid responses, and requests exceeding 10 seconds. |
| Context Reset | Resets conversation history between requests without reloading the model. |
| Chat Interface | Provides a themed in-game interface with message bubbles, automatic scrolling, and status indicators. |
| Input Management | Prevents gameplay controls and test shortcuts from interfering with chat input. |

### AI Architecture

![alt text](<Ocean Guide AI Architecture Infographic.png>)

### AI Files

| File | Responsibility |
| --- | --- |
| `autoload/AIService.gd` | Model initialization, inference, caching, rate limiting, timeout handling, and response validation. |
| `ai/core/GameContext.gd` | Converts the current game state into readable context. |
| `ai/core/GameKnowledge.gd` | Stores game rules and stage-specific knowledge. |
| `ai/core/HintEngine.gd` | Determines the next gameplay objective using game rules. |
| `ai/core/OceanEvents.gd` | Handles gameplay events and generates dynamic AI reactions. |
| `ai/prompts/OceanPrompt.gd` | Builds structured prompts for the language model. |
| `ai/ui/OceanGuideUI.gd` | Displays player questions and AI-generated responses. |
| `gameplay/LocalInputController.gd` | Prevents movement and interaction conflicts during text entry. |
| `tests/AILiveTest.gd` | Tests AI response generation during live gameplay. |
| `tests/AISmokeTest.gd` | Tests basic AI functionality. |

### Model Setup

1. Ensure the NobodyWho Godot plugin is installed and enabled.
2. Obtain the `Qwen_Qwen3-1.7B-Q4_K_M.gguf` model.
3. Place the model inside `ai/models/`.
4. Open the project in Godot 4.7 and press **F5**.
5. Start a stage and select **Ocean Guide**.

GGUF model files are excluded from Git because of their large size.

### Testing

The AI integration was tested during gameplay across all four stages.

- Successful local model initialization.
- Structured JSON response generation.
- Gameplay-aware questions and hints.
- Dynamic stage and gameplay reactions.
- Asynchronous inference while the game timer continues.
- Cache hits, cache expiration, and rate limiting.
- Timeout and missing-model fallback handling.
- Chat input and gameplay control separation.

Press **H** during gameplay to run the live AI test. The test reports the response time, current game context, verified hint, and game timer progression in the Godot Output panel.

### Known Limitations

- The local language model may occasionally produce inaccurate gameplay advice.
- Inference speed depends on the available hardware.
- Outdated event responses are discarded when gameplay state changes.
- Victory and defeat messages are displayed on the result screen.
  If players leave before generation completes, outdated responses
  are discarded.

