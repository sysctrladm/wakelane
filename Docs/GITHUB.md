# GitHub-only build and release

Use existing Git to push source. GitHub Actions performs all builds and tests. No local development toolchain installation required.

1. Commit and push source to main, then open the repository's Actions tab.
2. A successful `Build Wakelane DMG` run produces one direct `.dmg` artifact (for example `Wakelane-0.3.2-arm64.dmg`). Open the run summary and download it directly; no ZIP extraction or release tag is needed.
3. For an optional GitHub prerelease, tag the verified commit with `git tag -a v0.3.2 -m "Wakelane v0.3.2 preview"` and `git push origin v0.3.2`. The tag workflow creates a prerelease with the single DMG asset. GitHub also automatically shows source archives; these are not app installers.
4. Existing 0.2.x users who authorized the helper must complete [migration](MIGRATION.md) before installing the new app. Fresh installs skip that step.

Current Wakelane builds do not read signing or notarization secrets. The app is ad-hoc signed, not notarized. Keep legacy credentials until migration has been verified; delete only unneeded secrets afterwards.
