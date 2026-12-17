# Pearl Quest AI benchmark

**Chat accuracy rose from 73.7% to 94.7%.** Mean request latency across the matched cases fell from 3,953 to 2,380 ms, a 39.8% reduction. The final before-key suggestion remained unclear.

## Comparison

| Metric | V9 | Final verification |
|---|---:|---:|
| Correct chat responses | 14/19 | 18/19 |
| Correct automatic reactions | 13/16 | 16/16 |
| Combined semantic passes | 27/35 | 34/35 |
| Valid JSON among completed requests | 34/34 | 35/35 |
| Correct event types | 15/16 | 16/16 |
| Timeouts | 1/35 | 0/35 |
| Mean chat request time | 4,702 ms | 2,164 ms |
| Stage 4 first hint prompt | 4,305 characters | 178 characters |
| Stage 4 first hint request | 10,005 ms, timed out | 4,564 ms, incomplete guidance |
| Model initialization | 774 ms | 747 ms |
| Production lines | 1,829 | 1,542 |

## All matched runs

| Version | Chat /19 | Reactions /16 | Mean request ms | Mean valid generation ms | Mean chat request ms | Timeouts | Invalid JSON | Wrong event types |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| V9 baseline | 14 | 13 | 3953 | 3769 | 4702 | 1 | 0 | 1 |
| Pass 1 | 13 | 12 | 2275 | 2302 | 2150 | 0 | 2 | 0 |
| Pass 2 | 16 | 14 | 2510 | 2508 | 2522 | 0 | 0 | 0 |
| Pass 3 before rollback | 18 | 15 | 2505 | 2498 | 2343 | 0 | 0 | 0 |
| Final verification | 18 | 16 | 2380 | 2375 | 2164 | 0 | 0 | 0 |

The final verification follows the role-switch rollback. The two extra Orange-holder probes both passed, bringing the full verification sample to 37 generated responses, 37 valid JSON objects and 17 correct automatic types. The cached repeat is separate. The first optimization pass had two invalid plain-text LAN identity replies. The baseline key reaction was structurally valid but had type greeting instead of hint, so the UI did not receive it.

## Measurement

Godot 4.7.2 stable, NobodyWho 13.0.0, Qwen_Qwen3-1.7B-Q4_K_M.gguf, CPU inference. NobodyWho selected four inference threads on four physical cores and eight logical processors. The timeout stayed at 10 seconds.

Each comparison uses one run of the same 19 player questions or scenarios and 16 reactions. Each case has equal weight. The harness initialized the model before measuring requests. Mean request latency includes timeouts and rejected output. Mean valid generation time includes only model calls returning valid JSON. Neither mean includes initialization, the cache hit, cancellation, parser fixtures or the two later Orange-holder probes. The harness measures functional behavior. Manual review of real output supplies semantic accuracy. See [case-level results](AI_TEST_RESULTS.md) for each verdict.

## Two simultaneous Godot processes

| Request | V9 A / B (ms) | Revised A / B (ms) |
|---|---:|---:|
| Next step | 10,005 / 10,004, both timed out | 8,243 / 8,291 |
| Pufferfish | Interrupted | 4,098 / 4,100 |
| Gate | Never reached | 4,417 / 4,415 |

Only the first row permits a paired comparison. The revised pair produced six valid replies and four semantic passes. Both next-step responses were vague. The paired run covered three stage 4 questions only. It did not exercise the stage 3 role-switch prompt that was restored. Two processes competed for the same computer without network replication. The observed delay can occur independently of LAN synchronization. The 8,291 ms result left just 1,709 ms of headroom.

The samples do not establish sustained throughput, tail latency, repeatability across machines or live multiplayer accuracy. No score here estimates performance on unseen questions. [Runtime captures](AI_TEST_LOGS.txt) preserve the original timing lines.
