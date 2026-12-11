<p align="center"><img src="Resources/Branding/logo-dark.png" width="128" alt="Wakelane logo"></p>
<h1 align="center">Wakelane</h1>
<p align="center">Stay awake. Stay productive.</p>

Native macOS menu bar power utility. **v0.1.2 — developer preview**.
No dependencies, accounts, telemetry, privileged commands or persistent power-setting changes.

## Features

- Keep awake: prevent idle system sleep while allowing the display to sleep.
- Keep display awake: request both idle system and display sleep prevention.
- 15, 30, 60, 120, 240 minute or unlimited sessions; default 120 minutes.
- AC-only mode pauses on battery; the original session deadline continues to run.
- Low-battery cutoff (20% by default, configurable from 10–50%). Stops, rather than auto-resuming, on cutoff.
- Mandatory thermal protection (serious/critical). Unknown power or thermal data ends the session; missing battery percentage on battery power also ends it.
- Short-lived IOKit assertions (up to 15 seconds), renewed every five seconds when safe. Sessions end when macOS sleeps, when manually stopped, or when the app quits.
- Launch at login via Apple's SMAppService (off unless enabled); always starts inactive.
- Copy local diagnostics from the menu. Monochrome template icons for light/dark menu bars.

**Not implemented:** forced closed-lid operation, schedules, Bag Guard, workload detection, presence mode, CLI and Pro parity. The closed-lid menu item is intentionally disabled. Ordinary IOKit idle assertions cannot prevent lid-close sleep. Do not rely on this preview for unattended work or transport a running Mac in a bag. See [roadmap](Docs/ROADMAP.md).

## Build with GitHub Actions

No local development tools are required. Follow [GitHub-only setup](Docs/GITHUB.md) to upload this repository through your browser. The macOS workflow runs tests, compiles the app, and produces a DMG, app ZIP, and checksums. Download the artifact from a successful Actions run. The current runner targets Apple silicon; the app is ad-hoc signed, not Developer ID signed or notarized. Hardware testing remains necessary. The source scripts are intended for CI.

## Verify the app

After opening the app, select **Keep awake**, then run `pmset -g assertions` in Terminal; look for Wakelane. Select Normal sleep and confirm Wakelane's assertions disappear (other apps may have their own assertions). See [manual test checklist](Docs/TESTING.md).

## Menu bar icon states

| Icon | State |
| --- | --- |
| <img src="Resources/MenuBar/inactive.png" width="20" alt="outline cup"> | Normal sleep |
| <img src="Resources/MenuBar/active.png" width="20" alt="filled cup"> | Keep awake |
| <img src="Resources/MenuBar/display.png" width="20" alt="filled cup with detached display"> | Keep display awake |
| <img src="Resources/MenuBar/closed-lid.png" width="20" alt="filled cup and detached bolt"> | Closed-lid mode (reserved for future release) |
| <img src="Resources/MenuBar/paused.png" width="20" alt="outline cup and pause bars"> | Waiting for power |

## Development

```text
Sources/WakelaneCore/     Portable session policy and safety logic
Sources/Wakelane/         AppKit UI, power assertions, macOS sensors
Tests/                   Portable policy tests
Resources/               Original SVG/PNG icon assets and Info.plist
Scripts/                 macOS app bundle and developer ZIP build scripts
.github/workflows/       CI with macOS DMG and ZIP artifacts
Docs/                    Roadmap, GitHub setup and manual tests
```

Start with [GitHub setup](Docs/GITHUB.md). The CI workflow runs tests, builds an ad-hoc signed app and uploads DMG and ZIP developer preview artifacts. It does not publish a release or install anything.

## Credits and licensing

Inspired by [LidAwake](https://github.com/Vladimir-Podgornyi/LidAwake). This starter is an independent implementation; no LidAwake source or commercial binary was incorporated. License choice is left to the repository owner before public release. The product name, bundle identifier and public visibility are proposed, subject to owner approval.
