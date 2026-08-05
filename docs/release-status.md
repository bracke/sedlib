# Release Status

Current status: development baseline, not V1 complete.

Release status classification: development snapshot.

A passing `sedlib_tool release-check` means the implemented repository
automation completed successfully for the current source tree. It does not mean
the full sedlib V1 language, testing, proof, documentation, and release baseline
has been completed.

Release-check is an automation health gate, not a V1 completion gate.

Latest verification:

* On 2026-08-03, `sedlib_tool release-check` passed for the 0.1.0-dev
  development snapshot, including release-profile builds, AUnit, examples,
  GNATprove legality checking, coverage, GNATdoc generation, source archive
  creation, archive validation, extracted rebuild, extracted retest, and archive
  hash generation.

The project may declare V1 complete only after all of these are true:

* the language reference covers every supported portable and extended command;
* every documented command, address form, range form, resource operation,
  diagnostic, and limit has success and failure tests;
* examples build and run through the Ada tooling gate;
* `sedlib_tool check`, `sedlib_tool prove`, `sedlib_tool coverage`,
  `sedlib_tool package`, and `sedlib_tool release-check` pass together;
* proof-readiness work has moved beyond legality checks into package-level
  contracts for arithmetic, buffers, source positions, ranges, UTF-8 scanning,
  and output counters;
* release notes and accepted findings explicitly state that V1 completeness is
  being declared.

Until those conditions are satisfied, release artifacts are development
snapshots of the implemented sedlib subset and must not be described as full V1 completion.

Release status gate requirements:

* `docs/release-status.md` must state the current status classification;
* `docs/release-notes.md` must link to this status document;
* release notes must not present a development snapshot as V1 complete;
* release-check success alone must never be used as the V1 declaration criterion.
