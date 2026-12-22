# Pin entry with touch and buttons

* **Author:** Drew Boatwright
* **Date:** 2026-11-13
* **Status:** Working hypothesis; six fresh-context Goldfish brainstorm reviews completed. Product decisions below still need author confirmation; reviews do not prove runtime feasibility.

## Overview

Add optional pin entry to Bowling Stats so bowlers can record which pins remain after each shot, using either touch or buttons. Keep Simple Entry available and keep the app free. Release to a tested subset of devices first if that gets a usable feature into bowlers' hands sooner.

The author identified three uses: seeing the pins remaining after a non-strike, spotting recurring leaves such as the lone 10 pin, and understanding how often splits occur. The initial review recommended frame inspection and one selected-series summary. The author has since proposed persistent lifetime counts of leaves and conversions; assess that bounded aggregate rather than assuming lifetime reporting must be deferred. Reporting scope remains under discussion.

## Analysis

### Existing foundation

The repository already anticipates this feature in ROADMAP.md. BowlingStatsApp.mc hides Pin Entry behind PIN_ENTRY_AVAILABLE. BowlingThrow already has an optional pinMask, and recordThrowWithPins accepts it, but currently validates only the count. Neither the active-game encoder nor the current saved-game encoder persists pin identity.

Saved history uses 20-byte records in pages of 20 games, with retention capped at 500. The active-game record uses 18 bytes. Scoring, statistics, undo, and resume already exist and should remain shared. Completed-game saving has a visible retry path; per-shot draft saves and undo saves currently ignore persistence failure, so recent changes surviving restart cannot be assumed.

These are source-code observations, not new device measurements. BowlingStats/SUPPORTED_DEVICES.md distinguishes build verification, visual baselines, input verification, and physical-watch use; a successful build alone does not establish Pin Entry support.

### What should users select on the second shot?

| Approach | Advantages | Costs and risks |
| --- | --- | --- |
| Select pins still standing after every shot | One instruction throughout a game; directly matches the visible leave; often few selections after a good shot | A miss can require selecting the same leave again if each shot starts with an empty selection; selecting nothing must not silently submit a spare |
| Select standing pins on shot one, knocked-down pins on shot two | Can be quick for a missed spare or small partial pickup; can start from the previous deck | Changes the meaning of the same gesture between shots; increases training and correction risk; clearing a large leave needs a shortcut |
| Start shot two with the previous leave selected, then toggle off fallen pins | Preserves the meaning of the displayed selection and makes a miss cheap | Physical actions resemble selecting fallen pins; clearing the leave takes several actions without a shortcut |

Author-confirmed interaction: the marked state means “standing after this shot.” On the first shot, users tap/select the pins left standing and explicitly confirm. On a continuing rack, retain that leave as the initially marked pins. Only pins in that confirmed leave are navigable/tappable; tapping/selecting one toggles its standing mark off when it falls. Users explicitly confirm again. A pending toggle must be reversible before confirmation. Fresh-rack initial selection remains proposed as empty; always label the state meaning explicitly.

Author's example: mark 6 and 10 after shot one and confirm, recording eight pins down. Shot two begins with 6 and 10 standing; tap/select 6 to mark it down, leaving 10 standing. Confirm to record one more pin down and advance to the next frame in frames 1–9. Ordinary open tenth-frame completion finishes the game instead; tenth-frame bonus eligibility and rack resets follow scoring rules. Focus must remain distinct from a standing mark, and removing a mark must not prevent toggling that same pin back before confirmation: navigation eligibility is based on the rack at the start of this shot, not the pending marked set.

Offer Strike on a fresh rack and Spare on a continuing rack. The author explicitly rejected a No Pins Down shortcut: the intended audience is serious bowlers, and the author considers a first-shot miss rare enough to accept selecting all ten pins before Done. On a continuing rack, leave its standing marks unchanged and confirm Done to record no pins down. Shortcuts should submit one undoable shot without a second modal confirmation. A blank deck alone must never automatically submit. In the tenth frame, shortcut labels follow rack state, not just ball number.

### Button interaction to prove first

Prototype Up/Down to move focus, Select to toggle a focused pin, and an explicit Done action in the same focus order. Include Strike/Spare actions, without a No Pins Down shortcut. Skip unavailable pins on a continuing rack. Keep focus visually separate from standing-pin selection; use shape or outlines as well as color. Show pin numbers and a consistent deck orientation.

Author-confirmed initial focus and pin navigation: start on Strike for a fresh rack or Spare for a continuing rack. Down enters the deck at the highest available pin, then continues in descending order: 10, 9, 8, 7, 6, 5, 4, 3, 2, 1 on a fresh rack. Up reverses this sequence. On a continuing rack, filter this order to pins available at the start of the shot; pending toggles do not remove navigation targets. The author's clarification retains initial Strike/Spare focus and replaces the earlier ascending pin-order suggestion.

Author-confirmed action placement: circular order Strike/Spare → 10 → 9 → … → 1 → Done → wrap. With the confirmed initial Strike/Spare focus, either shortcut takes one Select press. Keep focus on a pin after toggling it. A lone 10-pin first-shot leave then takes Down, Select, Up, Up, Select Done (five presses). On shot two of a 6–10 leave, the order is Spare → 10 → 6 → Done → wrap. A complete second-shot miss takes Up then Select Done, preserving the leave. No No Pins Down action is included.

Author-confirmed correction behavior: toggling the same pin again reverses a pending edit. Back during pending edits resets that shot to its starting selection without changing recorded history; otherwise Back undoes the previous confirmed shot and reopens it for correction. The reopened shot restores the pin selection previously submitted, restores the rack available before that shot, and initially focuses Done. It does not start with a blank selection. New shots still initially focus Strike/Spare. Confirming records the corrected shot and recalculates scoring; edits remain pending until confirmation. Keep discard behind the existing confirmation flow. Specify persistence of the reopened correction and exact baseline/focus behavior for repeated Back during design; validate accidental Strike/Spare, partial pickup edits, frame boundaries, tenth-frame rack resets, and exit from an empty game.

### Author-confirmed tenth-frame behavior

Use the same pin selection, descending navigation, Done, and correction controls in the tenth frame. Determine the shortcut from whether the shot starts a fresh rack or continues a rack, not from ball number or remaining pin count alone.

| Recorded tenth-frame shots | Next state |
| --- | --- |
| First-shot strike | Fresh full rack; focus Strike for shot two |
| First-shot non-strike | Retain its leave; focus Spare for shot two |
| Open frame after two shots | Game complete; no third shot |
| Spare after two shots | Fresh full rack; focus Strike for the bonus shot |
| Two strikes | Fresh full rack; focus Strike for the bonus shot |
| Strike followed by a non-strike | Retain shot two's leave; focus Spare for the bonus shot |

After a strike followed by zero pins down, the third shot continues that same rack: all ten pins are available, but the shortcut is Spare. Example: strike, then 6–10 standing, then only 6 knocked down records X, 8, 1 and ends the game with 10 still standing. Every eligible third shot completes the game. Back restores the previous shot's submitted selection and original available rack with Done focused, including across rack resets.

This is a hypothesis for devices with suitable navigation buttons, not a universal button mapping. Two-button watches need separate evaluation. Do not make long presses or touch necessary for committing a shot. Define Back carefully: editing a pending deck, undoing a recorded shot, and exiting a game must be distinguishable.

The strongest objection is that scanning ten pins and actions may be too slow between shots. Measure total presses, errors, and entry time for strikes, single-pin leaves, splits, misses, and partial pickups before polishing layouts. If this fails on real buttons, revisit the navigation rather than shipping touch-only and calling the feature complete.

### Device priorities from actual usage

The author has physical access to a Garmin fenix 7. Use that exact model for physical button and touch trials; do not substitute the fenix 7X reported in the usage chart.

The author supplied an app-device statistics screenshot during this discussion. Its date range and denominator are not visible, so treat these percentages as a prioritization snapshot, not a forecast of unique users reached.

| Device shown | Reported share | Proposed planning role |
| --- | --- | --- |
| vivoactive 5 | 14.71% | Early input feasibility test; largest individual share |
| Forerunner 165 | 10.08% | Early touch and button test |
| Forerunner 165 Music | 7.77% | Test its own product build and input behavior alongside the 165 |
| fenix 8 AMOLED, 47/51 mm | 6.68% | Early large-screen candidate |
| vivoactive 6 | 5.59% | Early candidate with an existing visual-gallery representative |
| Venu 4, 45 mm | 4.77% | Early evaluation of another popular control layout |
| fenix 7X | 3.13% | Expansion candidate; distinct from the available physical fenix 7 |
| Forerunner 255 | 2.45% | Button-only candidate to test lack of touch explicitly |

The two Forerunner 165 variants total 17.85% in the screenshot; vivoactive 5 and 6 total 20.30%. This makes a fenix-only launch a weak default for audience coverage. However, a shared screen size does not establish shared controls or usable button navigation. The repository's broad “Touch + buttons” labels are insufficient to settle that question.

Proposed sequence: prove the interaction on the physical fenix 7 while testing vivoactive 5 and Forerunner 165 input feasibility in the simulator early. If few-button navigation is difficult, resolve that before claiming the popular vivoactive/Venu models support button-only pin entry. Assess vivoactive 6 and the large-screen fenix 8 next, and add launch candidates only when their input, memory, and visual checks pass. Keep Simple Entry available across the current device list. Propose an offline exact-device capability gate through the existing device-profile boundary; the current global PIN_ENTRY_AVAILABLE switch alone cannot express this staged release. Disabling availability must preserve existing detailed drafts. Add popular exact models to the visual manifest where needed; an existing same-size representative is useful for layout regression but cannot replace exact-model input verification.

### Compact data without premature compression

Ten bits represent any set of ten pins. A packed standing-mask stream for at most 21 shots needs at most 27 payload bytes. That is not the final record size: versioning, presence flags, timestamps, scores, page structure, and storage overhead still matter.

Two encodings merit comparison:

* Preserve the current count record and attach optional packed pin detail: simpler reuse of existing statistics, but duplicates information. At maximum length, a straightforward extra stream adds 27 bytes per detailed game, or 13,500 payload bytes across 500 games before overhead.
* Use a separate detailed-record format that derives counts from masks: less duplication, but changes decoding and the direct packed-count statistics path.

Start with a bounded byte/heap feasibility spike for additive detail, preserving the existing packed-count statistics path. Explore masks-only storage if measurements justify the added decoder changes; two production implementations are unnecessary for comparison. Include page and migration overhead before selecting a format. Avoid per-pin objects, strings of pin numbers, or loading full history. Keep Simple Entry compact. A nullable/explicit presence state must distinguish unknown pin identities in old games from a known empty deck.

Persist detail in active-game drafts as well as saved history. Propose binding entry mode to the game/draft, independently of the default preference, so resume restores the same meaning and rack identity. Decide how legacy drafts and unavailable Pin Entry devices/builds behave before implementing this rule.

Version formats and preserve existing games and lifetime totals. A proposed standing mask must be a subset of the pins available before that shot; for ordinary shots, derive pinfall from the difference. Foul handling is a prerequisite decision: physical fallen pins, legal score, and the next available rack may differ. If retaining the existing knocked-down-mask model field, convert explicitly at that boundary. Undo and tenth-frame rack resets must reconstruct both pin identities and counts.

Proposed persistence safeguards: surface failed per-shot and undo saves with a recoverable state; distinguish unsupported formats from corruption; preserve unsupported drafts rather than silently deleting them. Test upgrade, interrupted conversion, feature disablement, rollback, and subsequent upgrade before choosing keys/formats. If counts and detail are separate writes, completion and duplicate detection must account for both; interruption should preserve the score plus recoverable detail or an explicit detail-unavailable state. Exact recovery and older-build behavior remain design decisions.

### Useful review of leaves

Author-selected split standard: use USBC's definition. Verified against Rule 2h, printed page 9 of the [2026–2027 USBC Playing Rules](https://images.bowl.com/bowl/media/assets/usbc/rules/general%20pdfs/usbc-playing-rulebook-26-27.pdf#page=10), linked from USBC's official playing-rules page. In paraphrase: after the first delivery, pin 1 must be down, with a fallen pin either separating standing pins (official examples: 7–9 and 3–10) or directly in front of multiple standing pins (official example: 5–6). A single remaining pin cannot satisfy the definition; any leave with pin 1 standing is excluded. Do not replace this with a test for disconnected groups alone: both rule clauses need explicit treatment and verified classification examples. A finite mask lookup is an implementation option after deriving and checking classifications against this standard. Statistics apply the author's separate frames-1–10/no-bonus rule.

The author accepted the discussed examples: splits 7–9, 3–10, 5–6, 7–10, and 4–5; non-splits lone 10, 6–10, 2–8, 1–7–10, and 2–4–5–8. The additional 2–3 example was presented as a literal interpretation of the rule's ahead-of clause rather than an explicit USBC ruling; author agreement does not replace verification of the full classifier.

Washouts are excluded from split counts because pin 1 remains standing. USBC's [Making Hard Spares](https://bowl.com/making-hard-spares) explicitly calls 1–2–4–10 a washout; its [Bowler's Ed curriculum](https://images.bowl.com/bowl/media/assets/youth/yrc/bowlers%20ed/fitness.pdf) also gives the mirrored 1–3–6–7 example. Treat these as exact leaves with occurrence and conversion counts, without classifying them as splits. This clarification does not add a separately approved washout statistic or imply that every leave containing the head pin is a washout.

Propose a saved-game view that lets bowlers inspect the first-shot leave and the result of the spare attempt for a frame. These are different observations: leaving the 10 pin after the first shot should count as that leave whether the bowler subsequently converts it or misses it.

Propose one selected-series leave summary, reusing the existing saved-series flow: recurring exact first-shot leaves with counts, plus a split count and eligible-frame count. Distinguish a lone 10-pin leave from any combination containing the 10 pin. Use wording such as “10 pin alone: 4” rather than an ambiguous “10 pins: 4.” A separate per-game aggregate page, lifetime leave dashboard, and per-leave conversion rates are optional expansions, pending author confirmation.

Old and Simple Entry games have unknown pin identities and must not be treated as having no leaves or no splits. Show the number of eligible recorded frames alongside any frequency or rate. Author-confirmed statistics boundary: use only the first shot of each numbered frame, 1–10, to identify leaves and splits. Count a conversion from the second shot clearing that first-shot leave; exclude bonus-shot leaves and conversions from these metrics at game, series, and lifetime scopes. A tenth-frame first-shot strike therefore contributes no leave even when ball two leaves pins. A tenth-frame 9 / 9 contributes one converted 10-pin leave if its first-shot leave was the 10; the bonus-shot leave contributes nothing. Continue storing and displaying all bonus shots, with normal scoring unchanged. Confirm the split definition and test its classification against agreed examples before implementation. Avoid asking the user to mark a split manually if it can be derived reliably from the mask.

The main scope risk is turning entry into a broad statistics project. A selected-series summary can reuse existing navigation. Its counts can be derived from retained detailed games; lifetime pin statistics require separate compact aggregates as proposed in the discussion below.

### Follow-up: scorecard space and lifetime leave counts

The author asked whether pin leaves could appear with the existing ten-frame scorecard, and proposed a lifetime lookup from exact leave mask to occurrence and spare-conversion counts, updated when a game is saved. The author also proposed deriving individual-game statistics from the shots and raised persisting the same aggregates per series as an option. These are proposals, not approved final storage layouts.

Discussion now includes two illustrative 260×260 layout candidates: (1) all ten frame scores with one highlighted frame and two larger decks below, showing first- and second-shot leaves; (2) all ten frame scores with a miniature first-shot deck inside every frame. The miniature option gives an overview but does not show spare-attempt pin detail at once. Neither candidate is selected or simulator-verified. The interactive illustration uses sample data and browser fonts, not Garmin rendering. Resolve third-shot display, touch target size, and how frame selection shares Up/Down with existing statistics-page navigation before implementation. A candidate is Select to enter frame inspection, Up/Down to move through frames, Back to return to normal summary navigation; this is not author-approved.

Author-confirmed display direction after inspecting the revised illustration: retain all ten frame scores, highlight the frame being reviewed, and show one combined deck rather than separate after-each-ball decks. Confirmed symbols: a thin white outline with a black interior for a pin down on the first shot; solid white for a pin remaining standing; a small black center inside the white pin for one knocked down on the second shot. The illustrative mock shows the 6–10 leave with 6 as a thick white ring and 10 solid white. The author found this depiction correct. This confirms the visual meaning, not Garmin rendering or physical readability: symbol sizes still need simulator/physical checks so thin hollow circles and thick rings remain distinguishable. Saved-frame navigation and touch target behavior remain open.

Author-requested tenth-frame display: at most two decks, side by side when needed, without a rack-switching interaction. Three physical racks occur only after two strikes, so combine identical strike decks visually. For X X 9, label one cleared deck as balls 1–2 and show the ball-three leave in the other; for X X X, show one cleared deck labeled for all three shots. For 9 / 9, show the original rack including its converted leave, then the bonus-shot rack with its remaining pin. For X 8 / or X 8 1, show the strike deck and the combined balls-two/three deck. An open tenth frame uses one deck. Keep every roll in the scorecard and stored history: deduplication applies only to drawing. The two-shot symbols apply within each rack, with ball labels identifying which chronological shots they represent. The updated illustration includes these six cases; side-by-side readability on the 260-pixel fenix 7 still needs user feedback and simulator verification.

“Frame-level review” means inspecting one frame's first-shot leave and subsequent spare result alongside its score. It does not inherently require a separate page for every frame. Inspection of SavedGameDetailView.mc and the existing fenix7/game-detail.png baseline shows five columns in each of two rows, with roughly 38-pixel-wide frame cells on the 260-pixel fenix 7. Each cell already has frame, roll, and cumulative-score bands. Adding a legible deck to every frame requires a redesign and visual proof. A candidate to prototype is selecting a frame in the existing grid and showing a larger deck in a shared detail area; another is a paged larger-card view. The current baseline's footer says 1/3 while current code implements five pages, so use a newly generated gallery for implementation verification.

Current statistics storage is hybrid: lifetime totals, series count/high series, and active-series score/game count are persisted in metadata. Browsable series are reconstructed from saved timestamps. Consecutive game completion timestamps no more than two hours apart belong to the same chain, which can last longer than two hours overall. Selected-series detailed statistics are computed from compact retained records, without constructing every full game. Individual-game statistics are computed from its decoded game. There is no persistent detailed statistics record for each historical series.

Recommended direction for further design: retain detailed shots per game; compute game and selected-series leave counts on demand; persist lifetime exact-leave occurrences and conversions separately so they survive the 500-game detail-retention limit. A makes count increments only when that exact first-shot leave is fully cleared on the spare attempt. Unknown pin identities do not contribute. Use the same agreed eligible-frame/bonus-shot policy at every scope, with eligible-frame totals for rates.

The lookup can be a map logically without persisting a Monkey C Dictionary of nested objects. There are at most 1,024 ten-bit masks, including the empty mask, so compare sparse packed records for observed nonempty leaves with a direct indexed counter table. Illustratively, two 32-bit counters in every one of 1,024 slots cost 8,192 payload bytes; sparse records with a two-byte mask and the same counters cost 10 bytes per observed mask, before headers/storage overhead. Heap use and serialized size must both be measured. Define counter limits rather than silently using narrow counters that can wrap.

Do not automatically persist a duplicate lookup per series: the current on-demand series path can derive it from shots. Persisting per-series aggregates becomes useful if complete old series must remain available after their game details expire, or if measured query costs justify it. That is a separate retention/product decision. Bounded page reads and accumulation avoid loading full history. Lifetime aggregate updates must be recoverable and counted once across save retries, together with existing score totals and detailed history. Old games cannot supply historical pin-specific totals they never recorded; label coverage accordingly.

## Goals vs. Non-Goals

**Proposed first-release goals:** optional touch and button pin entry on explicitly tested devices; shortcuts; score preview; undo; save/resume; compact persistent pin detail; frame-level leave review and one selected-series summary of recurring leaves and splits. Reporting scope and recovery behavior remain pending confirmation.

**Proposed deferrals:** all-device parity on day one, switching entry mode within a game, inferred pin identities for old games, automatic sensing, cloud sync, and a broad new analytics suite. These are proposals, not author-approved exclusions.

## Alternatives Weighed

* All devices at once: broader immediate access, but multiplies layout and input verification and can delay release. Prefer a staged rollout subject to the author's device access.
* Touch-only first: may shorten development but does not meet the stated button preference.
* Change selection meaning on shot two: not chosen for the agreed workflow. Users do tap fallen pins on shot two, but that gesture removes their standing marks; a mark continues to mean standing on both shots. The author confirmed retaining the first-shot leave and restricting interaction to that rack.
* Store only counts: retains today's storage size but loses the purpose of pin-level entry.
* Compress every possible special case immediately: could save bytes but increases migration and decoding complexity. Start with bounded packing and measured costs.

* No Pins Down shortcut: rejected by the author because the intended serious-bowler audience makes this first-shot case rare enough to accept selecting all ten pins. Preserve the ability to record the result without adding another action to navigation.

Other alternatives remain proposals unless identified above as author-confirmed. No competitor pricing or feature claims have been independently checked.

## Key Decisions & Staging for Next Steps

1. The author established the value of viewing remaining pins, recurring leaves, and split frequency, and confirmed physical access to a fenix 7. Use the supplied usage snapshot to prioritize candidate devices. Button-speed targets and the focused reporting scope remain proposed rather than author-approved.
2. Six fresh-context EGM brainstorm reviews are complete; see goldfish_brainstorm_report.md for findings and read evidence. The author subsequently confirmed retaining the leave for shot two and toggling fallen pins off, with interaction limited to the starting leave. Confirm the proposed minimum reporting outcome, button-speed/error targets, split definition, foul handling, and draft recovery/mode fallback before treating the concept as settled.
3. Prototype on the physical fenix 7; evaluate vivoactive 5 and Forerunner 165/165 Music in the simulator early because of actual usage. Include a button-only and small-screen representative during validation, using fr255/fr255s as candidates. Follow the device-priority analysis above rather than selecting solely from existing screenshot baselines. Final launch scope depends on measured usability and verification results.
4. Run a bounded additive-detail storage spike: measure serialized bytes and peak heap, including pages and migration, alongside full-storage and interrupted-write trials. Validate masks/counts, foul semantics, rack resets, undo, legacy drafts/history, per-game mode, partial count/detail commits, upgrade/disable/rollback, and recovery. Use the results to choose encoding and the recoverable-failure policy.
5. Deliver the proposed complete path from entry to frame inspection and a selected-series summary, subject to author confirmation, with Simple Entry retained. Select launch devices only after their input, memory, and visual checks pass; express availability through the proposed device gate. Expand by tested screen and control families afterward.

For implementation, extend the deterministic gallery with fresh-rack entry, focus/selection states, single-pin and split leaves, partial pickup, no-pinfall, spare, tenth-frame rack resets, undo, resume, and saved pin detail. Use tools/Capture-VisualGallery.ps1 on affected existing and new scenarios for each launch representative; inspect diffs and shape-aware previews before updating intentional baselines. Screenshots cannot replace button/touch interaction tests.

No application UI or runtime code changed during this planning pass, so simulator visual checks were not run.
