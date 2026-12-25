---
name: review-feature
description: Independent review of the current changes by four read-only reviewer agents. Use after a feature is implemented and the quality gate passes.
argument-hint: "[base ref, default HEAD]"
---
Base ref: $ARGUMENTS (default `HEAD`, which means uncommitted changes)

1. Run `git status --short`, then `git add -N .` so that new files appear in the diff.
2. Write the diff to `build/review.patch` with `git diff <base>`, and list the files with `git diff --name-only <base>`.
   If the repository has no commits yet, pass the file list alone. If there is nothing to review, stop.
3. Start `architecture-reviewer`, `security-reviewer`, `performance-reviewer` and `code-reviewer` in parallel.
   Give each the patch path, the file list and the feature's requirements. Don't tell them your own opinion of the code.
   If the feature touches accounts, a server, payments, AI or health data, also start `security-auditor` with the whole
   feature, not only the patch.
4. Check each finding against the code yourself. Merge duplicates and drop false positives, saying which and why.
5. Report confirmed findings by severity with `file:line`, then unconfirmed ones.

Don't fix anything until the user chooses what to fix. After fixes, run the quality gate again.
