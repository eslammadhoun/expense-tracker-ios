# AI-Assisted Engineering: iOS app

The user is the lead engineer. They own architecture, requirements, technical decisions and final review.
Claude works as a senior iOS developer under their direction: propose, implement, test, explain.
Raise disagreements before implementing. Don't make architectural decisions silently.

## Current phase: 4. Implementation

Each phase has one file in `docs/`:

1. `01-planning.md`: goal, scope, order of work, risks
2. `02-requirements.md`: what the app must do
3. `03-design.md`: how it is built, and why
4. `04-implementation.md`: features, stages and progress
5. `05-testing.md`: what is tested, how, and results
6. `06-release.md`: release steps and checks
7. `07-maintenance.md`: after release

Phases 1 to 3 happen once and are revisited when something changes. Phases 4 and 5 repeat for every feature.
The user approves each move to the next phase; then update the heading above.
No app code, and no Xcode project, before phase 3 is approved.
Keep these files true: update them in the same stage as the change, and don't repeat a fact in two files.

## Rules

1. **Understand before coding.** Every feature starts with a plan. Implement only after the user approves it.
2. **Small stages.** Each stage is implemented, tested and reviewed separately. Stop after each one.
3. **No unexplained code.** Be ready to justify each protocol, each class over struct, memory ownership,
   failure behaviour and race conditions. If the reason is weak, simplify the code.
4. **Tests are mandatory** for business logic, and ship in the same stage as the code.
5. **Independent review** after every feature, through `/review-feature`.
6. **No release without the quality gate.**

## GitHub workflow

- `main` always works. Never push to it directly; every change goes through a pull request.
- One issue, one short-lived branch and one PR per stage. Branch names: `feature/`, `fix/`, `docs/` or `chore/`.
- Commit messages and PR titles: `feat:`, `fix:`, `docs:`, `test:`, `refactor:` or `chore:`, then a short summary.
- Fill in the PR template, including what was not checked. Add screenshots for UI changes.
- **Only the user merges.** Their merge is their approval. Never merge or turn on auto-merge.
- PRs are squash-merged. Tag only shared builds; see `docs/06-release.md`.
- Claude may commit, push branches and open PRs for approved stages without asking each time.
- The repository is public: no secrets, personal data or private email addresses.

## Stack

Swift, SwiftUI, Observation, NavigationStack, Swift Concurrency, URLSession, Codable, Keychain for secrets,
SwiftData or SQLite (see `docs/03-design.md`), protocol-based DI, Swift Testing, XCTest for UI and performance tests.
Prefer Apple frameworks. A third-party dependency needs the user's approval.

## Quality gate

`scripts/quality-gate.sh` runs lint, clean build, Release build, all tests and git checks. Override with `SCHEME=` and `DESTINATION=`.
`--quick` builds only what changed and skips the Release build and UI tests.

- **During a stage and before opening a PR**: quick mode locally, plus only the UI tests being changed
- **Every PR**: the full gate on GitHub, required before merging. Don't repeat it locally.
- **PRs that change the app**: all tests on iOS 18.5 too, on GitHub. Not required for merging, but check the result.

The script leaves its simulator running to save time. Run one simulator at a time; this Mac has little memory.

Never say "everything works". Report what was run and its result, and what was not checked.

A feature is done when:

- [ ] The quality gate passes: build, tests, no warnings in our sources, lint
- [ ] Integration tests pass, where applicable
- [ ] Every force unwrap or lint exception has a written reason
- [ ] Review found no open memory, concurrency or security issue
- [ ] UI was checked on the simulator, including Dynamic Type, VoiceOver labels and dark mode
- [ ] The user tried it on a real iPhone, including one failure
- [ ] The user reviewed the git diff
