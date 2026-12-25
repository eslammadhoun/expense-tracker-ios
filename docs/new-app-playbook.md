# Playbook: building a real app this way

What this rehearsal taught us, in the order to do it. Lessons about tools are in `07-maintenance.md`.

## What to copy

`.claude/`, `.github/`, `scripts/`, `.swift-format` and `CLAUDE.md`. Then change the app name, scheme and
versions, and set `main` to require the `quality-gate` check.

## Order of work

1. **Week one: an empty app on TestFlight.** Apple Developer account, real bundle ID, signing, icon, privacy manifest.
   Problems with signing and accounts are the slowest to solve, so find them before there is anything to lose.
2. **Planning, requirements, design**, one short file each, approved before code.
3. **One small, complete feature.** Use it on your own iPhone every day while building the next one.
4. **Every feature**: plan, stages, tests, independent review, a new TestFlight build.
5. **Before the App Store**: a few outside testers for at least a week, `/release-check`, privacy policy and support
   pages, App Store screenshots and privacy answers.
6. **After release**: release in phases, check crashes in Xcode Organizer, fix with a failing test first.

## What only you can do

AI writes the code, the tests and the reviews, so its blind spots can repeat in all three. These do not come from AI:

- **Use the app on a real iPhone.** Simulators cannot show real speed, VoiceOver in use or a locked phone.
- **Try to break it**: strange input, no internet, close it halfway, change the date and region.
- **Read "Risk" and "Not checked" in every PR** before merging. Ask until you understand them.
- **Decide** what the app does, what it costs, what data it collects and when it ships.

## When AI alone is not enough

Pay an experienced iOS developer for a few hours of review before releasing an app that handles payments, accounts,
health data or other people's private data. Run `security-auditor` first, on the plan and then on the code, so that
their time goes to what it cannot see. It does not replace them.

## Spend effort where the risk is

- **High risk** (money, saved data, dates, privacy, concurrency): small stages, many tests, a review for each stage.
- **Low risk** (text, colours, layout): join the work into one PR and check it by eye.
