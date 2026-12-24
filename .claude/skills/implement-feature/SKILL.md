---
name: implement-feature
description: Plan and build a feature in small, approved, tested stages. Use for any new feature or significant behaviour change in the app.
argument-hint: "[feature]"
---
Feature: $ARGUMENTS

## 1. Plan (no code)

Read `docs/02-requirements.md`, `docs/03-design.md` and the existing code. If either document is missing, stop and
finish that phase first. Then present:

- Requirements as understood, and open questions
- Affected components
- Proposed design, with the main alternative and why it was rejected
- Failure and edge cases: offline, timeout, bad data, cancellation, empty state, repeated taps
- Stages, each small enough to review in one sitting, with its tests

**Stop and wait for the user's approval.**

## 2. Implement one stage

1. Write the code and its tests. Stay within the approved plan; if the plan proves wrong, stop and say so.
2. Run `scripts/quality-gate.sh --quick` and fix the causes of failures. Run the full gate if UI tests changed.
3. For UI stages, run the app on the simulator and look at the result.
4. Update `docs/04-implementation.md`, and `docs/05-testing.md` if the test plan or results changed.
5. Report: what changed, key decisions and why, gate output, and what was not verified.
6. Explain the key code in plain English for someone new to Swift, then ask 2 or 3 short questions about it.

**Stop for the user's review before the next stage.** Work on a branch for the stage's issue and open a PR
as described in `CLAUDE.md`. The user merges it.

## 3. Finish

After the last stage, run the full `scripts/quality-gate.sh` and `/review-feature`, then go through the
done checklist in `CLAUDE.md`, giving evidence for each item.
