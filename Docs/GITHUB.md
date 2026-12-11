# GitHub-only build and release

Use existing Git to push source. GitHub Actions performs all builds and tests. No local development toolchain installation required.

1. Commit and push source to main, then open the repository's Actions tab.
2. A successful `Build Wakelane DMG` run produces `Wakelane-DMG`. GitHub Actions wraps the single DMG in a ZIP when you download the artifact.
3. For a direct `.dmg` download, tag the verified commit with `git tag -a v0.2.3 -m "Wakelane v0.2.3 preview"` and `git push origin v0.2.3`. The tag workflow creates a prerelease with the single DMG asset. GitHub also automatically shows source archives; these are not app installers.
4. Open Releases and download the DMG asset. No standalone app ZIP is built or released.

See [FREE-SIGNING.md](FREE-SIGNING.md) for the free signing setup and CLOSED-LID.md for signing requirements before trying closed-lid mode. Do not tag a build as verified until its compilation and hardware limitations are understood.
