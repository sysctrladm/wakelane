# GitHub-only build and release

Use existing Git to push source. GitHub Actions performs all builds and tests. No local development toolchain installation required.

1. Commit and push source to `main`, then open the repository's Actions tab.
2. A successful `Build Wakelane DMG` run produces one direct `.dmg` artifact (for example `Wakelane-0.3.2-arm64.dmg`). Open the run summary and download it directly; no ZIP extraction is needed.
3. Successful `main` builds automatically publish an unpublished application version as a stable release. The workflow creates the version tag if needed. An existing version tag must match the application and packaging source; an already published stable DMG is never overwritten. Tag-triggered builds and manual runs on `main` are also supported. Pull requests never publish.
4. Check the release job, then the Releases page. GitHub adds source archives automatically; the only uploaded release asset is the DMG, with the MIT notice inside the app bundle.
5. Existing 0.2.x users who authorized the helper must complete [migration](MIGRATION.md) before installing the new app. Fresh installs skip that step.

## Build and verification

The ARM64 macOS 15 runner explicitly selects Xcode 16.4 (16F6, macOS SDK 15.5) and Python 3.13.17. GitHub Actions use full commit SHA pins; `Scripts/requirements-pip.txt` and `Scripts/requirements-dmg.txt` lock the pip bootstrap and packaging wheels with SHA-256 digests. The release runner is Ubuntu 24.04 LTS with the same exact Python version. Runner-provided OS tools (including Git, GitHub CLI, jq and shell utilities) and the hosted image receive platform updates; this is not a byte-for-byte reproducible build.

Core tests and native smoke tests must pass before packaging. The build verifies the app's signature, architecture, minimum OS, license, metadata and mounted installer. A SHA-256 comparison verifies the same DMG bytes reach the release job. The native smoke tests exercise real cup rendering and process-owned power assertions on macOS, not physical sleep, battery, thermal or visual menu bar behavior on all supported Macs.

Current Wakelane builds do not read signing or notarization secrets. The app is ad-hoc signed, not notarized. Keep legacy credentials until migration has been verified; delete only unneeded secrets afterwards.

If a sole-user development release needs a one-time replacement under the same version, obtain explicit owner approval, verify the new build and handle the old release/tag manually. Do not silently overwrite an existing asset or move a tag. Once distributed, increment the version for changed binaries.
