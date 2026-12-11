<p align="center">
  <img src="Resources/Branding/logo-dark.png" width="128" alt="Wakelane outline coffee cup icon">
</p>
<h1 align="center">Wakelane</h1>
<p align="center"><strong>Stay awake. Stay productive.</strong></p>
<p align="center">A lightweight, native macOS menu bar utility to keep your Mac awake when you need it.</p>
<p align="center">
  <a href="https://github.com/sysctrladm/wakelane/releases/tag/v0.3.2"><img alt="Version 0.3.2" src="https://img.shields.io/badge/version-0.3.2-24292f"></a>
  <img alt="macOS 13 or later" src="https://img.shields.io/badge/macOS-13%2B-24292f">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple%20Silicon-arm64-24292f">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-24292f"></a>
</p>
<p align="center"><a href="https://github.com/sysctrladm/wakelane/releases/tag/v0.3.2"><strong>Download Wakelane v0.3.2</strong></a> · <a href="https://github.com/sysctrladm/wakelane/releases">All releases</a> · <a href="CHANGELOG.md">What's new</a></p>

## Overview

Wakelane lives in your Mac's menu bar. Keep an idle Mac awake while a download, presentation or long-running task finishes, or keep the display on when you need it. Return to normal macOS sleep with a single menu selection.

The Native Edition is free and open source, written in Swift using AppKit and native IOKit power assertions. It does not override lid closure or require a privileged background helper.

## Features

| Feature | Description |
| --- | --- |
| System idle-sleep prevention | Keep the Mac awake while allowing its display to sleep. |
| Display idle-sleep prevention | Keep both the system and display awake. |
| Session timers | 15 or 30 minutes, 1, 2 or 4 hours, or unlimited. |
| AC-only operation | Pause on battery when enabled; resume on power if the session is still eligible. |
| Battery protection | Stop on battery at a configurable threshold from 10% to 50% (default 20%). |
| Thermal protection | End a session at serious or critical thermal pressure, or if required safety data is unavailable. |
| Native menu bar icons | Empty, half-full, full and paused coffee cups, with consistent 16-point nominal artwork. |
| Launch at login | Optional macOS login item; launching does not automatically start an awake session. |
| Local diagnostics | Copy app version, power state, session and safety information when troubleshooting. |

## Download and install

**Requirements:** macOS 13 (Ventura) or later; Apple Silicon (arm64). The distributed DMG is for Apple Silicon; Intel builds are not provided as part of this release.

1. Open the [v0.3.2 release](https://github.com/sysctrladm/wakelane/releases/tag/v0.3.2) and download `Wakelane-0.3.2-arm64.dmg` under Assets.
2. Open the DMG and drag Wakelane into Applications.
3. Launch Wakelane from Applications. Look for its coffee cup in the menu bar, rather than a Dock icon.
4. Eject the installer disk image.

The source archives on GitHub are not application installers. No account, subscription, additional runtime or developer toolchain is required to use the installed app.

> **macOS security notice:** Wakelane is ad-hoc signed, not Developer ID signed or Apple-notarized. macOS may block the first launch. Only proceed if you trust the official release. Review the warning and, if macOS offers it, use the per-app Open Anyway option in System Settings → Privacy & Security. Do not disable Gatekeeper or remove security protections globally. If your Mac's security policy prevents launching the app, respect that policy.

## How to use

Click the cup in the menu bar. Set **Duration for next session**, then choose the desired mode:

| Cup state | Mode | Behavior |
| --- | --- | --- |
| Empty outline | Normal sleep | No Wakelane sleep assertion; macOS manages sleep normally. |
| Half-full | Keep awake | Prevent system idle sleep; the display may sleep. |
| Full | Keep display awake | Prevent system and display idle sleep. |
| Pause bars | Waiting for power | AC-only session paused on battery, if other safety conditions are met. |

Use **Normal sleep** or **End session** to stop. Changing the duration setting applies to the next session. A paused session retains its original deadline. Unlimited sessions still respect battery and thermal safety.

Wakelane prevents *idle* sleep, not all forms of sleep. Explicit system sleep and ordinary lid closure remain under macOS control. An OS sleep notification ends the active session; Wakelane does not automatically restart it after wake. Normal macOS clamshell behavior is not modified.

### Upgrading from an older version

For current Native Edition installs (0.3.x), quit the old app and replace it in Applications. Check your login-item preference after upgrading.

**If you authorized the privileged helper in a 0.2.x build, complete the [one-time legacy migration](Docs/MIGRATION.md) before replacing the old app.** The new DMG does not contain the old helper or a migration executable. Use the migration script from the source checkout or matching release source archive. Fresh installations do not require this step.

## Privacy and safety

The current application works locally. Its preferences are stored using macOS UserDefaults, and its diagnostics are copied to the clipboard only when requested. The app does not implement analytics, telemetry, account sign-in or automatic update checks. Review diagnostic text before sharing it publicly. GitHub handles release downloads and issue reporting separately.

Power assertions are process-owned and short-lived, and the app releases them when stopping or quitting. Wakelane does not write global sleep settings in normal operation. The separately invoked legacy migration script is the only supported administrative cleanup path for authorized old builds. Safety protections are not a substitute for good ventilation or ordinary macOS power management.

## Development and distribution

- **Language:** Swift; native AppKit, IOKit and ServiceManagement.
- **Tests:** portable session and safety tests using Swift Package Manager, plus manual macOS verification.
- **Builds:** GitHub Actions compiles, tests, ad-hoc signs and packages the app in a drag-to-Applications DMG. No custom signing secrets are needed for Native Edition.
- **Source:** [Sources](Sources), [tests](Tests) and [build scripts](Scripts).

Read the [contribution guide](CONTRIBUTING.md), [GitHub build and release guide](Docs/GITHUB.md) and [manual validation checklist](Docs/TESTING.md). The [roadmap](Docs/ROADMAP.md) contains proposals, not promised features.

## Support and contributions

Use [GitHub Issues](https://github.com/sysctrladm/wakelane/issues/new/choose) for reproducible bugs or feature requests. For security concerns, follow the [security policy](SECURITY.md) instead of publishing sensitive details.

See the [changelog](CHANGELOG.md) for the version history. Earlier 0.2.x builds were experimental and are not recommended for new installations.

## License and credits

Wakelane is released under the [MIT License](LICENSE). Inspired by [LidAwake](https://github.com/Vladimir-Podgornyi/LidAwake), with an independent implementation. Apple and macOS are trademarks of Apple Inc.; Wakelane is not affiliated with or endorsed by Apple.

Other projects from the same GitHub account: [Portlane](https://github.com/sysctrladm/portlane) · [Mailane](https://github.com/sysctrladm/mailane).

<p align="center">Designed for your Mac.</p>
