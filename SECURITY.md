# Security policy

## Supported versions

| Version | Security support |
| --- | --- |
| 0.3.2 (current Native Edition) | Reports welcome |
| 0.3.0–0.3.1 | Upgrade to 0.3.2 |
| 0.2.x and earlier | Legacy development builds; upgrade after any required migration |

This policy does not promise a response or fix within a particular time. Support is provided on a best-effort basis.

## Reporting a vulnerability

Please do not publish exploitable details, secrets or proof-of-concept attacks in public issues or pull requests.

Use GitHub's [private vulnerability reporting page](https://github.com/sysctrladm/wakelane/security/advisories/new) if private reporting is enabled. If it is unavailable, open a public issue requesting a private reporting channel, without including vulnerability details or sensitive information. The maintainer can arrange a private channel.

Include the affected Wakelane version, macOS version, hardware architecture, expected and actual behavior, minimal safe reproduction steps, and the potential impact. Redact personal paths, device identifiers, passwords, tokens and signing material. Do not attach private keys or certificate exports.

Please allow reasonable time for investigation and coordinated disclosure. Avoid testing that puts devices, data or other users at risk.

## Security model

Native Edition uses process-owned IOKit idle-sleep assertions, not a system-wide lid override. No root helper, XPC service or custom signing credentials are required for normal operation. The legacy migration script is a separately invoked, one-time administrative operation; see [Docs/MIGRATION.md](Docs/MIGRATION.md).

Official DMGs are distributed through [GitHub Releases](https://github.com/sysctrladm/wakelane/releases). The application is ad-hoc signed and not Apple-notarized. Ad-hoc signing does not establish a verified developer identity. Do not disable Gatekeeper, SIP or other system-wide security protections to install it.
