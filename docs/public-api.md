# Public API

The baseline public packages are `Sedlib`, `Sedlib.Convenience`, `Sedlib.Compilation`, `Sedlib.Diagnostics`, `Sedlib.Options`, `Sedlib.Programs`, `Sedlib.Execution`, `Sedlib.Input`, `Sedlib.Input.Strings`, `Sedlib.Input.Streams`, `Sedlib.Output`, `Sedlib.Output.Strings`, `Sedlib.Resources`, and `Sedlib.Text`.

The current executable API is centered on child packages:

* use `Sedlib.Convenience.Transform` for whole-string transformations;
* compile scripts with `Sedlib.Convenience.Compile` or `Sedlib.Compilation.Compile`;
* retrieve an immutable `Sedlib.Programs.Program` from a successful compilation result;
* execute with `Sedlib.Execution.Execute`;
* provide input through `Sedlib.Input.Record_Source` implementations;
* receive output through `Sedlib.Output.Event_Sink` implementations;
* use `Sedlib.Output.Strings.String_Sink` for flattened output and optional structured event recording;
* provide named resources through `Sedlib.Resources.Resource_Provider`.

`Sedlib.Options.Execution_Options` controls automatic output, execution text
mode, invalid UTF-8 policy, resource preflight behavior, callback-exception
policy, execution limits, and regexp newline behavior. `Multiline_Anchors` and
`Dot_Matches_Newline` default to `False`; enabling them changes regexp matching
at execution time for addresses and substitutions without changing the compiled
program.

The parent `Sedlib` package exposes project identity only. This is a settled Ada API decision, not pending implementation work: Ada parent package specs are
ancestors of their child units, and making the parent spec depend on
`Sedlib.Compilation`, `Sedlib.Execution`, or `Sedlib.Convenience` would create
an illegal circular library-unit dependency. The supported root facade is
therefore `Sedlib.Convenience`, which provides the requested compile and
whole-text transform operations while preserving legal Ada dependencies.

Callers should `with Sedlib.Convenience;` for whole-text convenience operations
and `with Sedlib.Compilation;` plus `with Sedlib.Execution;` for streaming or
advanced execution. The `examples/public_api_facade.adb` example is built and
run by `sedlib_tool examples` to keep this public API decision executable.
