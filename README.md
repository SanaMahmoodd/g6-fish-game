# ![Pearl Quest — Group 6 Fish Game](docs/pearl-quest/cover.png)

<p align="center">
  <strong>Godot 4.7 &nbsp; · &nbsp; GDScript &nbsp; · &nbsp; Two players &nbsp; · &nbsp; Shared keyboard or LAN</strong>
</p>

<p align="center">
  <a href="#team">Team</a> &nbsp; · &nbsp;
  <a href="#screenshots">Screenshots</a> &nbsp; · &nbsp;
  <a href="#getting-started">Getting started</a> &nbsp; · &nbsp;
  <a href="#controls">Controls</a> &nbsp; · &nbsp;
  <a href="#stages">Stages</a> &nbsp; · &nbsp;
  <a href="#ocean-guide">Ocean Guide</a> &nbsp; · &nbsp;
  <a href="#development">Development</a>
</p>

**Pearl Quest** is a cooperative underwater adventure for two players. One fish holds a pressure plate while the other races to the gate with a shell key. At the next gate, they swap jobs.

Each stage gives the team **90 seconds** to collect **five pearls**, open every gate and reach the exit together. The clock keeps ticking while the first fish waits for its partner.

## Team

| Group 6 member | Role | Contribution |
| :--- | :--- | :--- |
| **Sana Saleh** | Team lead & UI/UX | Designed the menus, lobby, stage maps and results. Added individual player stats, stage progression and new reef hazards. |
| **Hala Shream** | Gameplay & GDScript | Connected all four stages to the game logic, including movement, collisions, pearl collection, switches, gates and the shared timer. |
| **Tariq Abu Alsuod** | Multiplayer | Built room codes, host and guest controls, real-time synchronization and disconnect handling with ENet. |
| **Osaid Motawi** | AI integration | Built Ocean Guide, a local AI companion that answers questions and reacts to events during play. |

## Screenshots

| Reef Lobby | Stage selection |
| :---: | :---: |
| ![Reef Lobby with Host Game, Join Game and Play locally options](docs/pearl-quest/lobby.png) | ![Two completed stages, Moonlit Grotto unlocked and Fangtooth Trench still locked](docs/pearl-quest/stage-select.png) |
| **Kelp Crossing · Linked pearls** | **Moonlit Grotto · Timed gate** |
| ![Orange and Blue hold separate gold pearls at opposite ends of Kelp Crossing](docs/pearl-quest/kelp-crossing.png) | ![Orange holds the plate while Blue waits beside the second gate with the shell key](docs/pearl-quest/moonlit-grotto.png) |
| **Stage Clear · Individual scores** | **Game Over · Shared retry** |
| ![Both fish celebrate a five-pearl clear with three pearls for Sana and two for Tariq](docs/pearl-quest/stage-clear.png) | ![Both fish look sad after a shark bite ends the attempt in stage four](docs/pearl-quest/game-over.png) |

<details>
<summary><strong>Watch the second gate open in Moonlit Grotto</strong></summary>

Orange holds the plate at the top of the map. Blue swims up from below with the key and presses <kbd>E</kbd> at the gate. Once the gate opens, both players can leave their positions.

![Gameplay clip of the two players opening the second gate and swimming through it](docs/pearl-quest/gate.gif)

</details>

## Getting started

### Run the project

1. Clone the repository and open the project folder.

   ```bash
   git clone https://github.com/SanaMahmoodd/g6-fish-game.git
   cd g6-fish-game
   ```

2. Check `addons/nobodywho/`. If the native library for your platform is missing, download [NobodyWho for Godot 13.0.0](https://github.com/nobodywho-ooo/nobodywho/releases/tag/nobodywho-godot-v13.0.0). Copy the matching library from the archive into that folder, beside `nobodywho.gdextension`.
3. Import `project.godot` in **Godot 4.7**. Let the editor finish importing assets, then press <kbd>F5</kbd> to run `gameplay/Game.tscn`.

The project loads the NobodyWho extension at startup. The separate [Ocean Guide model](#ocean-guide) is only needed for generated replies.

### Share one keyboard

Choose **Play → Play locally**. Enter both nicknames, select **Ready**, then **Start Game**. On a new save, choose **Sunlit Shoals**.

### Connect two devices

Both players need the same game version on the same Wi-Fi network or hotspot.

1. The host chooses **Play → Host Game** and shares the eight-character room code.
2. The guest enters the code in **Reef Lobby** and selects **Join Game**. The host’s local IP address also works.
3. Both players select **Ready**. The host selects **Start Game** and chooses a stage that both players have unlocked.

Rooms use **ENet over UDP port 7000**. Room codes work on the local network. The game has no public matchmaking server.

## Controls

| Action | Orange · Player 1 | Blue · Player 2 |
| :--- | :--- | :--- |
| Swim on a shared keyboard | <kbd>WASD</kbd> | <kbd>←</kbd> <kbd>↑</kbd> <kbd>↓</kbd> <kbd>→</kbd> |
| Use ability on a shared keyboard | <kbd>Space</kbd> | <kbd>M</kbd> |
| Swim on LAN | <kbd>WASD</kbd> as host | <kbd>WASD</kbd> as guest |
| Use ability on LAN | <kbd>Space</kbd> | <kbd>Space</kbd> |
| Ability effect | **Speed Boost** doubles swimming speed. | **Pearl Radar** highlights the remaining pearls. |

Each ability lasts **3 seconds** and then takes **15 seconds** to recharge.

- **Open a gate** — One fish stays still on the pressure plate. The key holder stops beside the gate and presses <kbd>E</kbd>. If the key expires, it returns to its starting point.
- **Pause or resume** — Press <kbd>Esc</kbd>.
- **Change the local view** — Press <kbd>V</kbd> to cycle, or use <kbd>1</kbd> for Orange, <kbd>2</kbd> for Blue and <kbd>3</kbd> for split view.

## Stages

| Stage | Difficulty | What the team needs to do |
| :--- | :--- | :--- |
| **01 · Sunlit Shoals** | Calm | Split up to collect the pearls, then meet at the exit. Either fish can collect a regular pearl. |
| **02 · Kelp Crossing** | Tricky | Collect three regular pearls. To claim the gold pair, swim to opposite ends of the map and hold one gold pearl each at the same time. Watch for hooks and changing currents. |
| **03 · Moonlit Grotto** | Hard | Open two gates with a **7-second** key for each. Swap the key and plate roles at the second gate. Take a side passage to the last pearl and wait for the pufferfish to shrink. |
| **04 · Fangtooth Trench** | Expert | Open the gate within **5 seconds** of picking up the key. Time the crossing between shark patrols while avoiding hooks and spikes. |

### Surviving the reef

- **Rocks and closed gates** block the path. Fish can swim through seaweed.
- **Whirlpools** change from green to yellow to red. Green is safe. Yellow warns that the current is changing. Red pushes a fish back and costs the team **2 seconds**.
- **Hooks** give **1.5 seconds** of warning. Leave the marked circle before the hook lands.
- **A hook strike, an inflated pufferfish or a shark bite** ends the attempt for both players. Running out of time does the same.

### Progress and records

Only the first stage is open on a new save. Each win unlocks the next stage. The game stores the best time, latest clear time and each fish’s pearl count in `user://pearl_quest.cfg`. LAN rooms only offer stages both players can enter.

**Retry** sends both fish back to their starting positions with 90 seconds on the clock. Pearls, keys and gates reset. Completed stages and best times stay saved.


## Ocean Guide

Ocean Guide is a local AI-powered chatbot and dynamic gameplay companion built with **NobodyWho 13.0.0** and **Qwen3-1.7B**. Inference runs on the CPU without external API keys or cloud services.

### Model Setup

1. Obtain the Qwen3-1.7B Q4_K_M GGUF model.
2. Create the `ai/models/` directory if necessary.
3. Place the model at `ai/models/Qwen_Qwen3-1.7B-Q4_K_M.gguf`.
4. Run the game and open Ocean Guide during gameplay.

GGUF model files are excluded from Git because of their size. Each LAN device needs its own model file and the NobodyWho native library for its platform.

### AI Features

- Context-aware chat and automatic gameplay reactions generated by the local LLM.
- Stage-specific guidance based on current objectives, shared pearl counts, player identities, abilities, gate roles and hazards.
- Separate victory and defeat reactions based on the actual game result, cause and affected player when known.
- Asynchronous inference, structured JSON validation, response caching, rate limiting and timeout handling.
- Cancellation of outdated events and removal of obsolete key guidance.

The game supplies deterministic rules and live facts to the model; it does not substitute predefined gameplay answers or automatic NPC dialogue for model generation. Technical status and error messages are separate from generated dialogue.

### AI Architecture

![Ocean Guide AI Architecture](Ocean%20Guide%20AI%20Architecture%20Infographic.png)

```mermaid
flowchart LR
    Q[Player question] --> S[AIService]
    G[GameManager snapshot] --> C[GameContext]
    G --> E[OceanEvents]
    C --> P[OceanPrompt]
    K[GameKnowledge] --> P
    H[HintEngine: objective facts] --> P
    E --> S
    S --> P
    P --> L[NobodyWho / Qwen3]
    L --> V[JSON validation]
    V --> U[Ocean Guide UI]
```

The service builds a focused prompt from relevant rules and state, generates a response locally, validates its JSON structure and delivers the message only when appropriate. The context and hint components supply facts, not final NPC dialogue.

### AI Components

| File | Responsibility |
| --- | --- |
| `autoload/AIService.gd` | Local inference, request lifecycle, response cache and JSON validation |
| `ai/core/GameContext.gd` | Live gameplay state and player identity |
| `ai/core/GameKnowledge.gd` | Game mechanics and stage-specific rule sections |
| `ai/core/HintEngine.gd` | Current objective facts for the LLM |
| `ai/core/OceanEvents.gd` | Event facts, priorities and stale-event cancellation |
| `ai/prompts/OceanPrompt.gd` | Focused prompts and response format |
| `ai/ui/OceanGuideUI.gd` | Chat, result messages and obsolete key-message cleanup |

### Performance and Reliability

- Request timeout: 10 seconds; player request rate limit: 2 seconds.
- Response cache: 30-second lifetime, maximum 50 entries, keyed by the selected prompt.
- Dynamic reactions bypass the cache; model conversation history is reset between requests.
- Responses for obsolete gameplay events are discarded, including expired or replaced key instructions.
- Valid JSON is a structural check, not a guarantee of factual correctness.

### Multiplayer Compatibility

Ocean Guide reads the synchronized game state, including the local player's slot and nickname. Each LAN device generates its own dialogue locally; the wording may differ between devices. Shared keyboard mode does not assume which player typed a question.

### Testing and Results

| Test | How to run | Purpose |
| --- | --- | --- |
| AI smoke | Open `tests/AISmokeTest.tscn` and press F6 | Rules and context checks |
| Model integration | Run `tests/AIIntegration.tscn` with the GGUF installed | Real model responses, events, cache, parser and cancellation |
| Live AI | Press H during gameplay with chat unfocused | Observe context, generated output and timing |
| Gameplay smoke | Open `tests/GameSmoke.tscn` and press F6 | Gameplay routes and mechanics |

Final verification on the development computer (Godot 4.7.2, CPU inference), compared with the same V9 test cases:

| Metric | V9 | Final |
| --- | ---: | ---: |
| Correct chat responses | 14/19 (73.7%) | 18/19 (94.7%) |
| Correct automatic reactions | 13/16 | 16/16 |
| Mean request latency | 3,953 ms | 2,380 ms |
| Mean chat request latency | 4,702 ms | 2,164 ms |
| Timeouts (matched cases) | 1/35 | 0/35 |
| Production AI source lines | 1,829 | 1,542 |

The final AI smoke suite passed 26/26 checks; the gameplay smoke suite reported zero failures. All 37 completed final model generations (including two additional role checks) had valid JSON. Semantic accuracy was evaluated against expected gameplay facts in the recorded responses, not inferred from JSON validity alone.

See [test results](docs/ai-testing/AI_TEST_RESULTS.md), [benchmark](docs/ai-testing/AI_BENCHMARK.md), [change log](docs/ai-testing/AI_CHANGELOG.md) and [final summary with reproduction commands](docs/ai-testing/AI_FINAL_SUMMARY.md). The [integration test notes](tests/AIResults.md) describe the test method.

### Known Limitations

- Local model accuracy and latency may vary; the final before-key next-step answer was incomplete.
- Two simultaneous processes on one computer finished six sampled requests, with four semantically correct responses. Concurrent inference reduces timing margin, particularly for five-second keys.
- Automated integration tests use controlled snapshots and simulated LAN roles. Earlier gameplay tested LAN connectivity, but the final optimized version has not been verified in a connected LAN match on separate devices.
- Reactions may become obsolete before generation completes and are discarded rather than replaced with fixed gameplay dialogue.

## Development

<details>
<summary><strong>Interface and player feedback</strong></summary>

The main menu introduces the controls through **How to play**. Players can use <kbd>Tab</kbd> and <kbd>Enter</kbd> to navigate, adjust sound and motion in **Settings**, or select **Exit game**. The confirmation starts on **Keep playing** to prevent an accidental exit.

During a stage, the crew panel shows each fish’s name, pearl count and current role alongside the team total. When one fish reaches the exit, the counter shows **1/2** and the clock continues. The results screen shows who collected the pearls, who helped with the gate and how each player used their ability.

The scenes in `fish_ui/` share a pixel font, button styles, focus states, music and animated swimmers. The interface preview uses Godot scenes and built-in signals. Gameplay scripts in `gameplay/` connect those screens to live game state.

</details>

<details>
<summary><strong>Project structure and team contributions</strong></summary>

| Area | Main files | Responsibility |
| :--- | :--- | :--- |
| Interface | `fish_ui/`, `gameplay/CrewHud.gd`, `gameplay/DiveDisplay.gd` | Menus, animated swimmers, audio, player stats and local views. |
| Game flow | `gameplay/Game.gd`, `gameplay/StageBook.gd`, `gameplay/SaveManager.gd` | Lobby, stage selection, results, unlocks and saved records. |
| Simulation | `autoload/GameManager.gd`, `autoload/Grid.gd`, `gameplay/LocalInputController.gd` | Movement, collisions, input, team objectives and the shared clock. |
| Hazards | `gameplay/ReefDanger.gd`, `gameplay/TideField.gd`, `gameplay/Shark.gd` | Hooks, pufferfish, currents and shark patrols. |
| Multiplayer | `autoload/NetworkManager.gd` | Room codes, connections, ready states, player requests and synchronization. |
| Ocean Guide | `autoload/AIService.gd`, `ai/core/`, `ai/prompts/`, `ai/ui/` | Local inference, game context, hints, event reactions and chat. |

**Merged work** · [UI/UX #3](https://github.com/SanaMahmoodd/g6-fish-game/pull/3) · [Gameplay #4](https://github.com/SanaMahmoodd/g6-fish-game/pull/4) · [Ocean Guide #5](https://github.com/SanaMahmoodd/g6-fish-game/pull/5) · [Multiplayer #6](https://github.com/SanaMahmoodd/g6-fish-game/pull/6) · [Changing Tides #7](https://github.com/SanaMahmoodd/g6-fish-game/pull/7)

</details>

<details>
<summary><strong>Multiplayer synchronization</strong></summary>

The host runs the simulation and checks movement, ability, gate and pause requests from the guest. It sends **20 snapshots per second**. The guest interpolates movement between updates and rejects older sequence numbers and snapshots from previous attempts.

Both players see the same hazard timing. Reliable messages carry pauses and final results, including the cause of a loss and the player caught. The time display shows the connection delay.

If the guest leaves, the host can reuse the same room. If the host leaves, the guest returns to the lobby with a message.

</details>

<details>
<summary><strong>Interface preview and tests</strong></summary>

| Check | How to run it | What to look for |
| :--- | :--- | :--- |
| UI preview | Open `fish_ui/ui_preview.tscn` and press <kbd>F6</kbd>. | Use **Screens** to inspect layouts and transitions. Use <kbd>F5</kbd> for the playable campaign. |
| Gameplay | Open `tests/GameSmoke.tscn` and press <kbd>F6</kbd>. | The suite covers all four maps, collisions, gates, retries and save data. Look for `Gameplay smoke suite finished with 0 failure(s).` in Output. |
| Multiplayer | Under **Debug → Customize Run Instances**, enable two instances. Disable **Embed Game on Next Play** and press <kbd>F5</kbd>. | Host in one window and join from the other. Give each window focus to move its fish. Check both screens after collecting a pearl and pausing. |
| AI hints | Open `tests/AISmokeTest.tscn` and press <kbd>F6</kbd>. | Check the 26 AI smoke assertions in Output. |
| Model integration | Open `tests/AIIntegration.tscn` and press <kbd>F6</kbd> with the model installed. | Review actual generated responses and test results; see the AI testing documentation. |
| Live AI | With the model installed, press <kbd>H</kbd> during a stage while chat is unfocused. | Review the response time, game context, hint and timer progression in Output. |

</details>

<p align="center"><a href="#team">Group 6</a> &nbsp; · &nbsp; <a href="https://github.com/SanaMahmoodd/g6-fish-game">Pearl Quest on GitHub</a></p>
