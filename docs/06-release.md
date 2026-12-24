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

**If a release is bad**: an App Store app cannot be rolled back. Stop the phased release, then ship a fixed version
with a higher build number. This is why database changes need extra care.
