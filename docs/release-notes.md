# Release Notes

## 0.1.0-dev

Status: development baseline, not V1 complete.

Summary:

- Establishes the sedlib Ada 2022 library crate and tests child crate.
- Provides the current sed-like engine, public APIs, examples, Ada tooling, and verification gates.
- Keeps compatibility claims limited to sedlib's documented semantics.

Verification:

- `sedlib_tool check`
- `sedlib_tool prove`
- `sedlib_tool coverage`
- `sedlib_tool release-check`

Known Release Scope:

- This development release is not a V1 completeness declaration.
- Release-check success is an automation health signal, not a V1 completion gate.
- The normative V1 baseline remains the project specification and language reference.
- The checked release-completeness status is maintained in `docs/release-status.md`.
