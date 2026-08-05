# Execution Model

V1 requires separate compilation and execution, immutable compiled programs, execution-local pattern and hold spaces, structured output events, and finite default limits.

The current implementation follows that architecture: `Sedlib.Compilation.Compile` returns an immutable `Sedlib.Programs.Program`, and `Sedlib.Execution.Execute` creates fresh execution state for each run. Pattern space, hold space, range state, substitution state, pending output, diagnostics, and statistics are execution-local.

Input is read as logical records whose text excludes the external LF terminator and carries a `Has_Terminator` flag. Internal LF bytes introduced by multi-line commands remain part of pattern or hold-space text.

All ordinary output is emitted through `Sedlib.Output.Output_Event` values. The built-in string sink can flatten output and optionally record structured events.

The executor is synchronous and single-threaded. The library does not create worker tasks.
