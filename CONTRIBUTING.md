# Contributing to Wakelane

Thanks for helping improve Wakelane. The project prioritizes small, native macOS features, predictable sleep behavior, and clear safety protections.

## Before you start

- Search [existing issues](https://github.com/sysctrladm/wakelane/issues) for duplicates.
- Use the bug or feature request template for public discussion. Report security issues through [SECURITY.md](SECURITY.md).
- Discuss large changes, new dependencies, power-management changes and UI redesigns with the maintainer before implementing them.
- Do not reintroduce privileged closed-lid overrides, remove safety checks or add credential requirements without an explicitly approved change in project scope.

## Working on a change

1. Fork the repository and create a focused branch from `main`.
2. Make the smallest change that addresses the issue. Match existing Swift style, preserve menu bar icon alignment and keep application behavior compatible with macOS 13+.
3. Add or update tests where behavior changes. Update documentation for user-visible changes.
4. Inspect the diff. Never commit signing identities, certificate exports, access tokens, local credentials, build products or sensitive diagnostics.
5. Open a pull request describing the problem, solution, tests performed and limitations. Include screenshots for visual changes when useful; redact private information.

Do not increment the application version or create release tags as part of an ordinary contribution unless requested by the maintainer.

## Build and test

GitHub Actions is the project's standard build environment. A pull request triggers the existing workflow to run tests, compile the macOS app and package a DMG. You do not need to configure signing secrets or a local macOS development toolchain to use CI.

If Swift is already installed locally, `swift test` runs the portable session and safety tests. Linux tests do not compile AppKit or validate macOS hardware behavior. Native build and installer verification require macOS. See [Docs/GITHUB.md](Docs/GITHUB.md) and [Docs/TESTING.md](Docs/TESTING.md).

Power-management changes need real-Mac checks before release. Test using normal macOS sleep, safe battery conditions and ordinary ventilation. Do not deliberately overheat a Mac, bypass hardware protections or force a global sleep override to test behavior.

## Review and licensing

Keep discussion respectful and focused on the project. Maintainers may request changes or decline a proposal to preserve the app's scope and reliability. Contributions are intended to be distributed under the project's [MIT License](LICENSE); submit only material you have the right to contribute.
