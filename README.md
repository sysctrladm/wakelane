<p align="center">
  <img src="Resources/Branding/logo-dark.png" alt="Wakelane app icon" width="120">
</p>

<h1 align="center">Wakelane</h1>

<p align="center">
  <strong>A lightweight, native menu bar utility to keep your Mac awake.</strong><br>
  Stay awake. Stay productive.
</p>

<p align="center">
  <a href="https://github.com/sysctrladm/wakelane/releases/latest"><img alt="Version 0.3.2" src="https://img.shields.io/badge/version-0.3.2-24292f?style=flat-square"></a>
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-24292f?style=flat-square">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/architecture-Apple%20Silicon-24292f?style=flat-square">
  <img alt="No telemetry" src="https://img.shields.io/badge/telemetry-none-2e7d65?style=flat-square">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-24292f?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/sysctrladm/wakelane/releases/latest"><strong>Download for macOS</strong></a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/sysctrladm/wakelane/issues">Report an issue</a> ·
  <a href="https://rootprompt.ir/">RootPrompt</a>
</p>

---

## Overview

Wakelane brings simple sleep management into your Mac's menu bar. Keep an idle Mac awake during downloads, presentations or long-running tasks, keep the display on when needed, and return to normal macOS sleep with a single menu selection.

Built with Swift, AppKit and native IOKit power assertions, without bundling a web runtime or requiring a privileged background helper. Wakelane works locally and does not collect telemetry.

## Features

| | |
| --- | --- |
| **Sleep management** | Prevent system idle sleep, keep both the system and display awake, or return to normal macOS sleep. |
| **Session timers** | 15 or 30 minutes, 1, 2 or 4 hours, or unlimited. |
| **Power awareness** | Optional **Pause when unplugged** pauses an eligible session on battery and resumes it when external power returns. |
| **Safety** | Configurable low-battery cutoff and automatic protection against serious or critical thermal pressure and unavailable required safety data. |
| **Appearance** | Four monochrome coffee cup states with consistent 16-point nominal artwork, resolution-independent vector drawing and native menu bar integration. |
| **Convenience** | Optional launch at login, saved preferences, session status and local power diagnostics. |
| **Privacy** | No user account, telemetry, automatic log uploads or privileged helper required for normal operation. |

## Download & installation

| Requirement | Details |
| --- | --- |
| System | macOS 13 Ventura or later |
| Architecture | Apple Silicon (M series, arm64) |
| Package | Apple Silicon DMG |
| Additional software | None |

1. Download `Wakelane-0.3.2-arm64.dmg` from [GitHub Releases](https://github.com/sysctrladm/wakelane/releases).
2. Open the DMG and drag **Wakelane** into **Applications**, following the installer's on-screen guide.
3. Launch Wakelane from Applications and look for the coffee cup in the menu bar. Wakelane does not require a Dock icon.
4. Eject the installer disk image.

No additional software or development tools are required. The source archives are not installers. If no DMG is listed yet, the public release is not available. See the [all releases page](https://github.com/sysctrladm/wakelane/releases) for published versions.

> **First launch:** Public builds are ad-hoc signed, not Apple-notarized. macOS may block the first launch. If you trust the official download, use the app-specific **Open Anyway** option in System Settings → Privacy & Security, when offered. Never disable Gatekeeper or bypass a malware warning.

## How to use

Click the cup in the menu bar, set **Duration for next session**, and select an operating mode.

| Cup state | Mode | Behavior |
| --- | --- | --- |
| Empty outline | Normal sleep | macOS manages sleep normally. |
| Half-full | Keep awake | Prevent system idle sleep; the display may sleep. |
| Full | Keep display awake | Prevent system and display idle sleep. |
| Pause bars | Paused | Waiting for external power when **Pause when unplugged** is enabled. |

Use **Normal sleep** or **End session** to stop. Changing the duration applies to the next session. **Pause when unplugged** is off by default. When enabled, an eligible session releases its sleep assertions on battery and resumes on external power if it is still running. The paused cup appears and the countdown continues. Paused and unlimited sessions still respect battery and thermal protections.

## Security & privacy

- Wakelane uses process-owned native power assertions instead of changing global sleep settings during normal operation. Assertions are released when the session stops or the application quits.
- Battery protection ends a session on battery at or below the selected threshold (20% by default; configurable from 10% to 50%). Thermal protection ends a session at serious or critical thermal pressure. Missing required safety data also ends the session.
- Ordinary lid closure and explicit system sleep remain under macOS control. An OS sleep notification ends the active session; Wakelane does not restart it automatically after wake.
- Preferences are stored locally using macOS UserDefaults. Diagnostics are copied manually through **Copy diagnostics**. No telemetry, user accounts or automatic log uploads are implemented.
- Launch at login is optional and does not automatically start an awake session. No administrator privileges or root background service are needed for normal use.

> **Power and thermal safety:** Wakelane prevents idle sleep, not all forms of sleep. Safety protections do not replace proper ventilation or normal macOS power management.

<details>
<summary><strong>Upgrades and legacy helper migration</strong></summary>

For Wakelane 0.3.x, quit the old application and replace it in Applications. Check your launch-at-login setting after upgrading.

If you authorized the experimental privileged helper in a 0.2.x build, complete the [one-time migration](Docs/MIGRATION.md) before replacing the old application. Use the migration script from the source checkout or matching source archive; the new DMG does not contain it. Do not re-enable a disabled historical Wakelane helper entry. Fresh installs require no migration.

</details>

<details>
<summary><strong>Compatibility and current limitations</strong></summary>

- The distributed package targets Apple Silicon; an Intel DMG is not provided for this release.
- Closed-lid sleep prevention is not supported. Wakelane does not change standard macOS clamshell behavior.
- The current session ends on system sleep or application quit. It does not automatically restart after wake or relaunch.
- **Pause when unplugged** preserves the original deadline. A session that expires, ends on system sleep, or fails a safety check will not resume automatically.
- Updates are downloaded manually from GitHub Releases. Public builds are not Apple-notarized.

</details>

## Support

Found a problem? Open a [GitHub issue](https://github.com/sysctrladm/wakelane/issues) with your Wakelane version, macOS version, Mac model or processor, affected mode and steps to reproduce it. Use **Copy diagnostics** in the menu if relevant. Review diagnostic text before sharing and never include passwords, tokens, private keys or personal information.

For security vulnerabilities, use the private reporting instructions in [SECURITY.md](SECURITY.md). Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md).

Builds are produced by [GitHub Actions](.github/workflows/ci.yml) using a macOS 15 runner, Swift Package Manager tests and native macOS compilation. See [manual testing](Docs/TESTING.md) and the [build and release guide](Docs/GITHUB.md). The minimum deployment target is macOS 13; the CI runner does not constitute a full hardware or OS-version test matrix.

## License

Wakelane is free and open source under the [MIT License](LICENSE). Inspired by [LidAwake](https://github.com/Vladimir-Podgornyi/LidAwake), with an independent implementation. Wakelane is not affiliated with or endorsed by Apple.

---

<p align="center">
  Developed by <strong>Mohammad Naeim</strong> · <a href="https://rootprompt.ir/">RootPrompt</a><br>
  © 2026 RootPrompt
</p>
