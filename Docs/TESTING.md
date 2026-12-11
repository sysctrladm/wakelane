# Validation checklist

## Automated

`swift test` runs deterministic policy tests for deadlines, unlimited sessions, AC-only pause/resume, low battery, unknown sensors and thermal state. These tests do not exercise IOKit, AppKit, actual sensors or hardware sleep. Linux only builds WakelaneCore. GitHub CI adds macOS compilation and packaging. No claims of physical verification are made.

## macOS manual checks (before tagging)

- Launch from Applications. Verify only menu bar icon is shown, no Dock icon. Check both system appearances and menu bar scale. Switch repeatedly between normal sleep, keep awake and keep display awake; check that the cup, saucer and adjacent menu bar items do not move. Verify paused state by unplugging AC during an AC-only session. Check the closed-lid icon on an authorized signed build only. All five icons use a fixed 19.8 × 18-point rendered image, a 30-point status item and detached markers.
- With no active session, `pmset -g assertions` should not list Wakelane assertions. Other apps may still prevent sleep.
- Keep awake: check the Wakelane system assertion appears; display can still sleep. Keep display awake: confirm both Wakelane assertion types exist. Stop: confirm both are gone. Use `pmset -g assertions` again after 20 seconds to check renewal.
- Set 15-minute duration, confirm countdown and removal at expiry. Change duration for next session without altering current session. Verify unlimited mode can be ended manually.
- Enable AC-only and unplug at a safe charge level above cutoff. Check outline cup with pause bars and no Wakelane assertions. Reconnect before expiry; verify renewed assertions. Let a paused session expire and confirm no resume.
- Choose battery cutoff above current safe battery charge (if possible). Verify the session is ended on battery without auto-resume. Do not intentionally overheat or deeply discharge hardware; thermal and bad sensor outcomes are covered by policy tests, real-world sensor mapping remains to verify.
- Trigger normal sleep through the Apple menu, wake and confirm session ends. Closing lid should follow ordinary macOS behavior (not an override).
- Quit app and verify no Wakelane assertions. For abrupt termination, use Activity Monitor Force Quit and confirm assertions disappear. On a test Mac with no critical work, suspend app briefly and verify timeout leases expire, then resume and stop. Record discrepancies before release.
- Enable/disable Launch at login from installed app; verify System Settings and restart. It must start inactive. Check Copy diagnostics and About.
- Test on MacBook with battery and desktop Mac without battery, and on each intended macOS release/architecture. Record exact model, OS and outcome.

Do not treat CI, simulated sensors or successful packaging as evidence that actual closed-lid operation or thermal behavior works.

## v0.2.0 additional tests

See CLOSED-LID.md for the signed-helper test matrix. No native hardware checks were performed in the Linux development environment. The DMG window and background must be checked on the actual macOS build. Verify the app and Applications link appear without overlapping labels, then test copying to Applications.

## v0.2.4 CI and installer checks

- Verify a successful main run finishes without the trust-removal hang, within the ten-minute job limit. The cleanup step has a one-minute limit.
- Download the single `.dmg` from Actions and confirm it is a disk image, not a ZIP. A release tag is optional. Verify tagged release download independently.
- Mount the DMG: check heading, instructions, centered arrow, native app and Applications icons, labels, footer, and no clipped or overlapping elements. Drag to Applications.

## v0.2.5 checks

- Verify all five status symbols at 18 pt on a physical Mac; cup position and 30 pt item width stay fixed.
- Mount the 740 × 440 installer and inspect both footer lines at normal and Retina scale; Finder settings may override extension visibility.
- Confirm `hdiutil verify` passes and the enclosed app and helper still meet the pinned signing requirements. A self-signed preview has an unsigned outer DMG; normal Gatekeeper approval may still be necessary.
- On a ventilated MacBook, choose a short closed-lid session. The lightning icon must only appear after an authenticated helper confirms SleepDisabled. If activation fails, record the error alert and Copy diagnostics (including helper event and restoration acknowledgement). Check `pmset -g` before closing the lid. Use `sudo launchctl print system/ir.rootprompt.wakelane.helper` and `log show --last 5m --predicate 'subsystem == "ir.rootprompt.wakelane"' --style compact` if needed. No hardware verification is implied by unit tests.
- If a safety condition fails before activation, an error should appear and no Wakelane assertion should be created. Cancel a pending session and verify no stale reply changes the icon or activates another session. Stop an active session and verify the Wakelane override is released. Test timeout and crash recovery without deliberate overheating or discharge.
