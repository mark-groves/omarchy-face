<!--
PR title: Conventional Commits format, imperative, < 60 chars.
Examples: feat(shader): tune radar sweep falloff, fix(events): clamp malformed journal entries, refactor(schedule): simplify wake timer
One problem per PR. Lead with why the change is needed, not a file-by-file diff recap.
-->

## Why & What Changed

<!-- 1-2 sentences on the problem or motivation, followed by a concise bullet list of behavioral changes. Link related issues if any. -->

## Verification

<!-- Exact commands run and manual checks performed, with what you observed. State anything skipped or not testable locally ("tests pass" alone is not enough). -->

## Visuals

<!-- Before/after screenshots or a short recording if UI, motion, or shader output changed. Otherwise one line: `No visible change: <reason>`. -->

## Risks / Notes

<!-- Optional: breaking changes, migration steps, follow-ups, or areas you want reviewers to focus on. Omit if none. -->

## Checklist

- [ ] `node test/events-test.js`, `node test/schedule-test.js`, and `node test/frame-test.js` pass
- [ ] `test/render-test.sh` passes
- [ ] `omarchy plugin validate .` passes
- [ ] `tools/bake` re-run and `scan.frag.qsb` updated (if `scan.frag` changed)
- [ ] Visual states checked across styles and reduced motion (if UI or shader changed)
