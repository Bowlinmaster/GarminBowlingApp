# Goldfish Brainstorm Report

**Target:** concepts_brief.md, the unchanged pre-synthesis draft reviewed on 2026-11-13. Line references below refer to that draft; section names remain usable after revision.

**Mode:** BRAINSTORM. No formal design standard was required. Six independent fresh conversations used `fork_turns: "none"`, without the parent transcript or supplied answers. This does not establish exclusion of host instruction files. Capacity limited execution to two reviewers at a time, in rolling waves. The brief remained unchanged until every review completed.

**Outcome:** 0 Blockers, 7 deduplicated Major findings, 2 Nits. These are concept recommendations and decisions to resolve, not evidence of runtime feasibility or author approval. No runtime source changed; no builds, tests, or simulator captures ran.

## Reviewer status and read evidence

All six reviewers returned actual completion reports. Each reported reading its bundled persona and the entire target brief, plus the required source set below. Evidence is their explicit read attestations and source-specific findings; this report does not claim an independent replay of their tool histories.

Persona root: `C:/Users/mddgd/.codex/plugins/cache/openai-curated-remote/egm/0.1.1/agents/`. Repository-relative source paths below resolve from `C:/source/GarminBowlingApp/`.

| Reviewer | Status | Persona | Required source reads completed |
| --- | --- | --- | --- |
| egm-design | completed | design_critic.md | BowlingStats/source/BowlingGame.mc; SimpleEntryView.mc; BowlingStatsApp.mc |
| egm-codebase-details | completed | codebase_details.md | BowlingStats/source/BowlingGame.mc; BowlingSavedGameStore.mc; BowlingActiveGameStore.mc; BowlingStatistics.mc; BowlingStatsApp.mc |
| egm-zoom-out | completed | zoom_out.md | ROADMAP.md; BowlingStats/SUPPORTED_DEVICES.md; BowlingStats/visual-baselines/manifest.json |
| egm-comprehension | completed | comprehension.md | ROADMAP.md; BowlingStats/source/BowlingGame.mc |
| egm-implementation-readiness | completed | implementation_readiness.md | BowlingStats/source/BowlingGame.mc; BowlingActiveGameStore.mc; SimpleEntryView.mc; BowlingStats/visual-baselines/manifest.json |
| egm-structural | completed | structural.md | ROADMAP.md |

In rows listing several `.mc` files, each filename following the first shares `BowlingStats/source/`.

Design and codebase-details recovered initially truncated output with smaller reads before completion. Zoom-out initially disclosed an incomplete required support-matrix read. Its one corrective retry inspected all 188 lines in two untruncated chunks, then confirmed completion; findings were unchanged. No reviewer remains incomplete or not run. Zoom-out additionally inspected complete BowlingStatsApp.mc and SavedGameDetailDelegate.mc, partial view files, and code searches; those partial supplementary reads were not counted as full-file evidence.

## Prioritized findings

### 1. Draft persistence needs its own recovery behavior — Major

**Lenses:** egm-design, egm-implementation-readiness. **Scope:** Existing foundation (original line 19); Compact data; next steps.

The draft-saving path returns failure, but SimpleEntryView ignores that result after a recorded shot and undo (`SimpleEntryView.mc:53–69`). Its visible retry state handles the completed-game callback (`:42–48`). Saying shared save-failure behavior already exists overstates active-game protection, especially as records grow.

**Recommendation:** propose a visible, recoverable state for failed shot/undo persistence. In a full-storage experiment, identify what survives restart and how users learn recent changes were not saved. The brief now distinguishes existing completion retry from this proposed safeguard.

### 2. Preserve drafts across version, availability, and rollback changes — Major

**Lenses:** egm-codebase-details, egm-implementation-readiness. **Scope:** Compact data (original line 75); storage validation.

The active store uses one v1 key/format, rejects unsupported lengths/versions, and clears a rejected draft (`BowlingActiveGameStore.mc:5–7,48–64,76–82`). Saved metadata also falls back to legacy migration/empty metadata when unreadable (`BowlingSavedGameStore.mc:389–408`). Reusing the draft key for a new format could make an older build delete it. Separate keys avoid that deletion but create an authority/reconciliation decision.

**Recommendation:** distinguish unsupported data from corruption; preserve unsupported drafts and give useful local failure information. Spike legacy upgrade, interrupted conversion, disabling availability, rollback, and subsequent upgrade. Choose older-build behavior and authoritative-draft rules during design. No distributed logging or rollout service is needed for this offline app.

### 3. Separate counts and pin detail create partial-commit risks — Major

**Lens:** egm-codebase-details. **Scope:** Compact data, additive-detail option (original lines 70–75).

Saved-game writes span page and metadata operations (`BowlingSavedGameStore.mc:74–96`). Current duplicate detection compares timestamps and counts only (`:150–168`); startup can then clear a completed draft (`BowlingStatsApp.mc:29–32`). If separate pin detail fails after count history commits, existing reconciliation could consider an incomplete detailed save successful.

**Recommendation:** include detail in the proposed completion/reconciliation contract. Interrupted saving should retain the score plus recoverable detail or an explicit detail-unavailable state. Compare interruption behavior as well as bytes/heap before choosing storage layout. The brief now states this invariant without choosing a transaction implementation.

### 4. A resumed game needs its own entry identity — Major

**Lenses:** egm-design, egm-codebase-details. **Scope:** Compact data; proposed deferral of switching within a game.

The app currently stores only a global entry preference (`BowlingStatsApp.mc:6–11,71–78`), while game/draft records lack per-game mode (`BowlingGame.mc:105–118`; `BowlingActiveGameStore.mc:27–40,94–114`). A preference change or legacy resume could silently mix count-only and known-pin history if the new mode follows that preference.

**Recommendation:** propose binding entry identity to each game/draft and restoring its rack state on resume. Decide legacy-draft and unavailable-device/build behavior explicitly. This is a future compatibility risk, not a proven defect in currently hidden Pin Entry.

### 5. A staged launch needs an offline device gate — Major

**Lens:** egm-zoom-out. **Scope:** Device priorities (original line 62); rollout alternatives and staging.

The current PIN_ENTRY_AVAILABLE constant is global (`BowlingStatsApp.mc:9,54,72,78`). Enabling it alone cannot express the proposed tested-device subset. The support policy already places detection in BowlingEntryLayoutProfiles (`SUPPORTED_DEVICES.md:188`) and distinguishes input checks from build-only candidates.

**Recommendation:** propose a local exact-device capability gate at that existing boundary; keep Simple Entry available and preserve detailed drafts when new entry is disabled. Exact wiring awaits design. The brief now makes this rollout dependency explicit.

### 6. Choose one proposed minimum reporting outcome — Major

**Lenses:** egm-zoom-out, egm-structural. **Scope:** Overview, Useful review of leaves, goals, next steps (original lines 11,79–89,105–109).

“Game or series” leaves a materially different first-release workload and value proposition unresolved. One game supports inspection, but recurrence across a normal session is better served by a bounded selected-series summary. Existing saved-game and series flows offer reuse points; a new analytics navigation tree is unnecessary at this stage.

**Recommendation:** propose frame inspection plus one selected-series summary of exact first-shot leaves, split count, and eligible-frame count. Make a separate per-game aggregate page optional. This is synthesized advice, pending author confirmation; the brief now uses one consistent proposed boundary and retains the detail-retention limitation.

### 7. Foul handling is a prerequisite to the mask-to-score rule — Major

**Lens:** egm-structural. **Scope:** Compact data (original line 75); Goals vs. Non-Goals (original line 91).

The brief proposes deriving legal pinfall from standing-mask differences, while separately noting that fouls can make physical and scoring pinfall differ. Leaving this only beside deferrals hides a dependency on rack and persistence semantics.

**Recommendation:** decide foul treatment before choosing encoding or committing to the scoring boundary: distinguish physical pin detail, legal score, and next rack. The brief now qualifies the simple difference rule to ordinary shots and carries foul semantics into validation. No particular foul representation has been approved.

## Nits

1. **Avoid building two production encodings merely to compare them** (egm-zoom-out; Compact data, original lines 68–73). Start with an additive-detail byte/heap spike preserving packed-count reporting; investigate masks-only if measurements justify it. Incorporated as proposed sequencing.
2. **Name the support evidence** (egm-comprehension; Existing foundation, original line 21). The brief now names BowlingStats/SUPPORTED_DEVICES.md.

## Preserved facts, proposals, and remaining decisions

Author-established facts remain the value of seeing remaining pins, recurring leaves, and split frequency, plus physical access to an exact fenix 7. Usage percentages remain an author-supplied snapshot with unknown date range/denominator. Reviewers did not independently verify that screenshot or hardware access.

Source observations about optional knocked-down masks, count-only validation, current record sizes, 500-game retention, and packed-count statistics were supported by codebase review. None establishes the feasibility of the future UI or detailed storage.

The revised brief leaves these decisions open: selected-series reporting scope, second-shot initialization, acceptable input speed/errors, split classification, foul semantics, exact launch devices and button mappings, draft-mode fallback, unsupported/older-build behavior, recoverable-save policy, and final encoding. New safeguards, device gating, selected-series scope, and deferrals remain proposals rather than author-approved requirements.

## Next steps and verification boundary

Confirm those concept choices, then prototype button/touch behavior and run the bounded persistence spike. Device availability should follow measured input, memory, and visual results. Implementation will need new Pin Entry gallery scenarios and tools/Capture-VisualGallery.ps1 runs, reviewed diffs and shape-aware previews, and exact-model interaction checks.

This pass edited planning documents only. No visual checks passed or failed because no UI/runtime changes were made and no screenshots were captured. Visual verification remains required when the UI is implemented, before committing that UI change.
