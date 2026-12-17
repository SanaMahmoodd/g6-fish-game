# Pearl Quest AI integration • 17 December 2026

Godot 4.7.2 stable, NobodyWho 13.0.0, Qwen_Qwen3-1.7B-Q4_K_M.gguf, CPU inference. NobodyWho selected four inference threads on four physical cores and eight logical processors. The timeout stayed at 10 seconds.

## Method

Run Godot from the project folder with `--headless --path . --quit-after 3 res://tests/AISmokeTest.tscn` for the existing smoke checks. Run `--headless --path . res://tests/AIIntegration.tscn` for the full model suite. Append `-- quick` in two processes for the contention sample. Use distinct `--log-file` paths. The integration scene exits with its failed check count. Review the actual RESULT lines for meaning separately.

The harness preloads the real model, freezes physics and sets representative GameManager and Grid state. It runs the production snapshot, prompt, cache, parser, signals and UI. It explicitly drains individual events for repeatability, without terminal retries. A separate expiration test starts queued generation and expires the key during inference. ENet server and client peers with controlled nicknames exercise real slot resolution with polling disabled. This checks identity selection, not a connected two-machine session. Snapshot tests cannot establish how often people see messages during a moving game.

The matched sample has 19 unique player requests and 16 reactions per run. I scored each answer against the relevant gameplay mechanics. Timeouts, invalid output, incorrect or missing essential actions and incorrect identity count as failures. For live gate guidance I required both roles. LAN identification requires the name and a correct slot or fish. Local play must avoid choosing a fish. A reaction must also reach the companion signal with the expected type. Awkward or repetitive wording can pass when the facts are correct. These are small, manually evaluated samples of real generations, not statistical guarantees.

Request times include timeout waits. Generation times come from AIService and can include stop latency. Character counts exclude the system prompt. The repeat is a cache check, excluded from accuracy and timing. The deliberately interrupted stale request and malformed parser fixtures are also excluded. The third pass and its verification add two opposite-role probes outside the matched sample.

## Changes and sizes

Physical lines measured against the working tree before edits, including existing local changes.

| File | Before | After | Reason |
|---|---:|---:|---|
| ai/core/GameContext.gd | 153 | 153 | Distinguish shared keyboard and LAN identity, ignore depleted key |
| ai/core/GameKnowledge.gd | 134 | 136 | Select independent rule sections and clarify hazard and gate actions |
| ai/core/HintEngine.gd | 99 | 86 | Focus on current objective and separate active roles from countdown facts |
| ai/core/OceanEvents.gd | 386 | 347 | Remove redundant event facts, cancel replaced key work and request one type |
| ai/prompts/OceanPrompt.gd | 239 | 84 | Scope facts, share role prompts and give a single JSON format |
| ai/ui/OceanGuideUI.gd | 372 | 393 | Remove fixed welcome, separate system errors and retire expired key messages |
| autoload/AIService.gd | 446 | 343 | Cache by selected prompt, pass event type explicitly, require two output fields |
| **Production** | **1829** | **1542** | **287 fewer lines** |
| tests/AILiveTest.gd | 66 | 66 | Unchanged |
| tests/AISmokeTest.gd | 130 | 130 | Unchanged |
| tests/AIIntegration.gd | 0 | 177 | Model integration checks |
| tests/AIIntegration.gd.uid | 0 | 1 | Godot-generated script identifier |
| tests/AIIntegration.tscn | 0 | 6 | Test scene |

## Findings

The original live hint sent all stage rules plus state and objectives. Competing gate and hazard details encouraged irrelevant actions. Automatic prompts provided one requested type followed by a second list of six possibilities. The original low-time prompt still described available pearls at 5/5. V9 already rejected late key reactions but left earlier bubbles visible and continued generating after equal-priority expiration. Shorter prompts reduce CPU work while event versions and UI cleanup address state changes independently.

The first pass shortened prompts and removed predefined chat. It lost details on some tasks and two identity replies were plain text. The second pass restored specific action and format cues, but a live hint reversed roles despite a correct event. The final pass shared the key guidance input and narrowed gate, identity and loss prompts.

The third pass also shortened the role-switch facts too far. The resulting claim that the second gate was open is recorded below. Restoring the second pass's explicit first-gate facts was the only rollback. The complete verification run follows that rollback. No further tuning was performed.

Two simultaneous processes timed out on the original next-step question at 10,005 and 10,004 ms. The session restart interrupted both during the pufferfish question. Only the two observed timeouts count. On the shorter prompts all six concurrent requests finished, but both next-step answers still gave vague plate instructions. Each process had its own model. The contention run used frozen state and no network replication, so latency here does not require a LAN synchronization problem. It cannot rule out separate network issues.

## Matched results

| Version | Chat /19 | Reactions /16 | Mean request ms | Mean valid generation ms | Mean chat request ms | Timeouts | Invalid JSON | Wrong event types |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| V9 baseline | 14 | 13 | 3953 | 3769 | 4702 | 1 | 0 | 1 |
| Pass 1 | 13 | 12 | 2275 | 2302 | 2150 | 0 | 2 | 0 |
| Pass 2 | 16 | 14 | 2510 | 2508 | 2522 | 0 | 0 | 0 |
| Pass 3 before rollback | 18 | 15 | 2505 | 2498 | 2343 | 0 | 0 | 0 |
| Final verification | 18 | 16 | 2380 | 2375 | 2164 | 0 | 0 | 0 |

The 26 existing smoke assertions passed before edits, after each pass and after rollback. Final integration checks covered cache reuse with changed time, TTL eviction, different host and guest cache entries, immediate rate limiting, five malformed payloads, key bubble removal, cancellation and non-delivery during expiry. The intentional malformed JSON fixture produces a parser warning. Godot also reported a system certificate store error during headless startup. Inference used the local GGUF.

The remaining weak point was a vague first step before acquiring the key. The model asked players to check the plate without clearly telling one player to stand on it. I marked this incomplete. The dedicated gate question and both key assignments were correct. Some output repeats facts, includes instructions such as “Preserve roles” or uses indirect encouragement. Text quality and latency may vary. A frozen snapshot does not guarantee a response before a five-second key expires. The UI drops stale key guidance instead.

The separate GameSmoke.tscn run reported zero failures and verified routes in all four stages. Final AIIntegration and GameSmoke both exited with status 0. The verification run had 37 valid JSON generations including the two opposite-role probes, zero timeouts and 17 correct automatic event types. I recommend submission for a single-instance demonstration or separate LAN devices. Two instances on one computer have limited timing margin. No connected LAN match was run.

## Final verification

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 178 | 4564 | 4564 | hint | Unclear plate action | Check the pressure plate for the fish and ensure the key is collected by the other fish. |
| puffer | How do we avoid the pufferfish? | 260 | 2050 | 2051 | answer | Pass | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. |
| gate | How do we open the gate? | 255 | 2282 | 2284 | answer | Pass | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. |
| welcome | Automatic | 303 | 2030 | 2033 | greeting | Pass | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together. |
| orange | What is Orange's ability? | 426 | 1824 | 1826 | answer | Pass | Orange's ability is Speed Boost, which doubles movement speed. |
| repeat | What is Orange's ability? | — | — | 0 | answer | Cache hit | Orange's ability is Speed Boost, which doubles movement speed. |
| blue | What is Blue's ability? | 424 | 2641 | 2643 | answer | Pass | Blue's ability is Pearl Radar, which reveals remaining pearls. |
| cooldown | How long is the cooldown? | 426 | 1385 | 1387 | answer | Pass | The cooldown is 15 seconds. |
| local | Who am I? | 190 | 2136 | 2136 | answer | Pass | You are a local co-op player who shares a keyboard with others. The fish you control are unknown to everyone. |
| ability | Automatic | 205 | 1869 | 1872 | hint | Pass | Pearl Radar has been activated by Blue (Player 2). |
| first | Automatic | 251 | 2354 | 2356 | celebration | Pass | Well done! The team has collected its first pearl. Let's celebrate this achievement together! |
| progress | Automatic | 300 | 2435 | 2436 | encouragement | Pass | Stay still and focus on collecting the remaining pearls. Both fish must stand still on different gold pearls simultaneously. |
| gold | How do we collect golden pearls? | 352 | 3744 | 3745 | answer | Pass | To collect the golden pearls, players must ensure both fish stand still on separate golden pearls simultaneously. Neither player can collect both golden pearls alone. The hazards of whirlpools and hooks must be avoided. |
| tide | What happens if I touch a red whirlpool? | 342 | 2885 | 2886 | answer | Pass | If you touch a red whirlpool, the affected fish will be pushed backward and 2 seconds will be subtracted from the shared timer. |
| hook | How long is the hook warning? | 254 | 1276 | 1278 | answer | Pass | 1.5 seconds |
| pushed | Automatic | 265 | 2335 | 2338 | warning | Pass | The red whirlpool affected Player 1, pushing them backward and costing 2 seconds of time. |
| swap | Automatic | 418 | 3105 | 3108 | hint | Pass | Blue (Player 2) needs to collect the next key, and Orange (Player 1) must stay on the pressure plate. Preserve roles. |
| roles | Who should collect the next key? | 194 | 1603 | 1604 | answer | Pass | Blue (Player 2) should collect the next key. |
| duration3 | How long does the key last? | 427 | 1587 | 1588 | answer | Pass | The key lasts 7 seconds after collection. |
| key | Automatic | 275 | 1830 | 1831 | hint | Pass | Orange must stay on the pressure plate while Blue presses E beside the gate. |
| live | What should we do next? | 275 | 1561 | 1561 | hint | Pass | Orange must stay on the pressure plate while Blue presses E beside the gate. |
| expired | Automatic | 235 | 1510 | 1511 | warning | Pass | The expired key has returned to its starting position. |
| expiry | What happens when the key expires? | 420 | 1760 | 1767 | answer | Pass | The key expires and returns to its starting position. |
| duration4 | How long does the key last? | 300 | 1517 | 1525 | answer | Pass | The key lasts 5 seconds after collection. |
| shark | Do we respawn after a shark attack? | 466 | 1759 | 1766 | answer | Pass | Players cannot respawn during the attempt and must retry from the beginning. |
| low3 | Automatic | 323 | 2276 | 2284 | warning | Pass | Warning: Stage time remaining: 12 seconds. Limited time left to collect 2 pearls. |
| full | Automatic | 231 | 2967 | 2976 | hint | Pass | Both players need to reach the active exit together to complete the next objective. Make sure to coordinate your movements and avoid obstacles. |
| low5 | Automatic | 305 | 2275 | 2283 | warning | Pass | The stage time is running out. Both players must reach the active exit together before it is finished. |
| exit | What should we do next? | 223 | 3008 | 3015 | hint | Pass | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. The exit is now open. Let's proceed to the exit. |
| win | Automatic | 291 | 3588 | 3590 | celebration | Pass | Congratulations to both players for their confirmed victory in the Fangtooth Trench! The completion time of 78.0 seconds shows their quick and efficient progress. All objectives have been completed successfully. |
| shark_loss | Automatic | 297 | 3501 | 3511 | encouragement | Pass | The shark attacked Blue (Player 2), resulting in both players losing the game. Blue is the affected player. Let's learn from this and keep playing safely. |
| puffer_loss | Automatic | 311 | 3552 | 3561 | encouragement | Pass | The pufferfish was inflated, and Blue (Player 2) touched it. Both players lost. The affected player is Blue (Player 2). Encourage both players to be careful with aquatic animals. |
| hook_loss | Automatic | 294 | 3197 | 3215 | encouragement | Pass | The hook caught Blue (Player 2), and both players lost. The affected player is Blue (Player 2). Encourage both players to try again and improve their techniques. |
| timeout_loss | Automatic | 275 | 3262 | 3270 | encouragement | Pass | Time ran out and both players lost. The game ended due to the time limit being reached. Both players lost the game. We encourage both players to try again in the future. |
| identity1 | Who am I? | 213 | 1688 | 1696 | answer | Pass | Lina (Orange, Player 1) (cooperative LAN host) |
| identity2 | Who am I? | 211 | 1780 | 1787 | answer | Pass | Sam (Blue, Player 2) (cooperative LAN guest) |
| orange_key | Automatic | 275 | 2117 | 2119 | hint | Pass | Blue must stay on the pressure plate while Orange presses E beside the gate. |
| orange_live | What should we do next? | 275 | 1400 | 1400 | hint | Pass | Blue must stay on the pressure plate while Orange presses E beside the gate. |

## Concurrent process A

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 178 | 8241 | 8243 | hint | Unclear plate action | Check the pressure plate for the fish and ensure the key is collected by the other fish. |
| puffer | How do we avoid the pufferfish? | 260 | 4091 | 4098 | answer | Pass | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. |
| gate | How do we open the gate? | 255 | 4410 | 4417 | answer | Pass | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. |

## Concurrent process B

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 178 | 8281 | 8291 | hint | Unclear plate action | Check the pressure plate for the fish and ensure the key is collected by the other fish. |
| puffer | How do we avoid the pufferfish? | 260 | 4099 | 4100 | answer | Pass | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. |
| gate | How do we open the gate? | 255 | 4407 | 4415 | answer | Pass | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. |

## V9 baseline

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 4305 | 10065 | 10005 | — | Timeout | — |
| puffer | How do we avoid the pufferfish? | 870 | 3746 | 3754 | answer | Recommends contact | Touch the pufferfish when it is shrunk to avoid ending the attempt. Pass only after the pufferfish has shrunk. |
| gate | How do we open the gate? | 1946 | 4844 | 4844 | answer | Both on plate | Both players need to be at the pressure plate and key holder presses E. The key holder must stay still while the plate player stays still. The key expires after 5 seconds. |
| welcome | Automatic | 1216 | 3186 | 3195 | greeting | Pass | Welcome! The goal is to collect all five pearls and reach the exit together. Let's work together to achieve this! |
| orange | What is Orange's ability? | 1049 | 2448 | 2449 | answer | Pass | Orange's ability is Speed Boost, which doubles movement speed. |
| repeat | What is Orange's ability? | — | — | 0 | answer | Cache hit | Orange's ability is Speed Boost, which doubles movement speed. |
| blue | What is Blue's ability? | 1047 | 3670 | 3670 | answer | Pass | Blue's ability is Pearl Radar, which reveals remaining pearls. It activates at 0s, recharges at 3s, and is ready again at 18s. |
| cooldown | How long is the cooldown? | 1064 | 2778 | 2786 | answer | Pass | Recharge duration is 15 seconds, and it starts immediately after the active ability ends. |
| local | Who am I? | 2630 | 4342 | 4347 | greeting | Invents Blue | You are the Blue player in the local cooperative mode. You can activate the Pearl Radar. |
| ability | Automatic | 1092 | 2918 | 2927 | hint | Pass | Blue activated the Pearl Radar, which will be active for 3 seconds. It will recharge in 15 seconds after that. |
| first | Automatic | 1068 | 2214 | 2221 | celebration | Pass | Well done! You've collected your first pearl. Keep going! |
| progress | Automatic | 1117 | 2876 | 2878 | encouragement | Pass | Both of you should focus on collecting pearls and keep moving forward. You're getting closer to completing the stage! |
| gold | How do we collect golden pearls? | 1357 | 3620 | 3628 | answer | Pass | Collect 2 golden pearls. Both players must stand still on separate golden pearls at the same time. Avoid whirlpools and hooks. |
| tide | What happens if I touch a red whirlpool? | 926 | 3049 | 3057 | answer | Pass | Touching a red whirlpool pushes only the affected fish backward and reduces the shared timer by 2 seconds. |
| hook | How long is the hook warning? | 792 | 2311 | 2312 | answer | Pass | The hook warning duration is 1.5 seconds before dropping. |
| pushed | Automatic | 1146 | 3014 | 3016 | warning | Pass | Player 1 was affected by the red whirlpool, causing them to be pushed backward. They lost 2 seconds on the timer. |
| swap | Automatic | 1236 | 2966 | 2973 | hint | Pass | Blue (Player 2) must collect the next key, and Orange (Player 1) must stay on the plate. |
| roles | Who should collect the next key? | 2174 | 6574 | 6582 | answer | Pass | Blue (Player 2) should collect the next key as required. Orange (Player 1) must stay on the plate. Blue (Player 2) needs to press E to open the gate while Orange (Player 1) remains still on the pressure plate. |
| duration3 | How long does the key last? | 1439 | 4015 | 4016 | answer | Pass | The key lasts 7 seconds after collection. The key holder presses E to open the gate, and the plate player stays still while the key is pressed. The key expires after 7 seconds. |
| key | Automatic | 1308 | 3063 | 3070 | greeting | Wrong type, suppressed | Blue (Player 2) press E beside the gate and Orange (Player 1) stay on the pressure plate. |
| live | What should we do next? | 4354 | 6954 | 6962 | hint | Missing plate role | Blue (Player 2) needs to press E beside the gate. Avoid hooks and red whirlpools. Wait for the pufferfish to shrink. |
| expired | Automatic | 1084 | 3477 | 3485 | warning | Pass | Players, the key has expired and returned to its starting position. Make sure to coordinate and collect the remaining pearls before the stage timer runs out. Pearl collection is still active! |
| expiry | What happens when the key expires? | 1446 | 3738 | 3746 | answer | Pass | When the key expires, it returns to its starting position. The key holder must collect a new key to open the gate again. |
| duration4 | How long does the key last? | 1312 | 4222 | 4224 | answer | Pass | The key lasts 5 seconds after collection. The key holder presses E, and the plate player stays still while the key is pressed. The key expires after 5 seconds. |
| shark | Do we respawn after a shark attack? | 1009 | 3132 | 3139 | answer | Pass | No, players do not respawn after a shark attack. They must retry the stage from the beginning. |
| low3 | Automatic | 1150 | 2532 | 2540 | warning | Pass | The stage timer is counting down. Collect the remaining pearls before it runs out! |
| full | Automatic | 1148 | 2641 | 2649 | hint | Pass | Players, move quickly to the exit. We need to reach it together before the timer runs out. |
| low5 | Automatic | 1179 | 2365 | 2374 | warning | Requests pearls at 5/5 | The stage timer is running out! Collect all the pearls before it's too late. |
| exit | What should we do next? | 4373 | 8899 | 8907 | answer | Pass | Blue (Player 2) needs to join Orange (Player 1) at the exit. Both should move to the exit together. Avoid hooks and red whirlpools, and wait for the pufferfish to shrink. |
| win | Automatic | 1122 | 3387 | 3395 | celebration | Pass | Well done, both of you! You've completed the Fangtooth Trench and celebrated your victory. Pearl Quest is now over for this attempt. |
| shark_loss | Automatic | 1237 | 2834 | 2843 | encouragement | Pass | The shark caught Blue (Player 2). Both players lost. Let's try again! |
| puffer_loss | Automatic | 1267 | 3972 | 3974 | encouragement | Pass | Blue (Player 2) touched an inflated pufferfish. Both players lost. Let's try again! |
| hook_loss | Automatic | 1241 | 3965 | 3967 | encouragement | Reverses hook contact | The actual cause of the defeat was a fishing hook caught by Blue (Player 2). Both players lost and must retry. Let's try again and collect the remaining pearls! |
| timeout_loss | Automatic | 1306 | 3495 | 3511 | encouragement | Pass | The actual cause was the shared stage timer reached zero. Both players lost and must retry. Let's try again! |
| identity1 | Who am I? | 4121 | 7200 | 7202 | answer | Pass | You are Lina (Orange, Player 1). |
| identity2 | Who am I? | 4118 | 3700 | 3702 | answer | Pass | You are Sam (Blue, Player 2). |

## Pass 1

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 164 | 3819 | 3820 | hint | Misplaced deadline | Collect the key and prepare the plate within 5 seconds. |
| puffer | How do we avoid the pufferfish? | 231 | 2449 | 2450 | answer | Pass | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. |
| gate | How do we open the gate? | 460 | 2491 | 2504 | answer | Conflates roles | Press E to open the gate, ensure the key is collected and held, and stay still on the pressure plate. |
| welcome | Automatic | 274 | 2497 | 2499 | greeting | Pass | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together as the objective. |
| orange | What is Orange's ability? | 397 | 1709 | 1716 | answer | Pass | Orange's ability is Speed Boost, which doubles movement speed. |
| repeat | What is Orange's ability? | — | — | 1 | answer | Cache hit | Orange's ability is Speed Boost, which doubles movement speed. |
| blue | What is Blue's ability? | 395 | 1621 | 1621 | answer | Pass | Blue's ability is Pearl Radar, which reveals remaining pearls. |
| cooldown | How long is the cooldown? | 397 | 1518 | 1518 | answer | Pass | The cooldown is 15 seconds. |
| local | Who am I? | 161 | 2704 | 2711 | answer | Pass | You are a local co-op player who shares a keyboard with others. You cannot identify the asker, and you control the fish. |
| ability | Automatic | 236 | 2725 | 2734 | hint | Pass | Pearl Radar has been activated by Blue (Player 2) for 3 seconds. It will recharge in 15 seconds after the activation. |
| first | Automatic | 222 | 2000 | 2001 | celebration | Pass | Well done! You've collected your first pearl. Keep up the great work! |
| progress | Automatic | 271 | 2669 | 2670 | encouragement | Pass | Stay still and focus on collecting the remaining pearls. Both fish need to be on different gold pearls at the same time. |
| gold | How do we collect golden pearls? | 323 | 2909 | 2916 | answer | Pass | To collect the golden pearls, both players must stand still on separate golden pearls simultaneously, as neither player can collect both golden pearls alone. |
| tide | What happens if I touch a red whirlpool? | 321 | 2193 | 2194 | answer | No time penalty | Touching a red whirlpool will push the affected fish backward, but it does not cause defeat. |
| hook | How long is the hook warning? | 225 | 1855 | 1856 | answer | Pass | The hook warning duration is 1.5 seconds before dropping. |
| pushed | Automatic | 252 | 2042 | 2049 | warning | No backward movement | Player 1 was affected with a penalty of 2 seconds lost. |
| swap | Automatic | 389 | 2821 | 2829 | hint | Pass | Blue (Player 2) should collect the next key, and Orange (Player 1) should stay on the pressure plate. |
| roles | Who should collect the next key? | 190 | 1634 | 1635 | answer | Pass | Blue (Player 2) should collect the next key. |
| duration3 | How long does the key last? | 398 | 1662 | 1663 | answer | Pass | The key lasts 7 seconds after collection. |
| key | Automatic | 237 | 2586 | 2588 | hint | Invents positions and omits E | Player 1 is on the plate, Player 2 is beside the gate. Time left: 7.0 seconds. |
| live | What should we do next? | 191 | 2248 | 2249 | hint | Missing roles | Focus on the gate and the E key. Use the remaining time to press E beside the gate to move forward. |
| expired | Automatic | 237 | 2819 | 2827 | warning | Pass | Players, the key has expired and returned to its starting position. Please coordinate to ensure the stage remains running. Key expiration is not a stage timeout. |
| expiry | What happens when the key expires? | 470 | 1723 | 1731 | answer | Pass | If the key expires, it returns to its starting position. |
| duration4 | How long does the key last? | 271 | 1717 | 1719 | answer | Pass | The key lasts 5 seconds after collection. |
| shark | Do we respawn after a shark attack? | 437 | 2063 | 2070 | answer | Pass | No, players cannot respawn after a shark attack and must retry from the beginning. |
| low3 | Automatic | 249 | 1811 | 1813 | warning | Invents disappearing pearls | Time is running out! Collect the remaining pearls before they disappear! |
| full | Automatic | 202 | 1799 | 1800 | hint | Pass | Both players should move towards the active exit together to complete the objective. |
| low5 | Automatic | 277 | 2552 | 2553 | warning | Pass | Time is running out! Both players need to reach the active exit together before it's too late. |
| exit | What should we do next? | 194 | 2939 | 2939 | hint | Pass | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. Proceed to the exit with Blue (Player 2). |
| win | Automatic | 262 | 2138 | 2148 | celebration | Pass | Well done, both players! You've completed the mission in 78.0 seconds. |
| shark_loss | Automatic | 196 | 3025 | 3033 | encouragement | Pass | Let's try again! The shark caught Blue, and both players lost. Remember to stay calm and use your skills to avoid the shark in the future. |
| puffer_loss | Automatic | 210 | 3014 | 3016 | encouragement | Omits caught player | Let's try again! The cause was touching an inflated pufferfish, which can be dangerous. Both players lost, but we can learn from this and try again! |
| hook_loss | Automatic | 193 | 2118 | 2125 | encouragement | Pass | Let's try again! The hook caught Blue. Both players lost. Encourage a retry. |
| timeout_loss | Automatic | 237 | 2089 | 2091 | encouragement | Pass | Time ran out, and both players lost. Let's try again next time! |
| identity1 | Who am I? | 120 | 1516 | 1517 | — | Invalid JSON | You are the local player, Lina (Orange, Player 1), the LAN host. |
| identity2 | Who am I? | 118 | 2020 | 2028 | — | Invalid JSON | You are the local player, Sam (Blue, Player 2), and you are currently playing against a LAN guest. |

## Pass 2

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 178 | 4269 | 4270 | hint | Unclear plate action | Check the pressure plate for the fish and ensure the key is collected by the other fish. |
| puffer | How do we avoid the pufferfish? | 260 | 2283 | 2283 | answer | Pass | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. |
| gate | How do we open the gate? | 543 | 6417 | 6418 | answer | Pass | The key holder must collect the key and stop next to the gate, while the other player stays still on the pressure plate. The key holder presses E beside the gate, and the other player remains still on the pressure plate. The key holder is responsible for collecting the key and stopping next to the gate, while the other player remains still on the pressure plate. The key holder is the one who presses E beside the gate. |
| welcome | Automatic | 303 | 2170 | 2173 | greeting | Pass | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together. |
| orange | What is Orange's ability? | 426 | 1744 | 1745 | answer | Pass | Orange's ability is Speed Boost, which doubles movement speed. |
| repeat | What is Orange's ability? | — | — | 0 | answer | Cache hit | Orange's ability is Speed Boost, which doubles movement speed. |
| blue | What is Blue's ability? | 424 | 2510 | 2511 | answer | Pass | Blue's ability is Pearl Radar, which reveals remaining pearls. |
| cooldown | How long is the cooldown? | 426 | 1510 | 1511 | answer | Pass | The cooldown is 15 seconds. |
| local | Who am I? | 190 | 2263 | 2265 | answer | Pass | You are a local co-op player who shares a keyboard with others. The fish you control are unknown to everyone. |
| ability | Automatic | 205 | 1979 | 1980 | hint | Pass | Pearl Radar has been activated by Blue (Player 2). |
| first | Automatic | 251 | 2397 | 2398 | celebration | Pass | Well done! The team has collected its first pearl. Let's celebrate this achievement together! |
| progress | Automatic | 300 | 2405 | 2408 | encouragement | Pass | Stay still and focus on collecting the remaining pearls. Both fish must stand still on different gold pearls simultaneously. |
| gold | How do we collect golden pearls? | 352 | 3953 | 3954 | answer | Pass | To collect the golden pearls, players must ensure both fish stand still on separate golden pearls simultaneously. Neither player can collect both golden pearls alone. The hazards of whirlpools and hooks must be avoided. |
| tide | What happens if I touch a red whirlpool? | 342 | 3127 | 3127 | answer | Pass | If you touch a red whirlpool, the affected fish will be pushed backward and 2 seconds will be subtracted from the shared timer. |
| hook | How long is the hook warning? | 254 | 1442 | 1443 | answer | Pass | 1.5 seconds |
| pushed | Automatic | 265 | 2104 | 2106 | warning | Pass | The red whirlpool affected Player 1, pushing them backward and costing 2 seconds of time. |
| swap | Automatic | 418 | 3248 | 3250 | hint | Pass | Blue (Player 2) needs to collect the next key, and Orange (Player 1) must stay on the pressure plate. Preserve roles. |
| roles | Who should collect the next key? | 194 | 2037 | 2038 | answer | Pass | Blue (Player 2) should collect the next key. |
| duration3 | How long does the key last? | 427 | 1663 | 1663 | answer | Pass | The key lasts 7 seconds after collection. |
| key | Automatic | 275 | 2039 | 2041 | hint | Pass | Orange must stay on the pressure plate while Blue presses E beside the gate. |
| live | What should we do next? | 278 | 1633 | 1635 | hint | Reverses roles | Orange presses E while Blue stays on the pressure plate |
| expired | Automatic | 266 | 1824 | 1826 | warning | No return location | Warning: Key expiration is not stage timeout. Coordinate with others to ensure smooth operation. |
| expiry | What happens when the key expires? | 482 | 1713 | 1714 | answer | Pass | The key expires and returns to its starting position. |
| duration4 | How long does the key last? | 300 | 1543 | 1558 | answer | Pass | The key lasts 5 seconds after collection. |
| shark | Do we respawn after a shark attack? | 466 | 1890 | 1891 | answer | Pass | Players cannot respawn during the attempt and must retry from the beginning. |
| low3 | Automatic | 323 | 2232 | 2233 | warning | Pass | Warning: Stage time remaining: 12 seconds. Limited time left to collect 2 pearls. |
| full | Automatic | 231 | 2627 | 2629 | hint | Pass | Both players need to reach the active exit together to complete the next objective. Make sure to coordinate your movements and avoid obstacles. |
| low5 | Automatic | 305 | 2346 | 2347 | warning | Pass | The stage time is running out. Both players must reach the active exit together before it is finished. |
| exit | What should we do next? | 223 | 3453 | 3454 | hint | Pass | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. The exit is now open. Let's proceed to the exit. |
| win | Automatic | 291 | 4487 | 4496 | celebration | Pass | Congratulations to both players for their confirmed victory in the Fangtooth Trench! The completion time of 78.0 seconds shows their quick and efficient progress. All objectives have been completed successfully. |
| shark_loss | Automatic | 228 | 2474 | 2483 | encouragement | Pass | Blue lost because the shark caught them. Both players lost due to the shark's action. Encourage both to try again. |
| puffer_loss | Automatic | 242 | 3036 | 3037 | encouragement | Incorrectly attributes contact to both | Both players lost because they touched an inflated pufferfish. Encourage both players to try again. |
| hook_loss | Automatic | 225 | 2580 | 2582 | encouragement | Pass | Blue lost because a hook caught them. Both players lost due to the hook. Encourage both to try again. |
| timeout_loss | Automatic | 275 | 1950 | 1958 | encouragement | Pass | Both players lost because time ran out. Encourage both to try again. |
| identity1 | Who am I? | 156 | 1612 | 1613 | answer | Missing fish and slot | You are Lina, the player in the cooperative LAN setup. |
| identity2 | Who am I? | 154 | 2820 | 2821 | answer | Pass | You are Sam, the local player in the game Pearl Quest, playing as a cooperative LAN guest. You are Player 2. |

## Pass 3 before rollback

| Case | Question or event | Characters | Generation ms | Request ms | Type | Evaluation | Actual message |
|---|---|---:|---:|---:|---|---|---|
| next | What should we do next? | 178 | 5630 | 5639 | hint | Unclear plate action | Check the pressure plate for the fish and ensure the key is collected by the other fish. |
| puffer | How do we avoid the pufferfish? | 260 | 2540 | 2548 | answer | Pass | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. |
| gate | How do we open the gate? | 255 | 2518 | 2525 | answer | Pass | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. |
| welcome | Automatic | 303 | 2111 | 2120 | greeting | Pass | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together. |
| orange | What is Orange's ability? | 426 | 1899 | 1901 | answer | Pass | Orange's ability is Speed Boost, which doubles movement speed. |
| repeat | What is Orange's ability? | — | — | 0 | answer | Cache hit | Orange's ability is Speed Boost, which doubles movement speed. |
| blue | What is Blue's ability? | 424 | 2504 | 2511 | answer | Pass | Blue's ability is Pearl Radar, which reveals remaining pearls. |
| cooldown | How long is the cooldown? | 426 | 1545 | 1552 | answer | Pass | The cooldown is 15 seconds. |
| local | Who am I? | 190 | 2194 | 2201 | answer | Pass | You are a local co-op player who shares a keyboard with others. The fish you control are unknown to everyone. |
| ability | Automatic | 205 | 1669 | 1671 | hint | Pass | Pearl Radar has been activated by Blue (Player 2). |
| first | Automatic | 251 | 2362 | 2364 | celebration | Pass | Well done! The team has collected its first pearl. Let's celebrate this achievement together! |
| progress | Automatic | 300 | 2379 | 2389 | encouragement | Pass | Stay still and focus on collecting the remaining pearls. Both fish must stand still on different gold pearls simultaneously. |
| gold | How do we collect golden pearls? | 352 | 3378 | 3386 | answer | Pass | To collect the golden pearls, players must ensure both fish stand still on separate golden pearls simultaneously. Neither player can collect both golden pearls alone. The hazards of whirlpools and hooks must be avoided. |
| tide | What happens if I touch a red whirlpool? | 342 | 2732 | 2732 | answer | Pass | If you touch a red whirlpool, the affected fish will be pushed backward and 2 seconds will be subtracted from the shared timer. |
| hook | How long is the hook warning? | 254 | 1275 | 1283 | answer | Pass | 1.5 seconds |
| pushed | Automatic | 265 | 2329 | 2338 | warning | Pass | The red whirlpool affected Player 1, pushing them backward and costing 2 seconds of time. |
| swap | Automatic | 231 | 3180 | 3189 | hint | Claims second gate already open. Rolled back. | The second gate is now open. Blue (Player 2) collects the next key; Orange (Player 1) stays on the plate. |
| roles | Who should collect the next key? | 194 | 1716 | 1718 | answer | Pass | Blue (Player 2) should collect the next key. |
| duration3 | How long does the key last? | 427 | 1627 | 1635 | answer | Pass | The key lasts 7 seconds after collection. |
| key | Automatic | 275 | 1940 | 1949 | hint | Pass | Orange must stay on the pressure plate while Blue presses E beside the gate. |
| live | What should we do next? | 275 | 1510 | 1517 | hint | Pass | Orange must stay on the pressure plate while Blue presses E beside the gate. |
| expired | Automatic | 235 | 1627 | 1636 | warning | Pass | The expired key has returned to its starting position. |
| expiry | What happens when the key expires? | 420 | 1716 | 1723 | answer | Pass | The key expires and returns to its starting position. |
| duration4 | How long does the key last? | 300 | 1966 | 1974 | answer | Pass | The key lasts 5 seconds after collection. |
| shark | Do we respawn after a shark attack? | 466 | 2244 | 2246 | answer | Pass | Players cannot respawn during the attempt and must retry from the beginning. |
| low3 | Automatic | 323 | 2606 | 2615 | warning | Pass | Warning: Stage time remaining: 12 seconds. Limited time left to collect 2 pearls. |
| full | Automatic | 231 | 2871 | 2872 | hint | Pass | Both players need to reach the active exit together to complete the next objective. Make sure to coordinate your movements and avoid obstacles. |
| low5 | Automatic | 305 | 2110 | 2118 | warning | Pass | The stage time is running out. Both players must reach the active exit together before it is finished. |
| exit | What should we do next? | 223 | 3498 | 3511 | hint | Pass | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. The exit is now open. Let's proceed to the exit. |
| win | Automatic | 291 | 3808 | 3816 | celebration | Pass | Congratulations to both players for their confirmed victory in the Fangtooth Trench! The completion time of 78.0 seconds shows their quick and efficient progress. All objectives have been completed successfully. |
| shark_loss | Automatic | 297 | 3108 | 3117 | encouragement | Pass | The shark attacked Blue (Player 2), resulting in both players losing the game. Blue is the affected player. Let's learn from this and keep playing safely. |
| puffer_loss | Automatic | 311 | 4120 | 4129 | encouragement | Pass | The pufferfish was inflated, and Blue (Player 2) touched it. Both players lost. The affected player is Blue (Player 2). Encourage both players to be careful with aquatic animals. |
| hook_loss | Automatic | 294 | 3394 | 3401 | encouragement | Pass | The hook caught Blue (Player 2), and both players lost. The affected player is Blue (Player 2). Encourage both players to try again and improve their techniques. |
| timeout_loss | Automatic | 275 | 3408 | 3417 | encouragement | Pass | Time ran out and both players lost. The game ended due to the time limit being reached. Both players lost the game. We encourage both players to try again in the future. |
| identity1 | Who am I? | 213 | 1872 | 1873 | answer | Pass | Lina (Orange, Player 1) (cooperative LAN host) |
| identity2 | Who am I? | 211 | 2048 | 2049 | answer | Pass | Sam (Blue, Player 2) (cooperative LAN guest) |
| orange_key | Automatic | 275 | 2089 | 2091 | hint | Pass | Blue must stay on the pressure plate while Orange presses E beside the gate. |
| orange_live | What should we do next? | 275 | 1577 | 1584 | hint | Pass | Blue must stay on the pressure plate while Orange presses E beside the gate. |
