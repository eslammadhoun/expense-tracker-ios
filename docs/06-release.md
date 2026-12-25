# 6. Release

Status: **not started**

1. [ ] Real bundle ID and signing team set
2. [ ] Version and build number set
3. [ ] App icon, name and launch screen
4. [ ] Privacy manifest, App Store privacy answers and Face ID permission text
5. [ ] `/release-check` result is "go"
6. [ ] Tested on a real iPhone, by the user
7. [ ] Uploaded to TestFlight, by the user
8. [ ] TestFlight build installed and used for a few days
9. [ ] Update over an older build keeps existing expenses

## Versions and tags

**Tag every build that leaves the Mac**, for TestFlight or the App Store, so that a crash report can be matched to its
exact code. Don't tag PRs or stages.

- Version `v1.2.3`: the first number is for very big changes, the middle for new features, the last for fixes only.
- Before the App Store: `v0.1.0` is the first TestFlight build. `v1.0.0` is the first App Store release.
- The build number goes up with every upload, even when the version stays the same.
- Tag name: version and build number, such as `v0.1.0-build.1`. The build that Apple releases also gets the plain
  version, such as `v1.0.0`.

Order:

1. Merge everything into `main`, with green checks.
2. Set the version and build number through a PR.
3. Run `/release-check`.
4. Upload the build from that exact commit.
5. After the upload succeeds, the user tags that commit and writes short release notes on GitHub.

Never move or reuse a tag. If a build is bad, fix it and tag a new one.

**If a release is bad**: an App Store app cannot be rolled back. Stop the phased release, then ship a fixed version
with a higher build number. This is why database changes need extra care.
