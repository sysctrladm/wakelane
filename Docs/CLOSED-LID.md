# Experimental closed-lid engine and CI signing

Use a ventilated MacBook on a desk; never test in an enclosed bag. Do not rely on this preview for unattended work. Ordinary mode is unchanged. No kernel extensions, sudoers changes, or Gatekeeper bypasses are needed.

The `SleepDisabled` global setting is managed by the SMAppService daemon in the app bundle. The daemon accepts XPC connections only from code signed with the same leaf certificate and expected Wakelane app identifier; the app reciprocally checks the helper certificate and identifier. Ad-hoc code has no certificate and cannot activate this path. This authenticates the peer to the project identity, not to Apple. It writes a journal before changing the flag and retries restoration if it fails. The watchdog checks every two seconds; leases last at most 20 seconds from a normal UI renewal, and the helper limits total session length. The watchdog can only recover while it is running or restartable. Concurrent third-party changes to the same global flag cannot be fully distinguished. Do not use competing sleep-override apps simultaneously. If removal or system failure prevents recovery, contact the administrator and inspect `pmset -g`; an administrator can restore sleep with `sudo pmset -a disablesleep 0` **only if Wakelane owned the override**. Do not change unrelated power settings.

## Signing and notarization in GitHub

For the free self-signed path, follow [FREE-SIGNING.md](FREE-SIGNING.md). The following is the optional Developer ID path.

Settings → Secrets and variables → Actions → New repository secret. Use your existing Developer ID Application certificate exported as a password-protected P12 (base64 text), not an ad-hoc identity. Never commit certificates, passwords or secrets. No Apple credentials have been configured by this delivery.

- `MACOS_CERTIFICATE_P12_BASE64`
- `MACOS_CERTIFICATE_PASSWORD`
- `MACOS_SIGN_IDENTITY` (full Developer ID Application identity)

Optional notarization (all three required together): `APPLE_ID`, `APPLE_APP_PASSWORD`, `APPLE_TEAM_ID`. Use existing credentials if available. A paid Apple Developer Program membership is generally required for Developer ID distribution. CI signs the helper before the app. Developer ID builds sign and optionally notarize the DMG; self-signed previews leave only the outer DMG unsigned. An ad-hoc build deliberately cannot activate the helper.

## Hardware validation (not performed)

Install from DMG to /Applications, launch, authorize helper via its menu item and System Settings if required. Select closed-lid mode while on a desk and lock manually using Control–Command–Q. Verify with a second machine or timestamped harmless workload. Test AC and battery without external display, timer, explicit stop, app force quit, helper restart, battery cutoff, AC-only unplug, lock behavior and display sleep. Check normal sleep is restored after each test. Verify helper recovery before uninstall or updating. Automatic screen locking is deferred; the system's lock settings determine behavior after display sleep. Test on all supported hardware/OS configurations before production release.
