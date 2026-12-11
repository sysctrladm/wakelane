# Roadmap

## v0.1.0 — foundation

Native menu, ordinary power assertions, sessions, safety policy, approved original monochrome assets, diagnostics, login items, tests and build workflow. macOS compilation and physical verification pending.

## v0.2.0 — closed-lid engineering gate

Research supported mechanisms on target MacBook models. Design a minimal signed, authenticated XPC helper only if required. Validate whether a reversible change is technically feasible on each supported macOS version. Fail closed: time-limited leases, exact original-setting restoration, crash/reboot/uninstall recovery, safe defaults, screen lock and no persistent `sudoers` changes. Closed-lid override must be explicit opt-in and not available until hardware tests pass. If reliable restoration cannot be demonstrated, do not ship the feature. Never guarantee bag safety.

## v0.3.0 — workloads

Watched processes and explicit command completion, CPU/network/disk activity, idle policies, export/download detection; distinguish heuristics from confirmed process exit.

## v0.4.0 — advanced power modes

Schedules, external-display integration, Bag Guard research, profiles, bounded presence mode and opt-in notifications. Confirm upstream feature parity independently against the public product descriptions.

## v0.5.0 — developer tools

CLI and Apple Shortcuts, activity history, diagnostics and integrations (e.g. Portlane).

## v1.0.0 — release gate

Hardware test matrix, security review, accessibility, localization, Developer ID signing/notarization, update policy, license approval and documented support matrix. All advanced features free if owner confirms the proposed distribution model.
