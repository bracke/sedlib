# Limits And Security

sedlib is designed for bounded embedded use. Default compile and execution options use finite limits rather than unlimited processing.

Current compile limits cover script bytes, command count, group depth, label count, label length, regexp expression bytes, replacement bytes, text operand bytes, and diagnostic count.

Current execution limits cover input record bytes, pattern-space bytes, hold-space bytes, pending append bytes, pending append event count, output bytes, output event count, instruction counts, branch counts, cycle counts, input record count, and regexp execution integration where available.

Expected failures are returned as structured diagnostics and result values. Invalid scripts, source failures, sink failures, provider failures, configured limit failures, and cancellation are not ordinary exceptions. Unexpected callback exceptions are converted to structured failures by default, with an option to propagate them during testing.

In `UTF8_Mode`, the `Reject_Invalid_UTF8` policy rejects malformed script bytes
before parsing and malformed input records before they enter pattern space. The
`Treat_Invalid_As_Bytes` policy preserves invalid bytes and keeps processing
under byte-oriented interpreter behavior.

The interpreter core performs no implicit filesystem, standard stream, shell, or process access. Named resource commands interact only with caller-provided `Sedlib.Resources.Resource_Provider` implementations.

Limit coverage is exercised through exact-boundary and one-beyond tests for the
currently implemented compile and execution limits, plus fault-injection tests
for source, sink, provider, cancellation, and callback-exception behavior. The
coverage gate is a ratchet, not a V1-completeness claim: it currently enforces
the documented root line-coverage minimum and should be raised as monolithic
execution and compilation logic is decomposed into smaller packages.

`sedlib_tool prove` is a GNATprove level-0 legality gate. The first
proof-readiness contracts are in place for checked size addition, private
bounded-buffer state, source-span construction, address/range matching, and
pending-output event queues: checked addition exposes success/failure
postconditions, bounded buffers state that tracked byte counts match stored text
length and never exceed the configured maximum, `Sedlib.Lexer` documents
deterministic byte-offset and half-open span postconditions, `Sedlib.Addresses`
documents exact numeric, periodic, relative, and next-multiple match results,
`Sedlib.Internal_Text` documents UTF-8 byte-progress bounds,
`Sedlib.Substitution` documents output append sizing, a bounded append boundary
for literal substitution output, and bounded prefix/suffix composition for
numbered substitution output, plus an output-to-text commit boundary, and
`Sedlib.Regexp_Adapter` classifies regexp match and replacement failures into
sedlib diagnostic and limit domains with stable status detail strings, and maps
compile-time regexp statuses to stable detail strings. Replacement validation
statuses are mapped to both stable detail strings and sedlib diagnostic codes.
Regexp compile statuses are mapped to stable detail strings, sedlib diagnostic
codes, and diagnostic domains.
`Sedlib.Event_Queues` documents event byte-size accounting plus pending-byte
atomicity on queue-limit failure. `Source_Span` also carries a dynamic
predicate requiring nondecreasing byte offsets. Full proof completion remains
V1 hardening work and should continue through buffer growth call sites,
executor range-state transitions, broader adapter edge-case coverage, and
output counter updates.
