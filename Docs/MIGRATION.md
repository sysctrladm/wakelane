# Migrate from Wakelane 0.2.x to 0.3.0

Fresh installs can skip this page. Existing users who authorized the closed-lid helper must complete this one-time migration **before replacing the old app**. The Wakelane 0.3.x DMG contains no privileged helper, no XPC service and no migration executable.

1. In the old app, select Normal sleep, then quit Wakelane completely. Keep the lid open. Do not start another session.
2. In your updated source checkout, run `bash Scripts/migrate-legacy-helper.sh`. Read the confirmation and approve the one-time administrator prompt. It uses only macOS built-in tools; no development tools are needed. Do not run it on GitHub Actions.
3. The script disables the exact legacy launchd service label persistently, unloads it, and verifies no helper process remains. It reads the old root-owned recovery journal and only restores the global sleep flag if that journal proves Wakelane previously owned it. Unknown or inconsistent state stops migration. If the script reports STOP, do not install the new version yet; share the error (not passwords or certificate material).
4. After the success message, install the new DMG into Applications and replace the old bundle. Open System Settings → General → Login Items & Extensions. If an old Wakelane background helper entry remains, leave it disabled. Enable the normal app's Launch at login only if desired; macOS may request approval again because the signing identity changed.
5. Verify `pmset -g` shows `SleepDisabled 0` or no such field, and `sudo launchctl print system/ir.rootprompt.wakelane.helper` reports that the service cannot be found. Restart and check again to confirm persistent disabling.

The script uses launchd disable/bootout, not `SMAppService.unregister()`: the old signed app does not expose an unregister action and the new ad-hoc app cannot safely assume its registration identity. macOS may retain historical background-item registration metadata; this is not a running daemon. The script does not reset all background items or alter unrelated services, certificate trust, Gatekeeper or SIP. Keep your old signing identity backed up until migration is verified. GitHub Secrets are no longer used by the new workflow; you may remove them afterwards if you do not need legacy builds. Do not delete shared credentials used elsewhere.

Hardware verification is required. If the old override is active without a journal, or any verification fails, stop and investigate rather than forcing a global sleep reset.
