<!--
PR title: Conventional Commits, imperative, < 60 chars.
Examples: feat(shader): tune radar sweep falloff, fix(events): clamp malformed journal entries, refactor(schedule): simplify wake timer
Rule: Never write a file-by-file diff recap. Reviewers can read the diff;
use this description for intent, concrete wins, tradeoffs, and proof.
-->

## Problem / Why

<!-- What was broken, slow, risky, or missing before? Link related issues if any. -->

## Value & Key Changes

<!-- Group by outcome/win (before -> after impact), not by file or symbol. -->

## Tradeoffs & Alternatives Considered

<!-- Why this approach over alternatives? Any known limits, breaking changes, or intentional follow-ups? Omit if trivial. -->

## Verification

<!-- Exact commands run and observed results/numbers. State anything skipped or not testable locally ("tests pass" alone is not enough). -->

## Visuals

<!-- Before/after screenshots or a short recording if UI, motion, or shader output changed. Otherwise one line: `No visible change: <reason>`. -->

## Checklist

- [ ] `node test/events-test.js`, `node test/schedule-test.js`, and `node test/frame-test.js` pass
- [ ] `test/render-test.sh` passes
- [ ] `omarchy plugin validate .` passes
- [ ] `tools/bake` re-run and `scan.frag.qsb` updated (if `scan.frag` changed)
- [ ] Visual states checked across styles and reduced motion (if UI or shader changed)
