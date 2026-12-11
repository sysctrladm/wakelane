# Wakelane development policy

- Obtain owner approval before modifying code, creating patches, incrementing versions, building or publishing. Do not expand an approved change without approval.
- Use supported, stable production releases of tools and dependencies. No alpha, beta, release candidate, nightly, experimental compiler feature or private macOS API in the app or build pipeline.
- Prefer native Swift, AppKit and public IOKit/ServiceManagement APIs. No unnecessary third-party runtime dependencies. Do not reintroduce closed-lid overrides, a privileged helper, system-wide sleep changes or administrator permissions for normal use.
- Pin GitHub Actions to verified full commit SHAs, select exact supported build tool versions, lock all packaging Python requirements with hashes and use stable explicit runner labels. Review security fixes and upgrades; do not silently update pins. Document runner-managed OS tools and image limitations.
- Preserve the approved monochrome cup family (16-point visible height), application icon, RootPrompt branding, and Mailane-style DMG unless the owner explicitly approves a redesign. Keep direct non-ZIP DMG artifacts and stable automatic releases. Include the MIT notice in the app, not as a separate release asset.
- Run core and native smoke tests, validate the signed app and mounted DMG, and verify artifact integrity before publishing. Report exactly what was tested and what remains unverified. Hosted tests do not replace physical Mac checks.
- Keep GitHub-only build and packaging; do not require new development software on the owner's Mac. Preserve ad-hoc signing and clearly disclose the lack of Apple notarization.
- Do not move an existing version tag or overwrite a published DMG. Increment the version for changed distributed binaries; any one-time development exception requires explicit owner approval and manual verification.
- Do not expose credentials, private signing keys, personal information or sensitive diagnostics. Keep release permissions limited and pull requests read-only.
