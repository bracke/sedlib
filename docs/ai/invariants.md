# AI Invariants

INV-EXEC-001: A compiled Program contains no mutable per-execution state.
Implementation: `Sedlib.Programs`.
Enforcement: execution state is allocated in `Sedlib.Execution.Execute`; the
executor snapshots the Program value at entry before interpreting it.
Coverage: smoke tests reuse compiled programs and execute independent sources.

INV-EXEC-002: Every execution owns independent pattern space, hold space, range state, substitution state, pending events, and statistics.
Implementation: `Sedlib.Execution`.
Enforcement: local variables and vectors inside `Execute`.
Coverage: hold-space, range persistence, substitution branch-state, output, and statistics tests.

INV-RANGE-001: Each ranged instruction has independent range state indexed by the compiled instruction.
Implementation: `Sedlib.Programs` range metadata and `Sedlib.Execution` range-state vectors.
Coverage: independent range, range reactivation, and range persistence tests.

INV-RANGE-002: Negation changes command selection but does not reverse range transitions.
Implementation: address selection in `Sedlib.Execution`.
Coverage: range-negation tests.

INV-SUB-001: Pattern space is committed only after a substitution completes successfully.
Implementation: substitution handling in `Sedlib.Execution`.
Enforcement: replacement result is built before assigning pattern text.
Coverage: substitution success, no-match, provider failure, and limit tests.

INV-SUB-002: Zero-length global matching always advances and terminates.
Implementation: delegated to `regexp` match/replace behavior where available.
Coverage: zero-length substitution unit tests and deterministic byte/UTF-8 property tests.

INV-IO-001: The interpreter core performs no implicit filesystem or standard-stream access.
Implementation: `Sedlib.Execution` uses only source, sink, and provider interfaces.
Coverage: resource-provider tests and examples use fake providers.

INV-IO-002: All normal output is represented as structured events.
Implementation: `Sedlib.Output` and `Sedlib.Execution`.
Coverage: string-sink event recording and output-ordering tests.

INV-REGEXP-001: regexp is the only regular-expression implementation.
Implementation: `Sedlib.Compilation` and `Sedlib.Execution` call `regexp`.
Coverage: regexp address, substitution, replacement, and invalid-regexp diagnostics.

INV-REGEXP-002: sedlib does not implement a POSIX BRE translation engine.
Implementation: regexp syntax is passed to `regexp`; sedlib adapts only sed replacement syntax.
Coverage: documentation and absence of BRE parser packages.

INV-TEXT-001: Pattern and hold spaces preserve external terminator state separately from internal LF bytes.
Implementation: execution-local text plus terminator flags.
Coverage: input record model, `N`, `P`, `D`, `H`, `G`, and hold-space tests.

INV-LIMIT-001: All default compile and execution limits are finite.
Implementation: `Sedlib.Options`, with checked size-addition contracts in
`Sedlib.Checked_Arithmetic`, bounded storage invariants in
`Sedlib.Bounded_Buffers`, source-span contracts in `Sedlib.Lexer` plus the
`Sedlib.Diagnostics.Source_Span` dynamic predicate, and address/range matching
contracts in `Sedlib.Addresses`, with UTF-8 progress contracts in
`Sedlib.Internal_Text`, substitution output append contracts in
`Sedlib.Substitution`, and pending-output event-size and queue accounting
contracts in `Sedlib.Event_Queues`.
Enforcement: default option constructors use finite values; checked addition
reports bounded success/failure without overflowing; bounded buffers maintain a
tracked byte count equal to stored text length and no larger than their
configured maximum; source spans reject decreasing byte offsets and lexer span
construction avoids endpoint overflow; relative range endings report overflow
without computing an overflowing endpoint; pending-output queue contracts
preserve pending byte counts on queue-limit failure.
Coverage: exact limit failure tests for compile and execution limits, checked
addition boundary tests, bounded append behavior through pattern-space,
listed-output, transliteration, pending-output limit tests, diagnostic
source-span tests, and address/range semantic tests.

INV-TOOL-001: All authoritative project tooling is implemented in Ada using project_tools.
Implementation: `tests/src/sedlib_tool.adb`.
Coverage: `sedlib_tool build`, `test`, `examples`, and `check` gates.
