# Streaming

Streaming execution is exposed through caller-owned `Record_Source` and `Event_Sink` interfaces. `Sedlib.Execution.Execute` runs synchronously and returns only after input completion, `q`/`Q`, cancellation, a configured limit failure, or a structured source/sink/resource failure.

The built-in string source reads logical records from an Ada `String`. The built-in stream source reads from a caller-owned `Root_Stream_Type'Class` access value, splits on byte LF, preserves empty records, preserves final unterminated records, and does not close the stream.

All ordinary output is delivered as `Sedlib.Output.Output_Event` values. The built-in string sink flattens event text into accumulated output and can optionally record the structured events for tests or callers that need event kind, input line, source name, and terminator metadata.

Execution uses one-record lookahead so `$` can be evaluated without loading the
whole input. The current record, lookahead record, source name, line number, and
terminator state remain execution-local state. Multiple sources are expected to
be adapted by the caller as one logical record sequence if line numbers and
ranges should continue across boundaries.

Sink calls are synchronous and provide backpressure. Before each event is
emitted, execution checks the configured event-count and output-byte limits. If
the sink rejects an event, that event is not counted as emitted and execution
terminates with `Output_Failure`; already accepted events are not rolled back.

Cancellation is caller-owned. The executor checks the cancellation source before
external side effects where practical, including input reads, instruction
execution, sink calls, and provider calls.
