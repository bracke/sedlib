# V1 Traceability

This document is the maintained V1 semantic gap audit. It maps the current
implemented sedlib surface to implementation packages, AUnit suites, and known
remaining audit work. It is not a V1 completion declaration.

Status legend:

* Covered: implementation and focused tests exist for the current documented
  semantics.
* Partial: implementation and tests exist, but the V1 baseline still needs more
  coverage depth, decomposition, proof, or documentation detail.
* Gap: a V1 baseline area needs implementation or a focused audit before V1 can
  be declared.

## Execution Model

| ID | Area | Status | Implementation | Test Evidence | Remaining Audit |
| --- | --- | --- | --- | --- | --- |
| V1-EXEC-001 | Compile and execute are separate; Program is immutable. | Covered | `Sedlib.Compilation`, `Sedlib.Programs`, `Sedlib.Execution` | `Sedlib_Test_Suite.Convenience`, `Sedlib_Test_Suite.Properties` | Expand concurrent reuse stress cases. |
| V1-EXEC-002 | Execution-local pattern space, hold space, ranges, substitution state, pending events, and statistics. | Covered | `Sedlib.Execution`, `Sedlib.Pattern_Spaces`, `Sedlib.Event_Queues` | `Sedlib_Test_Suite.Pattern_Spaces`, `Sedlib_Test_Suite.Limits`, `Sedlib_Test_Suite.Convenience` | Add more multi-source execution cases. |
| V1-EXEC-003 | Normal cycle, automatic output, pending append flushing, and explicit termination reasons. | Covered | `Sedlib.Execution`, `Sedlib.Event_Queues` | `Sedlib_Test_Suite.Cycle_Control`, `Sedlib_Test_Suite.Output_Ordering`, `Sedlib_Test_Suite.Text_Commands`, `Sedlib_Test_Suite.IO`, `Sedlib_Test_Suite.Resources`, `Sedlib_Test_Suite.Substitution` | Add more multi-record source and resource termination combinations. |
| V1-EXEC-004 | Cooperative cancellation and callback exception policy. | Covered | `Sedlib.Execution` | `Sedlib_Test_Suite.IO`, `Sedlib_Test_Suite.Resources`, `Sedlib_Test_Suite.Transliteration`, `Sedlib_Test_Suite.Substitution` | Add cancellation cases for more long-running command paths. |

## Script Language

| ID | Area | Status | Implementation | Test Evidence | Remaining Audit |
| --- | --- | --- | --- | --- | --- |
| V1-LANG-001 | Portable and extended command gating. | Covered | `Sedlib.Commands`, `Sedlib.Compilation` | `Sedlib_Test_Suite.Control_Flow`, `Sedlib_Test_Suite.Addresses`, `Sedlib_Test_Suite.Diagnostics` | Keep diagnostic-code checks for every extension gate. |
| V1-LANG-002 | Comments, labels, grouping, branching, and branch-to-end behavior. | Covered | `Sedlib.Compilation`, `Sedlib.Control_Flow`, `Sedlib.Labels` | `Sedlib_Test_Suite.Control_Flow`, `Sedlib_Test_Suite.Diagnostics` | Add more branch limit and addressed branch combinations. |
| V1-LANG-003 | Address forms, negation, ranges, and extended range endings. | Covered | `Sedlib.Addresses`, `Sedlib.Execution` | `Sedlib_Test_Suite.Addresses`, `Sedlib_Test_Suite.Diagnostics` | Add more range interactions with branch-driven cycle boundaries. |
| V1-LANG-004 | Pattern-space and hold-space commands. | Covered | `Sedlib.Pattern_Spaces`, `Sedlib.Execution` | `Sedlib_Test_Suite.Pattern_Spaces`, `Sedlib_Test_Suite.Cycle_Control`, `Sedlib_Test_Suite.Properties` | Add more copy-independence and terminator-state cases. |
| V1-LANG-005 | Text commands `a`, `i`, `c`, and `l`. | Covered | `Sedlib.Execution`, `Sedlib.Event_Queues` | `Sedlib_Test_Suite.Text_Commands`, `Sedlib_Test_Suite.List_Command`, `Sedlib_Test_Suite.Output_Ordering` | Keep source-metadata, output-ordering, and failure-path checks synchronized with future text-command changes. |
| V1-LANG-006 | Transliteration `y` in byte and UTF-8 modes. | Covered | `Sedlib.Transliteration`, `Sedlib.Execution` | `Sedlib_Test_Suite.Transliteration`, `Sedlib_Test_Suite.Diagnostics`, `Sedlib_Test_Suite.Properties` | Add more duplicate-source and invalid UTF-8 span cases. |
| V1-LANG-007 | Substitution, replacement adaptation, occurrence selection, zero-length progress, `p`, `w`, and branch state. | Covered | `Sedlib.Substitution`, `Sedlib.Regexp_Adapter`, `Sedlib.Execution` | `Sedlib_Test_Suite.Substitution`, `Sedlib_Test_Suite.Control_Flow`, `Sedlib_Test_Suite.Properties`, `Sedlib_Test_Suite.Diagnostics`, `Sedlib_Test_Suite.Regexp_Adapter` | Keep substitution side-effect, diagnostics, and regexp-adapter mapping checks synchronized with future regexp status changes. |

## I/O And Resources

| ID | Area | Status | Implementation | Test Evidence | Remaining Audit |
| --- | --- | --- | --- | --- | --- |
| V1-IO-001 | Logical record model, final-record lookahead, string source, and stream source. | Covered | `Sedlib.Input`, `Sedlib.Input.Strings`, `Sedlib.Input.Streams`, `Sedlib.Execution` | `Sedlib_Test_Suite.IO`, `Sedlib_Test_Suite.Addresses`, `Sedlib_Test_Suite.Smoke` | Add sequence-of-sources tests if that adapter is added. |
| V1-IO-002 | Structured output events and string sink recording. | Covered | `Sedlib.Output`, `Sedlib.Output.Strings`, `Sedlib.Event_Queues` | `Sedlib_Test_Suite.IO`, `Sedlib_Test_Suite.Output_Ordering`, `Sedlib_Test_Suite.List_Command`, `Sedlib_Test_Suite.Pattern_Spaces`, `Sedlib_Test_Suite.Text_Commands`, `Sedlib_Test_Suite.Resources` | Continue source metadata assertions for newly covered event/cycle combinations. |
| V1-IO-003 | Named resource provider, missing-provider policy, read/write operations, and callback failures. | Covered | `Sedlib.Resources`, `Sedlib.Resource_Operations`, `Sedlib.Execution` | `Sedlib_Test_Suite.Resources`, `Sedlib_Test_Suite.Substitution` | Add more resource-failure diagnostics with source/instruction metadata when exposed publicly. |

## Diagnostics, Limits, And Tooling

| ID | Area | Status | Implementation | Test Evidence | Remaining Audit |
| --- | --- | --- | --- | --- | --- |
| V1-DIAG-001 | Structured diagnostics with stable identifiers, domains, spans, and bounded lists. | Covered | `Sedlib.Diagnostics`, `Sedlib.Compilation`, `Sedlib.Execution` | `Sedlib_Test_Suite.Diagnostics`, `Sedlib_Test_Suite.Properties`, `Sedlib_Test_Suite.IO`, `Sedlib_Test_Suite.Resources`, `sedlib_tool check` | Keep adding per-code examples as new runtime diagnostics are exposed. |
| V1-LIMIT-001 | Finite compile and execution limits with checked arithmetic. | Covered | `Sedlib.Options`, `Sedlib.Checked_Arithmetic`, `Sedlib.Bounded_Buffers`, `Sedlib.Event_Queues` | `Sedlib_Test_Suite.Foundation`, `Sedlib_Test_Suite.Limits`, `Sedlib_Test_Suite.Control_Flow`, `Sedlib_Test_Suite.Text_Commands` | Keep compile-limit boundary tests synchronized with new limits. |
| V1-REGEXP-001 | regexp is the only regular-expression engine. | Covered | `Sedlib.Regexp_Adapter`, `Sedlib.Compilation`, `Sedlib.Execution` | `Sedlib_Test_Suite.Regexp_Adapter`, `Sedlib_Test_Suite.Substitution`, `Sedlib_Test_Suite.Pattern_Spaces`, `Sedlib_Test_Suite.Diagnostics` | Keep adapter mapping tests synchronized with new regexp statuses. |
| V1-TOOL-001 | Ada-only authoritative tooling using `project_tools`. | Covered | `tests/src/sedlib_tool.adb`, `project_tools` | `sedlib_tool check`, `sedlib_tool package`, `sedlib_tool release-check` | Audit sedlib-local helper logic for generalizable `project_tools` additions. |
| V1-REL-001 | Release archive, rebuild, retest, documentation, proof, and coverage gates. | Covered | `tests/src/sedlib_tool.adb` | `sedlib_tool release-check` evidence in `docs/release-status.md` | Keep development-snapshot status until all V1 completion conditions are satisfied. |

## Current Highest-Value Gaps

1. Keep adding per-code examples as new runtime diagnostics are exposed.
2. Continue source metadata assertions for newly covered event/cycle combinations.
3. Keep compile-limit boundary tests synchronized with new limits.
4. Keep direct regexp-adapter mapping tests synchronized with new regexp statuses.
