---
name: release-check
description: Full engineering audit before a release, ending in a go or no-go report.
disable-model-invocation: true
---
Audit the app for release. Collect evidence; don't rely on earlier results.

1. Run `scripts/quality-gate.sh`. If it fails, the result is no-go; still report the rest.
2. Review all changes since the last release tag using the `/review-feature` procedure, or the whole app if there is none.
   Also run `security-auditor` on the whole app. Any blocker it finds means no-go.
3. Build the Release configuration.
4. Exercise the main flows from `docs/02-requirements.md` on the simulator, including offline, dark mode, large Dynamic Type
   and right-to-left layout.
5. Check version and build number, privacy manifest, permission texts, and leftover debug code or secrets.
6. List what only the user can check: a real device, VoiceOver, Instruments, App Store Connect.

Report go or no-go, blockers, evidence for each item, and everything not verified. Never upload, tag or submit.
