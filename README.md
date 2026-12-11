<p align="center"><img src="Resources/Branding/logo-dark.png" width="128" alt="Wakelane logo"></p>
<h1 align="center">Wakelane</h1>
<p align="center">Stay awake. Stay productive.</p>

Native macOS menu bar utility. **v0.2.0 experimental developer preview**.

- Ordinary system/display sleep prevention, timers, battery/thermal limits, AC-only mode, launch at login and diagnostics.
- Five monochrome states: normal, system awake, display awake, closed lid and paused.
- Experimental closed-lid helper: requires Developer ID signed app and helper, authorization in macOS, and physical MacBook validation. Ad-hoc builds cannot enable this feature.
- The helper has bounded XPC leases, independent safety polling, root-owned recovery journal and restart recovery. It refuses to enable an existing sleep override. It caps sessions at four hours (two hours if Unlimited selected); AC-only closed-lid sessions end on disconnection. Never use a running closed Mac in a bag. Screen locking is manual (Control–Command–Q); automatic display sleep on lid closure is best effort. No guarantees of uninterrupted work or recovery if the helper is removed or system commands fail.

## GitHub build and direct DMG download

GitHub Actions runs tests and compiles both targets on macOS, styles the drag-to-Applications installer and uploads only the DMG (Actions wraps downloads in ZIP automatically). A `v0.2.0` tag creates a GitHub prerelease with a direct DMG asset after a successful build. No local Xcode, Homebrew, Swift or GitHub CLI needed. The GitHub runner installs its own pinned dmgbuild package.

Without signing secrets the result is ad-hoc signed, non-notarized, ordinary modes only. See [closed-lid and signing notes](Docs/CLOSED-LID.md) before enabling the helper. [Manual tests](Docs/TESTING.md) must be completed before reliance on this feature. Do not remove the app or disable the helper while closed-lid mode is active.

## Credits and licensing

Inspired by [LidAwake](https://github.com/Vladimir-Podgornyi/LidAwake). Independent implementation. License selection remains with the repository owner.
