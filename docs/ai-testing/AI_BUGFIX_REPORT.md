# Pearl Quest - Ocean Guide bug fixes

18 December 2026 - `role-ai-interation` - Godot 4.7.2 stable - NobodyWho 13.0.0 - local Qwen3-1.7B-Q4_K_M GGUF, CPU requested, four inference threads.

## Findings and changes

1. **Stage 4.** Stage selection recognized only numbered "stage" phrases. Broad hints and stage facts mixed victory and gate requirements. The service now recognizes level/stage, number words and ordinals. Gate actions receive only the relevant roles, position, E and duration. Victory retains the five pearls, gate and joint exit. The model answered all three gate cases without pearls and gave all three victory objectives separately.
2. **Stage 3.** The generic gate path bypassed the live assignment and JSON validity alone allowed reversed roles. The gate plan checks closed gates, the existing previous-opener rule, active key and plate. The first opener must hold the second plate. The opposite color collects the seven-second key and presses E. Companion gate actions use the same plan. Validation checks named roles, a single E instruction, location and duration, rejects pearl conditions and allows one regeneration. No replacement answers are supplied.
3. **Layout.** The fixed 380 x 450 panel and 220-pixel minimum scroller consumed too much of the board. The panel and bubble wrap widths now follow the logical viewport. Padding and spacing are smaller. The guest panel sits on the left to keep the right side clear. Theme, fonts, bubbles, scroll and controls remain. Headless bounds checks covered 640 x 360, 960 x 540, 1280 x 720 and 1920 x 1080 on each peer. The panel measured 340 x 374.4 at 1280 x 720.
4. **Pause.** Text focus blocked only local input. The host now tracks guide users by slot and authenticates reliable guest requests against membership and stage round. Ordered reliable snapshots carry the users and pause state on every change. Existing simulation and prediction guards stop both clocks, in-flight motion, shark, ability and key timers, and the shared tide age driving hooks, whirlpools and puffers. The tree keeps processing RPCs, UI and inference. Only the last release resumes play or waiting at the exit. Manual pause excludes guide access and cannot toggle an active guide pause. Attempts, navigation and disconnects clear ownership. The UI shows a partner notice instead of the manual sheet, waits for confirmation to send and cancels on close. Hints distinguish guide pause from manual pause.
5. **Intermittent failures.** The 10 s deadline covered loading and inference, and busy cleanup depended on a later callback. Automatic messages also blocked submission. Loading and each generation now have separate 30 s wall-clock limits. Timed-out workers are retired, late results are isolated by job and ID, and a player request cancels and drains an active event before starting. Loading failure, timeout, null stream/completion, malformed JSON, schema/type and gate failures have diagnostics. Thinking prefixes and fenced JSON are handled before strict two-field validation. Only validated NobodyWho output enters the existing cache. Exhausted attempts leave an empty response and a visible system error.

## Files and physical lines

| Modified file | HEAD | Working tree |
|---|---:|---:|
| ai/core/HintEngine.gd | 86 | 86 |
| ai/core/OceanEvents.gd | 347 | 347 |
| ai/prompts/OceanPrompt.gd | 84 | 149 |
| ai/ui/OceanGuideUI.gd | 393 | 387 |
| autoload/AIService.gd | 343 | 318 |
| autoload/GameManager.gd | 622 | 643 |
| autoload/NetworkManager.gd | 531 | 552 |
| gameplay/Game.gd | 649 | 649 |
| tests/AIIntegration.gd | 177 | 292 |

New files are `tests/AIPause.gd` (101 lines), `tests/AIPause.tscn` (inherited game scene) and `docs/ai-testing/AI_BUGFIX_REPORT.md`. Tracked diff before staging is 9 files, +431 / -240. Untracked additions are excluded by Git. No README changes, staging, commits, merges or pushes. Raw logs stayed under Windows TEMP.

## Reproduction and results

PowerShell from the project root. Log redirections to TEMP omitted. Run the last two commands concurrently in separate shells with host first.

```powershell
$g="$HOME/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
& $g --headless --path . res://tests/AIIntegration.tscn -- quick
& $g --headless --path . --log-file "$env:TEMP/pqsmoke2.godot" res://tests/AISmokeTest.tscn --quit-after 3
& $g --headless --path . --log-file "$env:TEMP/pqgame2.godot" res://tests/GameSmoke.tscn
& $g --headless --path . --log-file "$env:TEMP/pqfinal.godot" res://tests/AIIntegration.tscn
& $g --headless --path . --log-file "$env:TEMP/pqmatrix.godot" res://tests/AIIntegration.tscn -- matrix
& $g --headless --path . --log-file "$env:TEMP/pqload.godot" res://tests/AIIntegration.tscn -- load_timeout
& $g --headless --path . --log-file "$env:TEMP/pqlive2.godot" res://tests/AIIntegration.tscn -- live
& $g --headless --path . --log-file "$env:TEMP/pqnet4h.log" res://tests/AIPause.tscn -- host
& $g --headless --path . --log-file "$env:TEMP/pqnet4g.log" res://tests/AIPause.tscn -- guest
```

- **Baseline quick FAIL.** First question timed out at 9,997 ms even after preloading. The stopped generation returned at 10,541 ms. The two warm questions succeeded.
- **AI smoke PASS** 26/26. **Gameplay smoke PASS** zero failures after rerunning with permission to write the isolated save fixture. The sandboxed run failed 19 checks. Sandboxed Godot also logged a Windows certificate-store warning. Inference was local.
- **Full integration PASS** 132 checks, 47 logged cases. Includes companion delivery, cache hit and expiry, rate limit, key expiry, identity isolation (Lina/Orange/host and Sam/Blue/guest), invalid and wrapped JSON, 100 ms forced generation timeout and recovery, player preemption, close during inference and stale reply suppression.
- **Matrix PASS** 30 checks with independent semantic checks, uncached Stage 4 at 0/2/5 pearls, separate victory, both Stage 3 opener orders for each LAN slot, wrong-role/duration and double-E negatives. Slot fixtures use ENet with polling disabled. Earlier prompt trials omitted roles or added a second E action. An early test also matched "press" in "pressure". The action check now locates the verb after the key and independently counts E instructions.
- **Load timeout PASS** with 1 ms injected deadline, then model creation in 2,141 ms and a valid answer after 10,378 ms generation. **Live PASS** invoked the existing AILiveTest on a running Stage 4 outside chat. The timer moved from 90 to 73.52 s.
- **Two-process ENet PASS** 16 checks per peer on loopback. Both peers entered the authored Stage 4 with an active move, ability, key and shark. Complete snapshots remained unchanged across a pause. Tests also covered host, guest, overlapping and simultaneous opens, partner notice, guest inference under pause, last-release resume, manual pause, retry and guest disconnect. The first run caught a host panel lingering on retry. Closing on the state signal fixed it.
- **git diff --check PASS**.

## Measured latency

The full run loaded in 898 ms and took 6,419 ms for the first generation. Warm generation median was 2810.5 ms across 44 completed generations before the recovery probe (range 1,587 to 7,735 ms). This excludes the first generation, cache hit, cancellation and timeout/reload tests. The repeat was a 0 ms cache hit. Some runs overlapped other Godot processes, so timings include contention. Cold means a fresh process, with OS file caching possible.

The separate matrix loaded in 1,752 ms and generated its first answer in 12,040 ms. The connected guest loaded in 1,949 ms and generated in 12,661 ms. The live scene took 2,028 ms plus 14,314 ms. The 30 s generation budget gives roughly twice that slowest observed first generation. Loading has its own conservative 30 s allowance for slower storage. A regeneration can use a second generation budget.

The full suite started before the final countdown-intent refinement, null diagnostic cleanup and live harness adjustment. The standalone matrix, AI smoke and paired run exercised the updated scripts. The live harness used the authored level after a synthetic grid ended play prematurely.

## Limits and manual verification

These are finite local samples. Semantic checks use English phrases and word order, so a valid paraphrase may be rejected or an unexpected contradiction missed. Current-status and unrelated answers have less semantic coverage than gate actions. A native operation may finish after its deadline. Its result cannot publish into a newer job. Null native returns were not independently induced. The model can still fail after retry. LAN round-trip latency applies before guest requests are confirmed.

1. On two machines, open Stage 4 with a key and ability active near hazards. Open each chat and both together. Confirm the partner notice, frozen board, readable wrapping, focus, scrolling, Send and X in windowed and fullscreen modes. Verify the blue view visually at the target DPI.
2. Ask about the gate at zero, partial and full pearls, then ask how to win. On Stage 3 alternate first openers and ask each peer who takes the next key. Check the previous opener stays on the plate.
3. Close one chat mid-answer, then the other. Check resume, Esc, retry, stage selection and reconnect. Repeat with host shutdown, guest shutdown and delayed Wi-Fi. Check for stale bubbles and time jumps. Physical keyboard H input, rendered appearance, packet loss and separate-machine behavior still need manual review.
