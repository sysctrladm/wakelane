<p align="center"><img src="Resources/Branding/logo-dark.png" width="128" alt="Wakelane logo"></p>
<h1 align="center">Wakelane</h1>
<p align="center">Stay awake. Stay productive.</p>

Native macOS menu bar utility. **v0.3.2 Native Edition — developer preview**.

- Ordinary system/display idle-sleep prevention using process-owned IOKit assertions.
- Session timers, AC-only mode, battery and thermal safety, launch at login and diagnostics.
- Four monochrome liquid-level cup states, drawn as native vector template images: empty, half-full, full and paused.
- No closed-lid override, root helper, XPC service or custom signing credentials. Normal macOS lid behavior is unchanged.

## Upgrade from 0.2.x

If you authorized the old helper, **complete the [one-time migration](Docs/MIGRATION.md) before replacing the old app**. It uses the existing Mac's built-in tools to verify sleep restoration and disable/unload the legacy daemon. Fresh installs can skip migration.

## GitHub build and direct DMG download

GitHub Actions runs tests and compiles the app on macOS, styles the Mailane-inspired drag-to-Applications installer and uploads one direct DMG, without a ZIP wrapper. Download it from the Actions run summary without tagging. A `v0.3.2` tag creates a GitHub prerelease with a direct DMG asset after a successful build. No local Xcode, Homebrew, Swift or GitHub CLI needed. The GitHub runner installs its own pinned dmgbuild package.

The app is ad-hoc signed, with an unsigned DMG container; it is not Apple-notarized. macOS may require individual approval for software you trust. No paid developer membership or signing secrets are needed. See [manual tests](Docs/TESTING.md) and [GitHub guide](Docs/GITHUB.md).

## Credits and licensing

Inspired by [LidAwake](https://github.com/Vladimir-Podgornyi/LidAwake). Independent implementation. License selection remains with the repository owner.
