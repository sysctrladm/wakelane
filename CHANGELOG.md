# Changelog

All notable changes to Wakelane are documented here. Older entries describe historical development builds and their verification status at the time. For new installations, use the latest Wakelane release.

## 0.3.4 — Compact installer

- Match the Mailane-style 640 × 350-point DMG content layout, with 96-point Finder icons and 13-point labels.
- Center the application and Applications link at (160, 175) and (480, 175), with a silver background, centered arrow and complete footer at 1× and Retina resolutions.
- Retain native Finder window controls, strict signature validation, stable pinned dependencies, 16-point menu bar icons and automatic stable release publishing.

## 0.3.3 — Power-state and menu refinements

- Clarify the power preference as “Pause when unplugged” and display the paused cup beside it.
- Refresh the status item on native power-source notifications, with the existing two-second polling fallback, including while the menu is open.
- Use the evaluated session decision for assertion release and resumption; preserve the original session deadline and battery and thermal protections.
- Extend regression and native smoke tests for both awake modes and simulated unplug/reconnect transitions.
- Retain the approved 16-point cup icons, stable pinned build dependencies, strict DMG verification and automatic stable release publishing.

## 0.3.2 — First public release

- Public release documentation and MIT license added; the application and its version remain unchanged.
- Includes ordinary system and display idle-sleep prevention, timers, AC-only mode, battery and thermal protections, and optional launch at login.
- Ad-hoc signed, non-notarized Apple Silicon DMG for macOS 13 or later.
- Fresh installs require no privileged helper. Users who authorized the 0.2.x helper must follow the [migration guide](Docs/MIGRATION.md) before upgrading.

- Uniformly scale all four cup icons to 16-point nominal visible height (80% of original v0.3.0 dimensions).
- Reduce fixed status item width from 31 to 28 points; preserve cup geometry and relative stroke weights.
- Application icon, power engine, legacy migration, DMG and CI workflow unchanged.

## 0.3.1 — Menu bar sizing

- Uniformly scale all four cup icons to 18-point nominal visible height (90% of the previous dimensions).
- Reduce fixed status item width from 34 to 31 points; retain cup geometry, internal indicators and relative stroke weights.
- Application icon, power engine, legacy migration, DMG and CI workflow unchanged.

## 0.3.0 — Simplified sleep management

- Remove closed-lid mode, bundled root daemon, XPC and certificate signing requirements.
- Add one-time, explicitly authorized legacy migration script; verify daemon unloading and restore only a journal-owned sleep override. Historical background item metadata may remain disabled.
- Four liquid-level cup states with identical vector geometry, 20-point nominal visible height and a fixed 34-point status item.
- Replace Coffee + Energy branding with monochrome outline cup, including app and DMG volume icon.
- Preserve ordinary idle-sleep assertions, safety policy, timers, login items, Mailane-style installer and direct DMG delivery.
- Native macOS build and hardware verification pending.

## 0.2.5 — Closed-lid diagnostics and visual corrections

- Surface startup/helper failures with copyable diagnostics, registration and restoration status. Prevent stale assertions after immediate activation rejection; use per-request IDs for asynchronous callbacks.
- Resolve the lid sensor by IOKit service class and report specific preflight, recovery journal and power-setting errors. Existing certificate pinning, safety limits, journal and watchdog remain mandatory. Hardware activation is still unverified.
- Render all five menu bar symbols at 18 pt with slightly stronger strokes, fixed cup geometry and fixed item width.
- Increase Mailane-style DMG window to 740 × 440 pt and use a two-resolution background with footer padding.
- Keep self-signed preview DMG container unsigned while retaining signed app/helper; Developer ID builds remain signed. Direct DMG downloads and CI timeouts unchanged.

## 0.2.4 — Installer and CI refinement

- Avoid the hanging trust-removal operation on disposable hosted macOS runners; retain temporary private key and keychain cleanup.
- Bound the build and release jobs to ten minutes each and signing cleanup to one minute.
- Upload a single raw DMG with upload-artifact v7; download the matching artifact with v8 for optional tagged releases.
- Match the Mailane-inspired installer layout with heading, instructions, centered arrow and platform footer.
- Signing credentials, certificate validation, closed-lid engine and menu bar icons unchanged. Native build, Finder appearance and hardware behavior still need validation.

## 0.2.3 — Signing workflow fix

- Replace generic CA-chain verification of the pinned self-signed leaf with native macOS code-signing trust validation.
- Keep the existing signing identity, certificate fingerprint checks and positive/negative app/helper signature checks.
- Attempt to remove runner-local trust even if verification fails.
- No power engine, icons or installer design changes. Native signing and hardware validation remain pending.

## 0.2.2 — Experimental free signing

- Accept a persistent self-signed or Developer ID leaf certificate; enforce exact certificate and peer identifier for XPC. Ad-hoc builds remain blocked.
- Add one-time credential setup script and GitHub signing workflow; verify signatures before packaging. Self-signed builds are not notarized.
- Render all five icons at 17.6 × 16 pt, keeping the fixed 30-point slot.
- Replace installer with compact Portlane-inspired arrow-only design and visible app extension.
- Tagged releases require a signing certificate; the only application release asset is the DMG.
- Native authorization, hardware sleep behavior and Finder layout still require validation.

## 0.2.1 — menu bar alignment

- Fixed cup and saucer geometry and position in all five states.
- Detached steam for inactive and awake states, with aligned display, bolt and pause markers.
- Fixed 30-point status item width; consistent 22 × 20-point template assets at 1x and 2x.
- No power-engine, helper or installer changes.

## 0.2.0 — experimental preview

- Distinct display and closed-lid icon mapping.
- Signed privileged helper source, session leases and recovery journal.
- Styled DMG-only CI artifacts and direct prerelease download on version tags.
- Automatic screen locking deferred; hardware and native compile verification pending.


## 0.1.2 — distinct display-awake icon

- Add detached display marker and Retina assets.
- Select distinct system and display mode icons in the status bar and menu.
- Test icon mapping for active, paused and stopped sessions.

## 0.1.1 — menu bar icon refinement

- Larger, vertically centered cups in unmarked states, consistent stroke weight and detached lightning/pause markers.
- Explicit 1x and 2x template image representations for non-Retina and Retina displays.
- Closed-lid icon remains a preview only; the engine is not implemented.

## 0.1.0 — developer preview

- Original Wakelane monochrome coffee-and-energy icon system.
- Native macOS menu bar interface, idle sleep assertions and timed sessions.
- AC-only pause, battery cutoff, thermal safety and bounded assertion leases.
- Login item integration, local diagnostics, portable safety tests, build and GitHub CI scripts.
- Closed-lid override intentionally unavailable pending hardware and privileged-helper validation.
