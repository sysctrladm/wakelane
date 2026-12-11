# Native Edition validation

GitHub Actions runs `swift test`, compiles and packages the macOS app and verifies its ad-hoc signature and disk image. Local Linux tests cover the portable session and safety engine, not AppKit or hardware behavior.

## Manual Mac tests

- If upgrading an authorized 0.2.x install, follow [MIGRATION.md](MIGRATION.md) before replacing the app. Repeat verification after reboot.
- Mount the direct DMG and confirm the complete Mailane-style footer, app icon and Applications link. Install in Applications. Confirm About shows 0.3.1.
- Normal sleep: outline cup, no Wakelane power assertion (`pmset -g assertions`).
- Keep awake: half-full cup, system idle sleep prevented; allow display to sleep.
- Keep display awake: full cup, system and display idle sleep prevented.
- AC-only mode: on battery above cutoff, pause cup and no assertion; connect power to resume. Disconnect again and confirm pause. Session deadline does not extend.
- Check all four icons at real menu bar size in light and dark mode. Cup, handle and saucer should not move. Nominal visible artwork height 18 pt; AppKit or system menu bar scaling may change the actual rendered size.
- Confirm session expiration releases all assertions. Verify low battery, thermal and missing-data behavior without deliberately overheating hardware.
- Close lid on a ventilated desk, with no external clamshell setup; confirm normal macOS lid sleep. Reopen and verify session ended. Explicit system sleep and quit also release assertions.
- Verify Launch at login and persisted preferences; verify diagnostics omit privileged helper fields.
- Confirm no WakelaneHelper process/service, no global sleep override, and no privileged executable in the new bundle. Repeat after reboot.

No new signing identity is required; the non-notarized application may require individual Gatekeeper approval.
