<p align="center">
  <img src="docs/pearl-quest/cover.png" width="100%" alt="Pearl Quest — Orange and Blue swim toward a trail of pearls above the reef">
</p>

<h1 align="center">Pearl Quest</h1>
<p align="center"><strong>Five pearls. Ninety seconds. Nobody leaves the reef alone.</strong></p>

<p align="center">
  <a href="#download-and-play">Download</a> &nbsp; · &nbsp;
  <a href="#multiplayer">Multiplayer</a> &nbsp; · &nbsp;
  <a href="#controls">Controls</a> &nbsp; · &nbsp;
  <a href="#stages">Stages</a> &nbsp; · &nbsp;
  <a href="#ocean-guide">Ocean Guide</a> &nbsp; · &nbsp;
  <a href="#team">Team</a> &nbsp; · &nbsp;
  <a href="#development">Development</a>
</p>

Orange can dash to a gate before the key expires. Blue can reveal the last pearl. To clear a stage, **both fish** must reach the exit with all five pearls collected and every gate open. The clock keeps ticking while the first fish waits.

Play on one keyboard or connect two computers on the same network. Four stages take you from open water to a trench patrolled by a shark.

## Download and play

**[Check GitHub Releases for desktop builds →](https://github.com/SanaMahmoodd/g6-fish-game/releases)**

The desktop builds run without the Godot editor. Once published, they appear under **Assets** alongside the separate **Source code** archives.

- **Windows (x86_64)**<br>
  `PearlQuest-Windows.zip`<br>
  Extract the entire ZIP, then run `PearlQuest.exe` from the extracted folder.
- **macOS (Intel or Apple silicon)**<br>
  `PearlQuest-macOS.zip`<br>
  Unzip on a Mac and open the application inside.
- **Linux (x86_64)**<br>
  `PearlQuest-Linux.tar.gz`<br>
  Extract the archive. Open a terminal in the `PearlQuest` folder and run `./PearlQuest.x86_64`.

Keep the game files together. On Windows and Linux, the executable needs the NobodyWho library beside it, and Ocean Guide reads its model from `ai/models/`. On macOS, those files belong inside the app bundle.

The **macOS build** uses an ad hoc signature and has no Apple notarization. Gatekeeper may block the downloaded app. Launch testing on a Mac is still pending. See [Godot’s macOS export notes](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html).

## Multiplayer

| One keyboard | Two computers on a LAN |
| :--- | :--- |
| Choose **Play**, enter the first player’s name and select **Play locally**. Add the second name in the waiting room. Select **Ready → Start Game** and choose a stage. | Use the same game version and local network. Player 1 selects **Play → Host Game**. Player 2 enters the eight-character room code or the host’s local IP and selects **Join Game**. Both select **Ready**. The host starts the game and picks a stage. |
| ![Reef Lobby showing the local, host and join options](docs/pearl-quest/lobby.png) | ![Stage selection showing cleared, available and locked stages](docs/pearl-quest/stage-select.png) |

**Seeing “Host is choosing”?** The guest waits while the host picks a stage. The room offers stages that both players have unlocked. A new save starts at **Sunlit Shoals**. Select **Replay** to revisit a completed stage.

### Controls

| Action | Player 1 · Orange | Player 2 · Blue |
| :--- | :--- | :--- |
| Swim on one keyboard | <kbd>WASD</kbd> | <kbd>←</kbd> <kbd>↑</kbd> <kbd>↓</kbd> <kbd>→</kbd> |
| Use ability on one keyboard | <kbd>Space</kbd> | <kbd>M</kbd> |
| Play on a LAN | Host · <kbd>WASD</kbd> + <kbd>Space</kbd> | Guest · <kbd>WASD</kbd> + <kbd>Space</kbd> |
| Ability | **Speed Boost** doubles swimming speed. | **Pearl Radar** highlights remaining pearls. |

Abilities last **3 seconds** and recharge for **15 seconds**. Press <kbd>Esc</kbd> to pause or resume. On a shared keyboard, press <kbd>V</kbd> to cycle views or use <kbd>1</kbd> for Orange, <kbd>2</kbd> for Blue and <kbd>3</kbd> for split view.

## Stages

| Stage | What changes |
| :--- | :--- |
| **01 · Sunlit Shoals** | Split up to collect five pearls. Meet at the exit before the shared timer runs out. |
| **02 · Kelp Crossing** | Find three regular pearls. Then stop on separate gold pearls at the same time. Watch the currents and the hook circles. |
| **03 · Moonlit Grotto** | Open two gates. Each shell key lasts **7 seconds**. Swap jobs for the second gate, then take a side passage to the final pearl. |
| **04 · Fangtooth Trench** | Pick up the key when your partner is ready. You have **5 seconds** to unlock the gate while avoiding the shark, hooks and pufferfish. |

| Kelp Crossing · Linked pearls | Moonlit Grotto · Timed gate |
| :---: | :---: |
| ![The fish hold the two gold pearls on opposite sides of Kelp Crossing](docs/pearl-quest/kelp-crossing.png) | ![One fish holds the pressure plate while the other carries the key](docs/pearl-quest/moonlit-grotto.png) |

**To open a gate**, one fish stays still on the pressure plate. The other takes the shell key, stops beside the gate and presses <kbd>E</kbd>. An expired key returns to its starting point.

<details>
<summary><strong>Watch the second gate open in Moonlit Grotto</strong></summary>

![Orange holds the plate as Blue opens the second gate and swims through](docs/pearl-quest/gate.gif)

</details>

<details>
<summary><strong>Hazards, retries and saved records</strong></summary>

- Rocks and closed gates block movement. You can swim through seaweed.
- A green whirlpool is safe. Yellow warns of a change. Red pushes one fish back and costs the team two seconds.
- Leave a marked hook circle within 1.5 seconds. Wait for the pufferfish to shrink before passing.
- A hook strike, an inflated pufferfish, a shark bite or an empty clock ends the attempt for both players.

**Retry** resets the stage and its 90-second clock. Each win unlocks the next stage. The game stores progress, best times, the latest clear time and each fish’s pearl count in `user://pearl_quest.cfg`.

| Stage clear · Individual scores | Game over · Shared retry |
| :---: | :---: |
| ![The results show how the team split five pearls](docs/pearl-quest/stage-clear.png) | ![A shark bite ends the run for both players](docs/pearl-quest/game-over.png) |

</details>

## Ocean Guide

Select **Ocean Guide** during a dive to ask the reef’s AI companion for help. Opening the chat pauses movement, hazards, the shared clock and the shell key countdown for both players. Your partner sees a notice. If both players open chat, the dive resumes when the last panel closes.

![Example from the multiplayer demo showing the partner notification and the host asking Ocean Guide who they are](docs/pearl-quest/ocean-guide.jpg)

| Try asking | What to check |
| :--- | :--- |
| “How many pearls have we collected so far?” | Compare the reply with **Team pearls**, then collect another pearl and ask again. |
| “Who am I?” | In a LAN room, compare the answer with the **You** marker and your host or guest role. |
| “How do we open the gate?” | In Moonlit Grotto, ask again after the first gate. The players must swap jobs. |

**NobodyWho 13.0.0** runs **Qwen3-1.7B** locally on the CPU. The game supplies the current stage, player roles, objectives and hazards so the guide can explain the next move. It also reacts to important events and the result of a dive. No cloud account or API key is required.

Each LAN device generates its own replies. Players may see different wording. On a shared keyboard the guide cannot tell which player typed a question. Use the map and counters to check a hint if it seems out of date.

<details>
<summary><strong>How Ocean Guide works</strong></summary>

[GameContext](ai/core/GameContext.gd) reads a game snapshot. [GameKnowledge](ai/core/GameKnowledge.gd) supplies the rules and [HintEngine](ai/core/HintEngine.gd) identifies the next objective. [OceanPrompt](ai/prompts/OceanPrompt.gd) selects the facts for the question.

[AIService](autoload/AIService.gd) runs inference and validates the response. [OceanEvents](ai/core/OceanEvents.gd) prioritizes reactions and cancels stale events. [OceanGuideUI](ai/ui/OceanGuideUI.gd) displays replies and removes obsolete key hints.

- Model loading has a **30-second** limit. If a player question triggers a load that returns no worker, the service can retry once within that deadline.
- Each generation attempt has its own **30-second** limit. A timed-out worker is retired. A later request can initialize a fresh one.
- Player requests are spaced two seconds apart. The cache holds up to 50 prompt-specific responses for 30 seconds. Event reactions bypass it.
- The service checks JSON structure and runs extra checks for gate instructions. Model answers can still be inaccurate.

![Ocean Guide architecture showing the game context, generation and display flow](Ocean%20Guide%20AI%20Architecture%20Infographic.png)

</details>

## Team

**Group 6 · Artificial Intelligence and Games**

| Member | Role | Contribution |
| :--- | :--- | :--- |
| **Sana Saleh** | Team lead & UI/UX | Menus, lobby, stage maps, results, player stats, progression and reef hazards. |
| **Hala Shream** | Gameplay & GDScript | Movement, collisions, pearl collection, gate puzzles and the shared clock across four stages. |
| **Tariq Abu Alsuod** | Multiplayer & networking | LAN rooms, host and guest input, state synchronization and disconnect handling. |
| **Osaid Motawi** | AI integration | Ocean Guide, contextual prompts, event reactions and model evaluation. |

## Development

<details>
<summary><strong>Run the game from source</strong></summary>

Use **Godot 4.7.2** with the standard GDScript editor.

```bash
git clone https://github.com/SanaMahmoodd/g6-fish-game.git
cd g6-fish-game
```

1. Download [NobodyWho for Godot 13.0.0](https://github.com/nobodywho-ooo/nobodywho/releases/tag/nobodywho-godot-v13.0.0). Copy the native library for your platform from `bin/addons/nobodywho/` into `addons/nobodywho/`. Keep the project’s `nobodywho.gdextension` file.
2. Download [Qwen3-1.7B Q4_K_M](https://huggingface.co/bartowski/Qwen_Qwen3-1.7B-GGUF/blob/main/Qwen_Qwen3-1.7B-Q4_K_M.gguf) and save it as `ai/models/Qwen_Qwen3-1.7B-Q4_K_M.gguf`. The model is about 1.2 GiB and is excluded from Git.
3. Import `project.godot`, wait for the assets to finish importing and press <kbd>F5</kbd> to run [the main scene](gameplay/Game.tscn).

The native extension loads at startup. Ocean Guide needs the model to generate replies. On LAN, set up both machines.

</details>

<details>
<summary><strong>Export desktop builds</strong></summary>

These steps assume [export_presets.cfg](export_presets.cfg) lists all three desktop targets and the **Pearl Quest Export** plugin is installed under `addons/pearl_export/`.

1. Install the matching Godot export templates in **Editor → Manage Export Templates**. Add the NobodyWho libraries for each target to `addons/nobodywho/` on the build machine.
2. Confirm the export plugin is enabled and the GGUF is present. The plugin copies the model as a separate file so the native library can read it from disk.
3. In **Project → Export**, pick the platform and select **Export Project** with **Export With Debug** off. Use a separate output folder for each platform outside the repository.

| Target | What to package |
| :--- | :--- |
| Windows x86_64 | With **Embed PCK** enabled, zip `PearlQuest.exe`, the Windows `.dll` and the full `ai/` folder together. |
| macOS Universal | Include the Intel and Apple silicon `.dylib` files. Export directly to ZIP and keep the original ZIP intact. The model belongs in the app’s `Contents/Resources/ai/models/` folder. |
| Linux x86_64 | Package `PearlQuest.x86_64` with its executable permission, the Linux `.so` and the full `ai/` folder in a `.tar.gz` archive. |

Before publishing, extract each package on its target OS. Start a stage, ask Ocean Guide for the current pearl count, reconnect a guest and check that both players see the same progress.

</details>

<details>
<summary><strong>Multiplayer and project structure</strong></summary>

[NetworkManager](autoload/NetworkManager.gd) uses ENet over UDP port 7000. The host validates movement, abilities, gates and pause requests. It sends snapshots about 20 times per second. The guest interpolates movement and discards updates from earlier attempts. Both players receive the final result.

If the guest leaves, the host can reuse the room. If the host leaves, the guest returns to the lobby. To test on one computer, start two copies, host in one and join with `127.0.0.1` in the other. Give a window keyboard focus before moving its fish. Running two local models can slow down replies.

| Area | Entry points |
| :--- | :--- |
| Menus and HUD | [UI scenes](fish_ui/), [CrewHud](gameplay/CrewHud.gd), [DiveDisplay](gameplay/DiveDisplay.gd) |
| Stage flow and records | [Game](gameplay/Game.gd), [StageBook](gameplay/StageBook.gd), [SaveManager](gameplay/SaveManager.gd) |
| Movement and objectives | [GameManager](autoload/GameManager.gd), [Grid](autoload/Grid.gd), [LocalInputController](gameplay/LocalInputController.gd) |
| Hazards | [ReefDanger](gameplay/ReefDanger.gd), [TideField](gameplay/TideField.gd), [Shark](gameplay/Shark.gd) |

**Project history** · [UI/UX #3](https://github.com/SanaMahmoodd/g6-fish-game/pull/3) · [Gameplay #4](https://github.com/SanaMahmoodd/g6-fish-game/pull/4) · [Ocean Guide #5](https://github.com/SanaMahmoodd/g6-fish-game/pull/5) · [Multiplayer #6](https://github.com/SanaMahmoodd/g6-fish-game/pull/6) · [Progression #7](https://github.com/SanaMahmoodd/g6-fish-game/pull/7) · [Reef hazards #8](https://github.com/SanaMahmoodd/g6-fish-game/pull/8) · [AI tests #9](https://github.com/SanaMahmoodd/g6-fish-game/pull/9) · [Shared pause #10](https://github.com/SanaMahmoodd/g6-fish-game/pull/10) · [Chat layout #11](https://github.com/SanaMahmoodd/g6-fish-game/pull/11)

</details>

<details>
<summary><strong>Tests and measured results</strong></summary>

Open a test scene in Godot and press <kbd>F6</kbd> unless the check specifies two processes.

| Check | What it covers |
| :--- | :--- |
| [Gameplay smoke](tests/GameSmoke.tscn) | Routes through all four stages, gates, collisions, saved records and retries. |
| [AI smoke](tests/AISmokeTest.tscn) | 26 checks covering context, game rules and prompt construction. |
| [Model integration](tests/AIIntegration.tscn) | Generated responses, event handling, caching and cancellation with the GGUF installed. |
| [Chat and pause](tests/AIPause.tscn) | Run the host and guest in separate processes. Check shared pause, key timing, layout, disconnects and replies. |
| [Interface preview](fish_ui/ui_preview.tscn) | Inspect individual screens and transitions. Use <kbd>F5</kbd> for the campaign. |
| Live AI | Press <kbd>H</kbd> during play with chat unfocused to inspect the context and generated replies in Output. |

For the chat test, run each command in a separate terminal from the project root with Godot on your PATH. Start the host first.

```bash
godot --headless --path . res://tests/AIPause.tscn -- host
godot --headless --path . res://tests/AIPause.tscn -- guest
```

The team’s [recorded benchmark](docs/ai-testing/AI_BENCHMARK.md) scored **18/19** chat answers and **16/16** automatic reactions on one development computer. The mean request time across the 35 matched cases was **2.38 seconds**. One answer about preparing for a gate missed a step. Those figures describe the recorded run under its earlier timeout settings. Performance varies by device.

In a headless run on Godot 4.7.2, all 26 AI smoke checks passed and the gameplay suite completed all four stages with zero failures. A separate two-process test confirmed that chat pauses and resumes the shared simulation. The panel size checks failed at 640 × 360 and 960 × 540. Verify the on-screen layout on smaller windows and test LAN play on separate devices before release.

[Expected answers and results](docs/ai-testing/AI_TEST_RESULTS.md) · [Test method](tests/AIResults.md) · [Change log](docs/ai-testing/AI_CHANGELOG.md) · [Reproduction notes](docs/ai-testing/AI_FINAL_SUMMARY.md)

</details>

<p align="center"><strong>Pearl Quest</strong> &nbsp; · &nbsp; Group 6 &nbsp; · &nbsp; <a href="#download-and-play">Back to downloads ↑</a></p>
