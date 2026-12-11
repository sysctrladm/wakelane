# Free signing for the closed-lid developer preview

No paid Apple Developer membership or local compiler is required. A stable self-signed certificate is not Apple notarization. This path is experimental until a GitHub build and real MacBook test succeed. The certificate is a private project signing identity, not a public CA. GitHub builds, tests, signs and packages the DMG. The only local setup is generating the identity with built-in macOS tools and authorizing the helper.

## One-time setup

From the Wakelane repository, run `bash Scripts/create-signing-identity.sh`. It generates a password-protected PKCS#12 identity and the public certificate in `~/.wakelane-signing`, outside Git. It refuses to overwrite an existing identity. The private key is not printed. Keep an encrypted backup of the P12 and password; reuse this identity for every release. Never commit or share the private key, base64 P12, or password in chat.

Open https://github.com/sysctrladm/wakelane/settings/secrets/actions and add these repository secrets (one by one):

| Name | Run this command to copy the value, then paste into GitHub |
| --- | --- |
| `MACOS_CERTIFICATE_P12_BASE64` | `pbcopy < ~/.wakelane-signing/p12-base64.txt` |
| `MACOS_CERTIFICATE_PASSWORD` | `tr -d '\n' < ~/.wakelane-signing/password.txt \| pbcopy` |
| `MACOS_SIGN_IDENTITY` | `tr -d '\n' < ~/.wakelane-signing/identity.txt \| pbcopy` |

Clear the clipboard after entering secrets with `printf '' | pbcopy`. Limit write access to this repository; a modified workflow running on a trusted branch could access the signing key. Do not expose secrets to pull requests. The P12 and password are both necessary for release signing.

For v0.2.5, reuse all three existing secrets and the original certificate. The workflow pins the imported leaf fingerprint, checks expiration, adds scoped runner-only code-signing trust and uses `security verify-cert -p codeSign` rather than treating the self-signed leaf as a CA. Any validation failure stops the build.

Push the approved update. The main workflow imports the certificate into a disposable keychain, adds code-signing-only trust for the self-signed certificate on the ephemeral runner, signs both binaries and checks the expected requirements. The build must pass before tagging. With no secrets, main builds remain ad-hoc (ordinary modes only); tagged releases now require certificate signing. The tag must match the app version. A self-signed build skips Apple notarization and does not use Apple's timestamp server. CI removes temporary signing files and keychain; scoped runner trust is left to disposal of the fresh GitHub-hosted VM to avoid a known hanging trust-removal command. Do not reuse this cleanup policy on persistent self-hosted runners.

## Install and authorize

1. End any Wakelane session and quit the old app. Do not update while a sleep override is active. Download the certificate-signed DMG from Actions or Releases; drag Wakelane to Applications.
2. If macOS blocks launch, use the normal per-app approval in System Settings > Privacy & Security, if offered. Do not disable Gatekeeper or SIP. Only approve the copy you built from your own repository.
3. If the local signing certificate needs trust for code validation or daemon registration, verify the SHA-256 fingerprint of your own public certificate (printed by the setup script) and configure only code-signing trust. The built-in command is `sudo security add-trusted-cert -d -r trustRoot -p codeSign -k /Library/Keychains/System.keychain ~/.wakelane-signing/certificate.cer`. This affects trust of code signed with your own certificate, not SSL or every certificate. Do not import arbitrary downloaded certificates or use Always Trust for all policies. Only do this on your own test Mac if needed. Remove it when no longer needed, after ending sessions and removing the helper, with `sudo security remove-trusted-cert -d ~/.wakelane-signing/certificate.cer`. Local policy or macOS version may still reject this approach.
4. Open Wakelane > Authorize closed-lid helper. Approve the daemon in System Settings > General > Login Items & Extensions if requested, then select Closed-lid mode again. The helper is included in the app; no third-party software is installed. If authorization or XPC fails, the mode remains inactive. Copy diagnostics and report the exact error.
5. Test on a ventilated desk, no external display, first AC then battery above cutoff. Lock the screen manually (Control-Command-Q), start with a short session, verify closed-lid mode and test background activity from a second device or a timestamped harmless process. Reopen, end session, check `pmset -g` and normal sleep. Test crash recovery before relying on the feature. Never operate in a bag. See CLOSED-LID.md and TESTING.md.

A successful codesign check is not proof that macOS will register the daemon or that closed-lid sleep is prevented. If the signed build fails, do not remove authentication or enable unrestricted root operations. Keep ordinary modes available and investigate the exact failure.

## v0.2.5 troubleshooting

The self-signed preview DMG is intentionally unsigned as a container; the app and helper are still signed with the same original certificate. This does not bypass Gatekeeper or promise warning-free launch. For a trusted build, use Apple's normal per-item approval if offered. Developer ID signing/notarization remains supported.

When Start fails, select Copy diagnostics in the new error alert or menu. It records the registration status, XPC error, last helper response and restoration acknowledgement. Report those details, not your signing secrets. Do not remove signature checks or force sleep settings to make the icon active. The lid sensor is now discovered by IOKit service class instead of a fixed path; actual sensor and sleep override behavior still needs hardware testing.
