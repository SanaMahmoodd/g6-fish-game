# Pearl Quest AI change log

17 December 2026 · `role-ai-interation` · [Implementation diff](AI_CHANGES.diff)

## Scope and line counts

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
| tests/AIResults.md | 0 | 285 | Original run report and evaluation tables |

The production reduction was 15.7%. The largest increase was 21 lines in OceanGuideUI.gd (5.6%). Testing, evidence and documentation are excluded from production totals. The six files in this evidence package were created afterward.

## Implementation details

- **GameContext** identifies shared-keyboard ambiguity and LAN host or guest explicitly. A zero key timer overrides a lingering holder ID in the context.
- **GameKnowledge** separates objectives, abilities, controls, retry rules, limitations and gate actions so a question can use only the needed rules. The pufferfish guidance now describes waiting and swimming past at a distance.
- **HintEngine** omits unrelated hazard and boost advice. Live guidance can omit transient key countdowns while diagnostic hints retain them. Required roles come from the holder and partner.
- **OceanEvents** sends event facts and the required type separately. It reuses loss facts and gate hints, limits low-time guidance to the unfinished objective, records the delivered event kind and interrupts equal-priority work on expiry or gate opening. The original late-result validity checks remain.
- **OceanPrompt** selects facts by question, targets the requested stage and uses a shared JSON format. Active key guidance uses the same generation task for chat and automatic reactions.
- **OceanGuideUI** removes the fixed welcome. Service failures appear under System. Key collection bubbles expire when the key version changes or time runs out. Chat replies sent while holding a key use a keyword check for key-related output, so untested paraphrases could escape that check.
- **AIService** replaces a static-question list and full-state cache key with a hash of the actual prompt. Events bypass the cache via an explicit type parameter. Validation requires exactly two fields. Model, CPU configuration, rate limit, cache lifetime and 10-second timeout stayed unchanged.
- **AIIntegration** adds a separate headless scene and script. Later checks added TTL expiration, UI bubble removal, cancellation, identity isolation and reversed key assignments. No gameplay, networking or existing test code was edited during this work.

## Iteration history

The first pass shortened prompts and removed predefined chat. It lost details on some tasks and two identity replies were plain text. The second pass restored specific action and format cues, but a live hint reversed roles despite a correct event. The final pass shared the key guidance input and narrowed gate, identity and loss prompts.

The third pass also shortened the role-switch facts too far. The resulting claim that the second gate was open is recorded below. Restoring the second pass's explicit first-gate facts was the only rollback. The complete verification run follows that rollback. No further tuning was performed.

## Patch provenance

The workspace already contained edits to all seven production files, README.md and tests/AISmokeTest.gd. A HEAD comparison would mix those edits into the patch. Git generated the unified diff with `git diff --no-index` against the saved pre-edit copies in `.godot/ai_before/`, using repository-relative paths. The three new harness files use an empty baseline. The patch excludes generated reports, documentation and unrelated edits. It contains the net changes, not intermediate versions. A reverse applicability check against the current files succeeded without applying the patch.
