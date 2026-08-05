# AI Package Map

Public packages:

* `Sedlib`: project identity; intentionally no executable facade operations to avoid Ada parent/child circular dependencies.
* `Sedlib.Convenience`: supported executable root facade for whole-string compile/transform helpers.
* `Sedlib.Text`: immutable owned text values.
* `Sedlib.Diagnostics`: structured diagnostics and diagnostic lists.
* `Sedlib.Options`: compile and execution options and limits.
* `Sedlib.Programs`: immutable compiled program handle and internal instruction accessors.
* `Sedlib.Compilation`: script compilation.
* `Sedlib.Execution`: synchronous execution and transform results.
* `Sedlib.Input`, `Sedlib.Input.Strings`, `Sedlib.Input.Streams`: record-source interfaces and adapters.
* `Sedlib.Output`, `Sedlib.Output.Strings`: structured output events and sinks.
* `Sedlib.Resources`: named resource-provider interface.

Private packages reserve ownership for lexer, parser, compiler, command, address, range, substitution, transliteration, pattern-space, checked arithmetic, and regexp-adapter internals.
