# Release

Release automation belongs in the Ada `sedlib_tool` executable using `project_tools`.

Current implemented gates are `build`, `format-check`, `docs`, `package`, `test`, `examples`, `coverage`, `prove`, `check`, `release-check`, and `clean`. The `check` gate builds the root library, scans maintained source/docs/examples for tabs and trailing whitespace, validates required documentation files, performs documentation coverage checks, validates release metadata and manifest version consistency, checks example and test-suite inventory, performs package metadata preflight, rejects forbidden non-Ada tooling files, runs AUnit, and builds/runs examples.

`package` runs the package metadata preflight, stages a filtered release source tree with the pin-free release manifest installed as `alire.toml`, removes generated compiler and coverage artifacts, rejects generated archive content, rebuilds and retests the staged tree, cleans it again before archive creation, creates and validates a 7z source archive, extracts the archive, validates the extracted source contents, rebuilds and retests the extracted tree, and writes a SHA-256 file for the archive.

`release-check` runs the implemented `check` gate, validates root and tests Alire manifests with `alr show`, validates the pin-free root release manifest template, performs root and tests release-profile builds with `alr build --release`, validates release notes and the accepted-findings policy, runs the GNATprove legality gate, runs the gcov coverage gate, generates public GNATdoc output into scratch space, and then runs the same staged source archive, extracted rebuild/retest, content-validation, and hash-generation workflow as `package`.

The release workflow is implemented as an Ada gate. A passing `release-check` means the repository automation succeeded; it is not a claim that the sedlib V1 language baseline is complete.

The current release-completeness declaration is maintained in
`docs/release-status.md`. That document is part of the checked documentation set
and defines the conditions that must be met before sedlib may be described as V1
complete.

`sedlib_tool release-check` fails on any mandatory gate failure and succeeds only when the implemented release workflow completes.

`sedlib_tool coverage` runs the instrumented AUnit gate, summarizes root-library gcov results into `coverage/summary.txt`, and enforces the current 42.50% root line-coverage ratchet.

`sedlib_tool prove` runs `alr exec -- gnatprove -P sedlib.gpr --level=0 --mode=check` from the root crate. This is a legality-oriented proof-readiness gate, not a full proof-completion claim.
