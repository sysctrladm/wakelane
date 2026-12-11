# Wakelane validation

GitHub Actions runs `swift test`, compiles and packages the macOS app and verifies its ad-hoc signature and disk image. Local Linux tests cover the portable session and safety engine, not AppKit or hardware behavior.

## Manual Mac tests

- If upgrading an authorized 0.2.x install, follow [MIGRATION.md](MIGRATION.md) before replacing the app. Repeat verification after reboot.
- Mount the direct DMG and confirm the complete Mailane-style footer, app icon and Applications link. Install in Applications. Confirm About shows 0.3.2.
- Normal sleep: outline cup, no Wakelane power assertion (`pmset -g assertions`).
- Keep awake: half-full cup, system idle sleep prevented; allow display to sleep.
- Keep display awake: full cup, system and display idle sleep prevented.
- **Pause when unplugged**: verify it is off on a fresh install and preserves the existing saved choice on upgrade. Test both awake modes with the lid open, battery above cutoff and no thermal warning. While connected to power, enabling the option must leave the active cup unchanged. Disconnect and allow the two-second power polling interval: confirm the paused cup, “Paused” headline, “Waiting for external power” message, continuing countdown and no Wakelane assertions. Reconnect before sleep or expiry and confirm the original active cup and assertions return. Disable the option while paused on battery and verify immediate resumption if safe. Confirm the original deadline does not extend and a stopped session never resumes.
- Check all four icons at real menu bar size in light and dark mode. Cup, handle and saucer should not move. Nominal visible artwork height 16 pt; AppKit or system menu bar scaling may change the actual rendered size.
- Confirm session expiration releases all assertions. Verify low battery, thermal and missing-data behavior without deliberately overheating hardware.
- Close lid on a ventilated desk, with no external clamshell setup; confirm normal macOS lid sleep. Reopen and verify session ended. Explicit system sleep and quit also release assertions.
- Verify Launch at login and persisted preferences; verify diagnostics omit privileged helper fields.
- Confirm no WakelaneHelper process/service, no global sleep override, and no privileged executable in the new bundle. Repeat after reboot.

No new signing identity is required; the non-notarized application may require individual Gatekeeper approval.
