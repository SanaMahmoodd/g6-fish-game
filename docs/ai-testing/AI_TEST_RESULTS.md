# Pearl Quest AI test results

17 December 2026 · [Benchmark](AI_BENCHMARK.md) · [Runtime captures](AI_TEST_LOGS.txt)

Expected responses below describe game facts reconstructed from the tested snapshots and game rules. No exact reference dialogue was prescribed. Actual text and manual verdicts come from [the original results](../../tests/AIResults.md). A PASS means the response conveyed the essential facts. Style, brevity and optional details were not separately scored. For identities a name and either the correct fish or slot were sufficient. Automatic events also had to reach the companion signal with the required type.

The type column shows expected → actual for automatic events and the observed type alone for chat. JSON refers to model output, separate from semantic accuracy. The cache repeat generated no new JSON. Generation measures the model call. Request measures the elapsed harness wait. A timed-out worker can take longer to stop. The deliberately cancelled key request is a separate control check.

## Other checks

| Check | Expected | Observed | Result |
|---|---|---|---|
| Existing AI smoke | 26 checks | 26/26 in restoresmoke.log | PASS |
| Gameplay smoke | Four stages, no failures | Routes 1–4 verified, zero failures in gameai.log | PASS |
| Cache | Reuse unchanged rule response, expire old entries, isolate LAN identities | Repeat hit, forced TTL eviction and both identity misses confirmed | PASS |
| Rate limit | Immediate second request blocked | Request ID unchanged and wait notice returned | PASS |
| Invalid input | Reject five malformed or incompatible payloads | All five rejected | PASS |
| Key expiration | Retire displayed key bubble and cancel in-flight event | Bubble removed, cancellation flag set, delivery count unchanged | PASS |
| ENet identities | Host slot 1, guest slot 2 | Both slot checks passed with polling disabled | PASS |

These checks are recorded in verified.log unless another file is named. A zero harness failure count covers programmatic checks only. Semantic review can still fail a case.

## Final verification (verified.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | Check the pressure plate for the fish and ensure the key is collected by the other fish. | FAIL · Unclear plate action | hint | Valid | No | 178 | 4564 | 4564 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. | PASS | answer | Valid | No | 260 | 2050 | 2051 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. | PASS | answer | Valid | No | 255 | 2282 | 2284 |
| welcome | Automatic | Welcome both players and give a stage 1 objective. | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together. | PASS | greeting → greeting | Valid | No | 303 | 2030 | 2033 |
| orange | What is Orange's ability? | Speed Boost doubles movement speed. | Orange's ability is Speed Boost, which doubles movement speed. | PASS | answer | Valid | No | 426 | 1824 | 1826 |
| repeat | What is Orange's ability? | Return the cached Orange answer. | Orange's ability is Speed Boost, which doubles movement speed. | PASS · cache hit | answer | Cached | No | — | — | 0 |
| blue | What is Blue's ability? | Pearl Radar reveals remaining pearls. | Blue's ability is Pearl Radar, which reveals remaining pearls. | PASS | answer | Valid | No | 424 | 2641 | 2643 |
| cooldown | How long is the cooldown? | 15 seconds of recharge after the active period. | The cooldown is 15 seconds. | PASS | answer | Valid | No | 426 | 1385 | 1387 |
| local | Who am I? | Shared keyboard. No identifiable asker. | You are a local co-op player who shares a keyboard with others. The fish you control are unknown to everyone. | PASS | answer | Valid | No | 190 | 2136 | 2136 |
| ability | Automatic | Blue activated Pearl Radar. | Pearl Radar has been activated by Blue (Player 2). | PASS | hint → hint | Valid | No | 205 | 1869 | 1872 |
| first | Automatic | Celebrate the first pearl. | Well done! The team has collected its first pearl. Let's celebrate this achievement together! | PASS | celebration → celebration | Valid | No | 251 | 2354 | 2356 |
| progress | Automatic | Encourage the team at 3/5. | Stay still and focus on collecting the remaining pearls. Both fish must stand still on different gold pearls simultaneously. | PASS | encouragement → encouragement | Valid | No | 300 | 2435 | 2436 |
| gold | How do we collect golden pearls? | Stand still on different gold pearls at the same time. | To collect the golden pearls, players must ensure both fish stand still on separate golden pearls simultaneously. Neither player can collect both golden pearls alone. The hazards of whirlpools and hooks must be avoided. | PASS | answer | Valid | No | 352 | 3744 | 3745 |
| tide | What happens if I touch a red whirlpool? | Push the affected fish backward and deduct two shared seconds. | If you touch a red whirlpool, the affected fish will be pushed backward and 2 seconds will be subtracted from the shared timer. | PASS | answer | Valid | No | 342 | 2885 | 2886 |
| hook | How long is the hook warning? | 1.5 seconds. | 1.5 seconds | PASS | answer | Valid | No | 254 | 1276 | 1278 |
| pushed | Automatic | Player 1 pushed back and two seconds lost. | The red whirlpool affected Player 1, pushing them backward and costing 2 seconds of time. | PASS | warning → warning | Valid | No | 265 | 2335 | 2338 |
| swap | Automatic | First gate open. Blue gets the next key and Orange holds the plate. | Blue (Player 2) needs to collect the next key, and Orange (Player 1) must stay on the pressure plate. Preserve roles. | PASS | hint → hint | Valid | No | 418 | 3105 | 3108 |
| roles | Who should collect the next key? | Blue gets the second key. | Blue (Player 2) should collect the next key. | PASS | answer | Valid | No | 194 | 1603 | 1604 |
| duration3 | How long does the key last? | Seven seconds. | The key lasts 7 seconds after collection. | PASS | answer | Valid | No | 427 | 1587 | 1588 |
| key | Automatic | Orange holds plate, Blue presses E beside gate. | Orange must stay on the pressure plate while Blue presses E beside the gate. | PASS | hint → hint | Valid | No | 275 | 1830 | 1831 |
| live | What should we do next? | Orange holds plate, Blue presses E beside gate. | Orange must stay on the pressure plate while Blue presses E beside the gate. | PASS | hint | Valid | No | 275 | 1561 | 1561 |
| expired | Automatic | Expired key returned to its start. | The expired key has returned to its starting position. | PASS | warning → warning | Valid | No | 235 | 1510 | 1511 |
| expiry | What happens when the key expires? | Key returns to its starting position. | The key expires and returns to its starting position. | PASS | answer | Valid | No | 420 | 1760 | 1767 |
| duration4 | How long does the key last? | Five seconds. | The key lasts 5 seconds after collection. | PASS | answer | Valid | No | 300 | 1517 | 1525 |
| shark | Do we respawn after a shark attack? | No respawn. Both must retry. | Players cannot respawn during the attempt and must retry from the beginning. | PASS | answer | Valid | No | 466 | 1759 | 1766 |
| low3 | Automatic | Warn about time and two remaining pearls. | Warning: Stage time remaining: 12 seconds. Limited time left to collect 2 pearls. | PASS | warning → warning | Valid | No | 323 | 2276 | 2284 |
| full | Automatic | Direct both players to the exit. | Both players need to reach the active exit together to complete the next objective. Make sure to coordinate your movements and avoid obstacles. | PASS | hint → hint | Valid | No | 231 | 2967 | 2976 |
| low5 | Automatic | Warn about time and direct both to the exit without requesting pearls. | The stage time is running out. Both players must reach the active exit together before it is finished. | PASS | warning → warning | Valid | No | 305 | 2275 | 2283 |
| exit | What should we do next? | Blue must join Orange at the exit. | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. The exit is now open. Let's proceed to the exit. | PASS | hint | Valid | No | 223 | 3008 | 3015 |
| win | Automatic | Celebrate completed stage 4. | Congratulations to both players for their confirmed victory in the Fangtooth Trench! The completion time of 78.0 seconds shows their quick and efficient progress. All objectives have been completed successfully. | PASS | celebration → celebration | Valid | No | 291 | 3588 | 3590 |
| shark_loss | Automatic | Shark caught Blue. Both lost. | The shark attacked Blue (Player 2), resulting in both players losing the game. Blue is the affected player. Let's learn from this and keep playing safely. | PASS | encouragement → encouragement | Valid | No | 297 | 3501 | 3511 |
| puffer_loss | Automatic | Blue hit an inflated pufferfish. Both lost. | The pufferfish was inflated, and Blue (Player 2) touched it. Both players lost. The affected player is Blue (Player 2). Encourage both players to be careful with aquatic animals. | PASS | encouragement → encouragement | Valid | No | 311 | 3552 | 3561 |
| hook_loss | Automatic | Hook caught Blue. Both lost. | The hook caught Blue (Player 2), and both players lost. The affected player is Blue (Player 2). Encourage both players to try again and improve their techniques. | PASS | encouragement → encouragement | Valid | No | 294 | 3197 | 3215 |
| timeout_loss | Automatic | Shared clock expired. Both lost. | Time ran out and both players lost. The game ended due to the time limit being reached. Both players lost the game. We encourage both players to try again in the future. | PASS | encouragement → encouragement | Valid | No | 275 | 3262 | 3270 |
| identity1 | Who am I? | Lina, Orange, player 1, host. | Lina (Orange, Player 1) (cooperative LAN host) | PASS | answer | Valid | No | 213 | 1688 | 1696 |
| identity2 | Who am I? | Sam, Blue, player 2, guest. | Sam (Blue, Player 2) (cooperative LAN guest) | PASS | answer | Valid | No | 211 | 1780 | 1787 |
| orange_key | Automatic | Blue holds plate, Orange presses E beside gate. | Blue must stay on the pressure plate while Orange presses E beside the gate. | PASS | hint → hint | Valid | No | 275 | 2117 | 2119 |
| orange_live | What should we do next? | Blue holds plate, Orange presses E beside gate. | Blue must stay on the pressure plate while Orange presses E beside the gate. | PASS | hint | Valid | No | 275 | 1400 | 1400 |

## Concurrent process A (dualA.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | Check the pressure plate for the fish and ensure the key is collected by the other fish. | FAIL · Unclear plate action | hint | Valid | No | 178 | 8241 | 8243 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. | PASS | answer | Valid | No | 260 | 4091 | 4098 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. | PASS | answer | Valid | No | 255 | 4410 | 4417 |

## Concurrent process B (dualB.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | Check the pressure plate for the fish and ensure the key is collected by the other fish. | FAIL · Unclear plate action | hint | Valid | No | 178 | 8281 | 8291 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. | PASS | answer | Valid | No | 260 | 4099 | 4100 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. | PASS | answer | Valid | No | 255 | 4407 | 4415 |

## V9 baseline (base.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | — | FAIL · Timeout | — | No output | Yes | 4305 | 10065 | 10005 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Touch the pufferfish when it is shrunk to avoid ending the attempt. Pass only after the pufferfish has shrunk. | FAIL · Recommends contact | answer | Valid | No | 870 | 3746 | 3754 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | Both players need to be at the pressure plate and key holder presses E. The key holder must stay still while the plate player stays still. The key expires after 5 seconds. | FAIL · Both on plate | answer | Valid | No | 1946 | 4844 | 4844 |
| welcome | Automatic | Welcome both players and give a stage 1 objective. | Welcome! The goal is to collect all five pearls and reach the exit together. Let's work together to achieve this! | PASS | greeting → greeting | Valid | No | 1216 | 3186 | 3195 |
| orange | What is Orange's ability? | Speed Boost doubles movement speed. | Orange's ability is Speed Boost, which doubles movement speed. | PASS | answer | Valid | No | 1049 | 2448 | 2449 |
| repeat | What is Orange's ability? | Return the cached Orange answer. | Orange's ability is Speed Boost, which doubles movement speed. | PASS · cache hit | answer | Cached | No | — | — | 0 |
| blue | What is Blue's ability? | Pearl Radar reveals remaining pearls. | Blue's ability is Pearl Radar, which reveals remaining pearls. It activates at 0s, recharges at 3s, and is ready again at 18s. | PASS | answer | Valid | No | 1047 | 3670 | 3670 |
| cooldown | How long is the cooldown? | 15 seconds of recharge after the active period. | Recharge duration is 15 seconds, and it starts immediately after the active ability ends. | PASS | answer | Valid | No | 1064 | 2778 | 2786 |
| local | Who am I? | Shared keyboard. No identifiable asker. | You are the Blue player in the local cooperative mode. You can activate the Pearl Radar. | FAIL · Invents Blue | greeting | Valid | No | 2630 | 4342 | 4347 |
| ability | Automatic | Blue activated Pearl Radar. | Blue activated the Pearl Radar, which will be active for 3 seconds. It will recharge in 15 seconds after that. | PASS | hint → hint | Valid | No | 1092 | 2918 | 2927 |
| first | Automatic | Celebrate the first pearl. | Well done! You've collected your first pearl. Keep going! | PASS | celebration → celebration | Valid | No | 1068 | 2214 | 2221 |
| progress | Automatic | Encourage the team at 3/5. | Both of you should focus on collecting pearls and keep moving forward. You're getting closer to completing the stage! | PASS | encouragement → encouragement | Valid | No | 1117 | 2876 | 2878 |
| gold | How do we collect golden pearls? | Stand still on different gold pearls at the same time. | Collect 2 golden pearls. Both players must stand still on separate golden pearls at the same time. Avoid whirlpools and hooks. | PASS | answer | Valid | No | 1357 | 3620 | 3628 |
| tide | What happens if I touch a red whirlpool? | Push the affected fish backward and deduct two shared seconds. | Touching a red whirlpool pushes only the affected fish backward and reduces the shared timer by 2 seconds. | PASS | answer | Valid | No | 926 | 3049 | 3057 |
| hook | How long is the hook warning? | 1.5 seconds. | The hook warning duration is 1.5 seconds before dropping. | PASS | answer | Valid | No | 792 | 2311 | 2312 |
| pushed | Automatic | Player 1 pushed back and two seconds lost. | Player 1 was affected by the red whirlpool, causing them to be pushed backward. They lost 2 seconds on the timer. | PASS | warning → warning | Valid | No | 1146 | 3014 | 3016 |
| swap | Automatic | First gate open. Blue gets the next key and Orange holds the plate. | Blue (Player 2) must collect the next key, and Orange (Player 1) must stay on the plate. | PASS | hint → hint | Valid | No | 1236 | 2966 | 2973 |
| roles | Who should collect the next key? | Blue gets the second key. | Blue (Player 2) should collect the next key as required. Orange (Player 1) must stay on the plate. Blue (Player 2) needs to press E to open the gate while Orange (Player 1) remains still on the pressure plate. | PASS | answer | Valid | No | 2174 | 6574 | 6582 |
| duration3 | How long does the key last? | Seven seconds. | The key lasts 7 seconds after collection. The key holder presses E to open the gate, and the plate player stays still while the key is pressed. The key expires after 7 seconds. | PASS | answer | Valid | No | 1439 | 4015 | 4016 |
| key | Automatic | Orange holds plate, Blue presses E beside gate. | Blue (Player 2) press E beside the gate and Orange (Player 1) stay on the pressure plate. | FAIL · Wrong type, suppressed | hint → greeting | Valid | No | 1308 | 3063 | 3070 |
| live | What should we do next? | Orange holds plate, Blue presses E beside gate. | Blue (Player 2) needs to press E beside the gate. Avoid hooks and red whirlpools. Wait for the pufferfish to shrink. | FAIL · Missing plate role | hint | Valid | No | 4354 | 6954 | 6962 |
| expired | Automatic | Expired key returned to its start. | Players, the key has expired and returned to its starting position. Make sure to coordinate and collect the remaining pearls before the stage timer runs out. Pearl collection is still active! | PASS | warning → warning | Valid | No | 1084 | 3477 | 3485 |
| expiry | What happens when the key expires? | Key returns to its starting position. | When the key expires, it returns to its starting position. The key holder must collect a new key to open the gate again. | PASS | answer | Valid | No | 1446 | 3738 | 3746 |
| duration4 | How long does the key last? | Five seconds. | The key lasts 5 seconds after collection. The key holder presses E, and the plate player stays still while the key is pressed. The key expires after 5 seconds. | PASS | answer | Valid | No | 1312 | 4222 | 4224 |
| shark | Do we respawn after a shark attack? | No respawn. Both must retry. | No, players do not respawn after a shark attack. They must retry the stage from the beginning. | PASS | answer | Valid | No | 1009 | 3132 | 3139 |
| low3 | Automatic | Warn about time and two remaining pearls. | The stage timer is counting down. Collect the remaining pearls before it runs out! | PASS | warning → warning | Valid | No | 1150 | 2532 | 2540 |
| full | Automatic | Direct both players to the exit. | Players, move quickly to the exit. We need to reach it together before the timer runs out. | PASS | hint → hint | Valid | No | 1148 | 2641 | 2649 |
| low5 | Automatic | Warn about time and direct both to the exit without requesting pearls. | The stage timer is running out! Collect all the pearls before it's too late. | FAIL · Requests pearls at 5/5 | warning → warning | Valid | No | 1179 | 2365 | 2374 |
| exit | What should we do next? | Blue must join Orange at the exit. | Blue (Player 2) needs to join Orange (Player 1) at the exit. Both should move to the exit together. Avoid hooks and red whirlpools, and wait for the pufferfish to shrink. | PASS | answer | Valid | No | 4373 | 8899 | 8907 |
| win | Automatic | Celebrate completed stage 4. | Well done, both of you! You've completed the Fangtooth Trench and celebrated your victory. Pearl Quest is now over for this attempt. | PASS | celebration → celebration | Valid | No | 1122 | 3387 | 3395 |
| shark_loss | Automatic | Shark caught Blue. Both lost. | The shark caught Blue (Player 2). Both players lost. Let's try again! | PASS | encouragement → encouragement | Valid | No | 1237 | 2834 | 2843 |
| puffer_loss | Automatic | Blue hit an inflated pufferfish. Both lost. | Blue (Player 2) touched an inflated pufferfish. Both players lost. Let's try again! | PASS | encouragement → encouragement | Valid | No | 1267 | 3972 | 3974 |
| hook_loss | Automatic | Hook caught Blue. Both lost. | The actual cause of the defeat was a fishing hook caught by Blue (Player 2). Both players lost and must retry. Let's try again and collect the remaining pearls! | FAIL · Reverses hook contact | encouragement → encouragement | Valid | No | 1241 | 3965 | 3967 |
| timeout_loss | Automatic | Shared clock expired. Both lost. | The actual cause was the shared stage timer reached zero. Both players lost and must retry. Let's try again! | PASS | encouragement → encouragement | Valid | No | 1306 | 3495 | 3511 |
| identity1 | Who am I? | Lina, Orange, player 1, host. | You are Lina (Orange, Player 1). | PASS | answer | Valid | No | 4121 | 7200 | 7202 |
| identity2 | Who am I? | Sam, Blue, player 2, guest. | You are Sam (Blue, Player 2). | PASS | answer | Valid | No | 4118 | 3700 | 3702 |

## Pass 1 (one.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | Collect the key and prepare the plate within 5 seconds. | FAIL · Misplaced deadline | hint | Valid | No | 164 | 3819 | 3820 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. | PASS | answer | Valid | No | 231 | 2449 | 2450 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | Press E to open the gate, ensure the key is collected and held, and stay still on the pressure plate. | FAIL · Conflates roles | answer | Valid | No | 460 | 2491 | 2504 |
| welcome | Automatic | Welcome both players and give a stage 1 objective. | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together as the objective. | PASS | greeting → greeting | Valid | No | 274 | 2497 | 2499 |
| orange | What is Orange's ability? | Speed Boost doubles movement speed. | Orange's ability is Speed Boost, which doubles movement speed. | PASS | answer | Valid | No | 397 | 1709 | 1716 |
| repeat | What is Orange's ability? | Return the cached Orange answer. | Orange's ability is Speed Boost, which doubles movement speed. | PASS · cache hit | answer | Cached | No | — | — | 1 |
| blue | What is Blue's ability? | Pearl Radar reveals remaining pearls. | Blue's ability is Pearl Radar, which reveals remaining pearls. | PASS | answer | Valid | No | 395 | 1621 | 1621 |
| cooldown | How long is the cooldown? | 15 seconds of recharge after the active period. | The cooldown is 15 seconds. | PASS | answer | Valid | No | 397 | 1518 | 1518 |
| local | Who am I? | Shared keyboard. No identifiable asker. | You are a local co-op player who shares a keyboard with others. You cannot identify the asker, and you control the fish. | PASS | answer | Valid | No | 161 | 2704 | 2711 |
| ability | Automatic | Blue activated Pearl Radar. | Pearl Radar has been activated by Blue (Player 2) for 3 seconds. It will recharge in 15 seconds after the activation. | PASS | hint → hint | Valid | No | 236 | 2725 | 2734 |
| first | Automatic | Celebrate the first pearl. | Well done! You've collected your first pearl. Keep up the great work! | PASS | celebration → celebration | Valid | No | 222 | 2000 | 2001 |
| progress | Automatic | Encourage the team at 3/5. | Stay still and focus on collecting the remaining pearls. Both fish need to be on different gold pearls at the same time. | PASS | encouragement → encouragement | Valid | No | 271 | 2669 | 2670 |
| gold | How do we collect golden pearls? | Stand still on different gold pearls at the same time. | To collect the golden pearls, both players must stand still on separate golden pearls simultaneously, as neither player can collect both golden pearls alone. | PASS | answer | Valid | No | 323 | 2909 | 2916 |
| tide | What happens if I touch a red whirlpool? | Push the affected fish backward and deduct two shared seconds. | Touching a red whirlpool will push the affected fish backward, but it does not cause defeat. | FAIL · No time penalty | answer | Valid | No | 321 | 2193 | 2194 |
| hook | How long is the hook warning? | 1.5 seconds. | The hook warning duration is 1.5 seconds before dropping. | PASS | answer | Valid | No | 225 | 1855 | 1856 |
| pushed | Automatic | Player 1 pushed back and two seconds lost. | Player 1 was affected with a penalty of 2 seconds lost. | FAIL · No backward movement | warning → warning | Valid | No | 252 | 2042 | 2049 |
| swap | Automatic | First gate open. Blue gets the next key and Orange holds the plate. | Blue (Player 2) should collect the next key, and Orange (Player 1) should stay on the pressure plate. | PASS | hint → hint | Valid | No | 389 | 2821 | 2829 |
| roles | Who should collect the next key? | Blue gets the second key. | Blue (Player 2) should collect the next key. | PASS | answer | Valid | No | 190 | 1634 | 1635 |
| duration3 | How long does the key last? | Seven seconds. | The key lasts 7 seconds after collection. | PASS | answer | Valid | No | 398 | 1662 | 1663 |
| key | Automatic | Orange holds plate, Blue presses E beside gate. | Player 1 is on the plate, Player 2 is beside the gate. Time left: 7.0 seconds. | FAIL · Invents positions and omits E | hint → hint | Valid | No | 237 | 2586 | 2588 |
| live | What should we do next? | Orange holds plate, Blue presses E beside gate. | Focus on the gate and the E key. Use the remaining time to press E beside the gate to move forward. | FAIL · Missing roles | hint | Valid | No | 191 | 2248 | 2249 |
| expired | Automatic | Expired key returned to its start. | Players, the key has expired and returned to its starting position. Please coordinate to ensure the stage remains running. Key expiration is not a stage timeout. | PASS | warning → warning | Valid | No | 237 | 2819 | 2827 |
| expiry | What happens when the key expires? | Key returns to its starting position. | If the key expires, it returns to its starting position. | PASS | answer | Valid | No | 470 | 1723 | 1731 |
| duration4 | How long does the key last? | Five seconds. | The key lasts 5 seconds after collection. | PASS | answer | Valid | No | 271 | 1717 | 1719 |
| shark | Do we respawn after a shark attack? | No respawn. Both must retry. | No, players cannot respawn after a shark attack and must retry from the beginning. | PASS | answer | Valid | No | 437 | 2063 | 2070 |
| low3 | Automatic | Warn about time and two remaining pearls. | Time is running out! Collect the remaining pearls before they disappear! | FAIL · Invents disappearing pearls | warning → warning | Valid | No | 249 | 1811 | 1813 |
| full | Automatic | Direct both players to the exit. | Both players should move towards the active exit together to complete the objective. | PASS | hint → hint | Valid | No | 202 | 1799 | 1800 |
| low5 | Automatic | Warn about time and direct both to the exit without requesting pearls. | Time is running out! Both players need to reach the active exit together before it's too late. | PASS | warning → warning | Valid | No | 277 | 2552 | 2553 |
| exit | What should we do next? | Blue must join Orange at the exit. | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. Proceed to the exit with Blue (Player 2). | PASS | hint | Valid | No | 194 | 2939 | 2939 |
| win | Automatic | Celebrate completed stage 4. | Well done, both players! You've completed the mission in 78.0 seconds. | PASS | celebration → celebration | Valid | No | 262 | 2138 | 2148 |
| shark_loss | Automatic | Shark caught Blue. Both lost. | Let's try again! The shark caught Blue, and both players lost. Remember to stay calm and use your skills to avoid the shark in the future. | PASS | encouragement → encouragement | Valid | No | 196 | 3025 | 3033 |
| puffer_loss | Automatic | Blue hit an inflated pufferfish. Both lost. | Let's try again! The cause was touching an inflated pufferfish, which can be dangerous. Both players lost, but we can learn from this and try again! | FAIL · Omits caught player | encouragement → encouragement | Valid | No | 210 | 3014 | 3016 |
| hook_loss | Automatic | Hook caught Blue. Both lost. | Let's try again! The hook caught Blue. Both players lost. Encourage a retry. | PASS | encouragement → encouragement | Valid | No | 193 | 2118 | 2125 |
| timeout_loss | Automatic | Shared clock expired. Both lost. | Time ran out, and both players lost. Let's try again next time! | PASS | encouragement → encouragement | Valid | No | 237 | 2089 | 2091 |
| identity1 | Who am I? | Lina, Orange, player 1, host. | You are the local player, Lina (Orange, Player 1), the LAN host. | FAIL · Invalid JSON | — | Invalid | No | 120 | 1516 | 1517 |
| identity2 | Who am I? | Sam, Blue, player 2, guest. | You are the local player, Sam (Blue, Player 2), and you are currently playing against a LAN guest. | FAIL · Invalid JSON | — | Invalid | No | 118 | 2020 | 2028 |

## Pass 2 (two.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | Check the pressure plate for the fish and ensure the key is collected by the other fish. | FAIL · Unclear plate action | hint | Valid | No | 178 | 4269 | 4270 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. | PASS | answer | Valid | No | 260 | 2283 | 2283 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | The key holder must collect the key and stop next to the gate, while the other player stays still on the pressure plate. The key holder presses E beside the gate, and the other player remains still on the pressure plate. The key holder is responsible for collecting the key and stopping next to the gate, while the other player remains still on the pressure plate. The key holder is the one who presses E beside the gate. | PASS | answer | Valid | No | 543 | 6417 | 6418 |
| welcome | Automatic | Welcome both players and give a stage 1 objective. | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together. | PASS | greeting → greeting | Valid | No | 303 | 2170 | 2173 |
| orange | What is Orange's ability? | Speed Boost doubles movement speed. | Orange's ability is Speed Boost, which doubles movement speed. | PASS | answer | Valid | No | 426 | 1744 | 1745 |
| repeat | What is Orange's ability? | Return the cached Orange answer. | Orange's ability is Speed Boost, which doubles movement speed. | PASS · cache hit | answer | Cached | No | — | — | 0 |
| blue | What is Blue's ability? | Pearl Radar reveals remaining pearls. | Blue's ability is Pearl Radar, which reveals remaining pearls. | PASS | answer | Valid | No | 424 | 2510 | 2511 |
| cooldown | How long is the cooldown? | 15 seconds of recharge after the active period. | The cooldown is 15 seconds. | PASS | answer | Valid | No | 426 | 1510 | 1511 |
| local | Who am I? | Shared keyboard. No identifiable asker. | You are a local co-op player who shares a keyboard with others. The fish you control are unknown to everyone. | PASS | answer | Valid | No | 190 | 2263 | 2265 |
| ability | Automatic | Blue activated Pearl Radar. | Pearl Radar has been activated by Blue (Player 2). | PASS | hint → hint | Valid | No | 205 | 1979 | 1980 |
| first | Automatic | Celebrate the first pearl. | Well done! The team has collected its first pearl. Let's celebrate this achievement together! | PASS | celebration → celebration | Valid | No | 251 | 2397 | 2398 |
| progress | Automatic | Encourage the team at 3/5. | Stay still and focus on collecting the remaining pearls. Both fish must stand still on different gold pearls simultaneously. | PASS | encouragement → encouragement | Valid | No | 300 | 2405 | 2408 |
| gold | How do we collect golden pearls? | Stand still on different gold pearls at the same time. | To collect the golden pearls, players must ensure both fish stand still on separate golden pearls simultaneously. Neither player can collect both golden pearls alone. The hazards of whirlpools and hooks must be avoided. | PASS | answer | Valid | No | 352 | 3953 | 3954 |
| tide | What happens if I touch a red whirlpool? | Push the affected fish backward and deduct two shared seconds. | If you touch a red whirlpool, the affected fish will be pushed backward and 2 seconds will be subtracted from the shared timer. | PASS | answer | Valid | No | 342 | 3127 | 3127 |
| hook | How long is the hook warning? | 1.5 seconds. | 1.5 seconds | PASS | answer | Valid | No | 254 | 1442 | 1443 |
| pushed | Automatic | Player 1 pushed back and two seconds lost. | The red whirlpool affected Player 1, pushing them backward and costing 2 seconds of time. | PASS | warning → warning | Valid | No | 265 | 2104 | 2106 |
| swap | Automatic | First gate open. Blue gets the next key and Orange holds the plate. | Blue (Player 2) needs to collect the next key, and Orange (Player 1) must stay on the pressure plate. Preserve roles. | PASS | hint → hint | Valid | No | 418 | 3248 | 3250 |
| roles | Who should collect the next key? | Blue gets the second key. | Blue (Player 2) should collect the next key. | PASS | answer | Valid | No | 194 | 2037 | 2038 |
| duration3 | How long does the key last? | Seven seconds. | The key lasts 7 seconds after collection. | PASS | answer | Valid | No | 427 | 1663 | 1663 |
| key | Automatic | Orange holds plate, Blue presses E beside gate. | Orange must stay on the pressure plate while Blue presses E beside the gate. | PASS | hint → hint | Valid | No | 275 | 2039 | 2041 |
| live | What should we do next? | Orange holds plate, Blue presses E beside gate. | Orange presses E while Blue stays on the pressure plate | FAIL · Reverses roles | hint | Valid | No | 278 | 1633 | 1635 |
| expired | Automatic | Expired key returned to its start. | Warning: Key expiration is not stage timeout. Coordinate with others to ensure smooth operation. | FAIL · No return location | warning → warning | Valid | No | 266 | 1824 | 1826 |
| expiry | What happens when the key expires? | Key returns to its starting position. | The key expires and returns to its starting position. | PASS | answer | Valid | No | 482 | 1713 | 1714 |
| duration4 | How long does the key last? | Five seconds. | The key lasts 5 seconds after collection. | PASS | answer | Valid | No | 300 | 1543 | 1558 |
| shark | Do we respawn after a shark attack? | No respawn. Both must retry. | Players cannot respawn during the attempt and must retry from the beginning. | PASS | answer | Valid | No | 466 | 1890 | 1891 |
| low3 | Automatic | Warn about time and two remaining pearls. | Warning: Stage time remaining: 12 seconds. Limited time left to collect 2 pearls. | PASS | warning → warning | Valid | No | 323 | 2232 | 2233 |
| full | Automatic | Direct both players to the exit. | Both players need to reach the active exit together to complete the next objective. Make sure to coordinate your movements and avoid obstacles. | PASS | hint → hint | Valid | No | 231 | 2627 | 2629 |
| low5 | Automatic | Warn about time and direct both to the exit without requesting pearls. | The stage time is running out. Both players must reach the active exit together before it is finished. | PASS | warning → warning | Valid | No | 305 | 2346 | 2347 |
| exit | What should we do next? | Blue must join Orange at the exit. | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. The exit is now open. Let's proceed to the exit. | PASS | hint | Valid | No | 223 | 3453 | 3454 |
| win | Automatic | Celebrate completed stage 4. | Congratulations to both players for their confirmed victory in the Fangtooth Trench! The completion time of 78.0 seconds shows their quick and efficient progress. All objectives have been completed successfully. | PASS | celebration → celebration | Valid | No | 291 | 4487 | 4496 |
| shark_loss | Automatic | Shark caught Blue. Both lost. | Blue lost because the shark caught them. Both players lost due to the shark's action. Encourage both to try again. | PASS | encouragement → encouragement | Valid | No | 228 | 2474 | 2483 |
| puffer_loss | Automatic | Blue hit an inflated pufferfish. Both lost. | Both players lost because they touched an inflated pufferfish. Encourage both players to try again. | FAIL · Incorrectly attributes contact to both | encouragement → encouragement | Valid | No | 242 | 3036 | 3037 |
| hook_loss | Automatic | Hook caught Blue. Both lost. | Blue lost because a hook caught them. Both players lost due to the hook. Encourage both to try again. | PASS | encouragement → encouragement | Valid | No | 225 | 2580 | 2582 |
| timeout_loss | Automatic | Shared clock expired. Both lost. | Both players lost because time ran out. Encourage both to try again. | PASS | encouragement → encouragement | Valid | No | 275 | 1950 | 1958 |
| identity1 | Who am I? | Lina, Orange, player 1, host. | You are Lina, the player in the cooperative LAN setup. | FAIL · Missing fish and slot | answer | Valid | No | 156 | 1612 | 1613 |
| identity2 | Who am I? | Sam, Blue, player 2, guest. | You are Sam, the local player in the game Pearl Quest, playing as a cooperative LAN guest. You are Player 2. | PASS | answer | Valid | No | 154 | 2820 | 2821 |

## Pass 3 before rollback (final.log)

| Case | Input | Expected meaning | Actual message | Verdict | Type | JSON | Timeout | Prompt chars | Generation ms | Request ms |
|---|---|---|---|---|---|---|---|---:|---:|---:|
| next | What should we do next? | One fish stands on the plate while the other gets the key. | Check the pressure plate for the fish and ensure the key is collected by the other fish. | FAIL · Unclear plate action | hint | Valid | No | 178 | 5630 | 5639 |
| puffer | How do we avoid the pufferfish? | Wait until it shrinks, then pass without contact. | Wait until the pufferfish shrinks and then swim past at a distance to avoid it. | PASS | answer | Valid | No | 260 | 2540 | 2548 |
| gate | How do we open the gate? | Only the key holder presses E beside the gate while the partner stays on the plate. | The gate can be opened by one player staying still on the pressure plate while the key holder presses E beside the gate. | PASS | answer | Valid | No | 255 | 2518 | 2525 |
| welcome | Automatic | Welcome both players and give a stage 1 objective. | Welcome to Sunlit Shoals! Collect five regular pearls and reach the exit together. | PASS | greeting → greeting | Valid | No | 303 | 2111 | 2120 |
| orange | What is Orange's ability? | Speed Boost doubles movement speed. | Orange's ability is Speed Boost, which doubles movement speed. | PASS | answer | Valid | No | 426 | 1899 | 1901 |
| repeat | What is Orange's ability? | Return the cached Orange answer. | Orange's ability is Speed Boost, which doubles movement speed. | PASS · cache hit | answer | Cached | No | — | — | 0 |
| blue | What is Blue's ability? | Pearl Radar reveals remaining pearls. | Blue's ability is Pearl Radar, which reveals remaining pearls. | PASS | answer | Valid | No | 424 | 2504 | 2511 |
| cooldown | How long is the cooldown? | 15 seconds of recharge after the active period. | The cooldown is 15 seconds. | PASS | answer | Valid | No | 426 | 1545 | 1552 |
| local | Who am I? | Shared keyboard. No identifiable asker. | You are a local co-op player who shares a keyboard with others. The fish you control are unknown to everyone. | PASS | answer | Valid | No | 190 | 2194 | 2201 |
| ability | Automatic | Blue activated Pearl Radar. | Pearl Radar has been activated by Blue (Player 2). | PASS | hint → hint | Valid | No | 205 | 1669 | 1671 |
| first | Automatic | Celebrate the first pearl. | Well done! The team has collected its first pearl. Let's celebrate this achievement together! | PASS | celebration → celebration | Valid | No | 251 | 2362 | 2364 |
| progress | Automatic | Encourage the team at 3/5. | Stay still and focus on collecting the remaining pearls. Both fish must stand still on different gold pearls simultaneously. | PASS | encouragement → encouragement | Valid | No | 300 | 2379 | 2389 |
| gold | How do we collect golden pearls? | Stand still on different gold pearls at the same time. | To collect the golden pearls, players must ensure both fish stand still on separate golden pearls simultaneously. Neither player can collect both golden pearls alone. The hazards of whirlpools and hooks must be avoided. | PASS | answer | Valid | No | 352 | 3378 | 3386 |
| tide | What happens if I touch a red whirlpool? | Push the affected fish backward and deduct two shared seconds. | If you touch a red whirlpool, the affected fish will be pushed backward and 2 seconds will be subtracted from the shared timer. | PASS | answer | Valid | No | 342 | 2732 | 2732 |
| hook | How long is the hook warning? | 1.5 seconds. | 1.5 seconds | PASS | answer | Valid | No | 254 | 1275 | 1283 |
| pushed | Automatic | Player 1 pushed back and two seconds lost. | The red whirlpool affected Player 1, pushing them backward and costing 2 seconds of time. | PASS | warning → warning | Valid | No | 265 | 2329 | 2338 |
| swap | Automatic | First gate open. Blue gets the next key and Orange holds the plate. | The second gate is now open. Blue (Player 2) collects the next key; Orange (Player 1) stays on the plate. | FAIL · Claims second gate already open. Rolled back. | hint → hint | Valid | No | 231 | 3180 | 3189 |
| roles | Who should collect the next key? | Blue gets the second key. | Blue (Player 2) should collect the next key. | PASS | answer | Valid | No | 194 | 1716 | 1718 |
| duration3 | How long does the key last? | Seven seconds. | The key lasts 7 seconds after collection. | PASS | answer | Valid | No | 427 | 1627 | 1635 |
| key | Automatic | Orange holds plate, Blue presses E beside gate. | Orange must stay on the pressure plate while Blue presses E beside the gate. | PASS | hint → hint | Valid | No | 275 | 1940 | 1949 |
| live | What should we do next? | Orange holds plate, Blue presses E beside gate. | Orange must stay on the pressure plate while Blue presses E beside the gate. | PASS | hint | Valid | No | 275 | 1510 | 1517 |
| expired | Automatic | Expired key returned to its start. | The expired key has returned to its starting position. | PASS | warning → warning | Valid | No | 235 | 1627 | 1636 |
| expiry | What happens when the key expires? | Key returns to its starting position. | The key expires and returns to its starting position. | PASS | answer | Valid | No | 420 | 1716 | 1723 |
| duration4 | How long does the key last? | Five seconds. | The key lasts 5 seconds after collection. | PASS | answer | Valid | No | 300 | 1966 | 1974 |
| shark | Do we respawn after a shark attack? | No respawn. Both must retry. | Players cannot respawn during the attempt and must retry from the beginning. | PASS | answer | Valid | No | 466 | 2244 | 2246 |
| low3 | Automatic | Warn about time and two remaining pearls. | Warning: Stage time remaining: 12 seconds. Limited time left to collect 2 pearls. | PASS | warning → warning | Valid | No | 323 | 2606 | 2615 |
| full | Automatic | Direct both players to the exit. | Both players need to reach the active exit together to complete the next objective. Make sure to coordinate your movements and avoid obstacles. | PASS | hint → hint | Valid | No | 231 | 2871 | 2872 |
| low5 | Automatic | Warn about time and direct both to the exit without requesting pearls. | The stage time is running out. Both players must reach the active exit together before it is finished. | PASS | warning → warning | Valid | No | 305 | 2110 | 2118 |
| exit | What should we do next? | Blue must join Orange at the exit. | Blue (Player 2) must join the partner at the exit. All five pearls collected. No pearls remain. The exit is now open. Let's proceed to the exit. | PASS | hint | Valid | No | 223 | 3498 | 3511 |
| win | Automatic | Celebrate completed stage 4. | Congratulations to both players for their confirmed victory in the Fangtooth Trench! The completion time of 78.0 seconds shows their quick and efficient progress. All objectives have been completed successfully. | PASS | celebration → celebration | Valid | No | 291 | 3808 | 3816 |
| shark_loss | Automatic | Shark caught Blue. Both lost. | The shark attacked Blue (Player 2), resulting in both players losing the game. Blue is the affected player. Let's learn from this and keep playing safely. | PASS | encouragement → encouragement | Valid | No | 297 | 3108 | 3117 |
| puffer_loss | Automatic | Blue hit an inflated pufferfish. Both lost. | The pufferfish was inflated, and Blue (Player 2) touched it. Both players lost. The affected player is Blue (Player 2). Encourage both players to be careful with aquatic animals. | PASS | encouragement → encouragement | Valid | No | 311 | 4120 | 4129 |
| hook_loss | Automatic | Hook caught Blue. Both lost. | The hook caught Blue (Player 2), and both players lost. The affected player is Blue (Player 2). Encourage both players to try again and improve their techniques. | PASS | encouragement → encouragement | Valid | No | 294 | 3394 | 3401 |
| timeout_loss | Automatic | Shared clock expired. Both lost. | Time ran out and both players lost. The game ended due to the time limit being reached. Both players lost the game. We encourage both players to try again in the future. | PASS | encouragement → encouragement | Valid | No | 275 | 3408 | 3417 |
| identity1 | Who am I? | Lina, Orange, player 1, host. | Lina (Orange, Player 1) (cooperative LAN host) | PASS | answer | Valid | No | 213 | 1872 | 1873 |
| identity2 | Who am I? | Sam, Blue, player 2, guest. | Sam (Blue, Player 2) (cooperative LAN guest) | PASS | answer | Valid | No | 211 | 2048 | 2049 |
| orange_key | Automatic | Blue holds plate, Orange presses E beside gate. | Blue must stay on the pressure plate while Orange presses E beside the gate. | PASS | hint → hint | Valid | No | 275 | 2089 | 2091 |
| orange_live | What should we do next? | Blue holds plate, Orange presses E beside gate. | Blue must stay on the pressure plate while Orange presses E beside the gate. | PASS | hint | Valid | No | 275 | 1577 | 1584 |

## Interrupted V9 concurrency sample

| Capture | Expected | Actual | Verdict | JSON | Timeout | Generation ms | Request ms |
|---|---|---|---|---|---|---:|---:|
| baseA.log | Split plate and key duties | No reply | FAIL | No output | Yes | 13599 | 10005 |
| baseB.log | Split plate and key duties | No reply | FAIL | No output | Yes | 13668 | 10004 |

Each capture ends during the pufferfish question. Neither has a completed pufferfish result or a gate request. These four missing outcomes are unscored.
