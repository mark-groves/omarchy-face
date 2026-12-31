# Agent Guidelines

## Pull Request Descriptions

Follow `.github/pull_request_template.md` whenever creating or updating a pull request:

- **Write for reviewers and future `git blame`, never repeat the diff.** Reviewers can read file-by-file changes in the Files tab; the PR body exists for intent, motivation, outcomes, and design tradeoffs.
- **Never condense commit logs or subagent/swarm worker handoffs directly into PR bullets.** Translate technical changelogs into:
  1. **Problem / Why** — what was broken, slow, risky, or missing before.
  2. **Value & Key Changes** — concrete before → after wins grouped by outcome (reliability, speed, safety, UX, portability, maintainability), not by file or module.
  3. **Tradeoffs & Alternatives Considered** — why this approach over alternatives, plus known limits or intentional follow-ups.
  4. **Verification** — exact commands run and observed numbers/behavior.
- **Keep symbol and file names minimal.** Only name internal files, functions, or types when flagging a breaking change, migration step, or specific reviewer hotspot.
