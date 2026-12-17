# Pearl Quest AI final summary

**Recommended for a single-instance university demonstration.** The final run passed 18 of 19 matched chat scenarios and all 16 matched reactions. Both additional Orange-holder checks passed. All 37 completed model replies were valid JSON. No final integration request timed out. Existing AI smoke checks passed 26/26 and the gameplay smoke suite verified routes through all four stages with zero failures.

The one incomplete response asked players to “Check the pressure plate for the fish” without clearly telling one player to stand on it. The direct gate question and live instructions for both key holders were correct. Some reactions still repeat instructions or sound indirect. A five-second key can expire before a busy machine finishes generating a hint.

## Evidence

- [Change log and line counts](AI_CHANGELOG.md) and [implementation patch](AI_CHANGES.diff)
- [Expected facts, generated text and verdicts](AI_TEST_RESULTS.md)
- [Performance and accuracy](AI_BENCHMARK.md)
- [Runtime logs](AI_TEST_LOGS.txt) with 14 Godot logs and 10 PowerShell console captures. Each section begins with its original filename and SHA-256 digest. The text was decoded and combined as UTF-8 with section separators. Console and Godot logs overlap. Do not count them as separate runs. Paths and machine details remain in the captures.

| Capture stem | Run |
|---|---|
| base | Original V9 integration |
| baseA, baseB | Interrupted two-process baseline |
| one, two, final | Optimization passes 1, 2 and 3 before rollback |
| onesmoke, twosmoke, finalsmoke, restoresmoke | AI smoke checks after each pass and rollback |
| dualA, dualB | Revised two-process sample |
| verified | Final single-process verification after rollback |
| gameai | Separate gameplay smoke suite |

## Evidence limits

- The original pre-edit AI smoke run printed 26/26 in the session. Its default log could not be written. No separate baseline smoke file survives. The later four smoke logs are available.
- The concurrent baseline stopped during pufferfish inference after two observed next-step timeouts. No further baseline concurrency outcomes are inferred.
- The integration scene freezes physics, supplies representative GameManager and Grid states and drives events individually. It does not reproduce a full timed playthrough, terminal retry scheduling or every UI interaction. The separate gameplay suite checks game behavior. It does not evaluate every NPC line during those routes.
- ENet roles were selected with controlled names and network polling disabled. No connected LAN match, packet-loss simulation or multi-device latency test was executed. Separate computers may reduce local contention but were not benchmarked.
- The harness and reports capture outputs from prior work. No tests were rerun to create this package. Intermediate source snapshots and a standalone executable V9 checkout are not included. The diff records net changes from the saved working tree. Model outputs and timings may vary on replay.
- The certificate-store error appears at headless startup. The model loaded locally. An intentional malformed parser fixture also produces a warning. These differ from the two actual model JSON failures in pass 1.

## Reproduction commands

Use PowerShell from the project root on the original Windows installation. The project needs Godot 4.7.2, NobodyWho 13.0.0 and the existing GGUF at `ai/models/Qwen_Qwen3-1.7B-Q4_K_M.gguf`. These commands use fresh log paths to preserve the archived evidence.

```powershell
$godot = "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$run = New-Item -ItemType Directory -Path (Join-Path '.godot' ([guid]::NewGuid().ToString()))
& $godot --headless --path . --log-file "$run/smoke.log" --quit-after 3 res://tests/AISmokeTest.tscn
& $godot --headless --path . --log-file "$run/integration.log" --quit-after 32000 res://tests/AIIntegration.tscn
$originalAppData = $env:APPDATA
try {
    $env:APPDATA = (New-Item -ItemType Directory -Path "$run/test-user").FullName
    & $godot --headless --path . --log-file "$run/game.log" --quit-after 12000 res://tests/GameSmoke.tscn
} finally {
    $env:APPDATA = $originalAppData
}
```

For the contention sample, launch both jobs from that same PowerShell session after the single-process tests finish.

```powershell
$jobs = foreach ($id in 'A','B') {
    Start-Job -ArgumentList $godot,(Get-Location).Path,"$run/dual$id.log" -ScriptBlock {
        param($exe,$project,$log)
        & $exe --headless --path $project --log-file $log --quit-after 32000 res://tests/AIIntegration.tscn -- quick
    }
}
$jobs | Wait-Job | Receive-Job
```

Check the smoke totals, gameplay completion line and full integration `DONE failures` line. Quick mode exits after three RESULT lines per process. Compare each RESULT against the expected facts in the test results. A zero automated failure count alone does not establish semantic accuracy.
