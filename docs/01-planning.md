# 1. Planning

Status: **approved 2026-12-24**

## Goal

Build a small expense tracker to production standard, and learn a workflow we can reuse for a real app.

## Success means

- The app is good enough to use every day, and runs on a real iPhone.
- The user can explain how each part works.
- The workflow files are ready to copy into the next project.

## Roles

- **User**: lead engineer. Decides, approves, tests on a real device.
- **Claude**: senior iOS developer. Proposes, implements, tests, explains.

## Order of work

Expenses → Organise → Chart → Currency → App lock → Audit and TestFlight.
Each feature leaves a working app, so we can stop after any of them.

## Risks

- **Accepting code nobody understands**: small stages, plain-English explanations, short questions after each.
- **Scope growth**: new ideas go to `07-maintenance.md`, not into the current feature.
- **Differences between iOS 18 and newer versions**: test on both.
- **Exchange-rate service disappears**: saved rates and typed rates keep the app usable.
- **Paperwork replaces progress**: one short file per phase, updated only when something changes.

## Needed from the user

- An iPhone on iOS 18 or later
- Before TestFlight: a paid Apple Developer account and a real bundle ID
