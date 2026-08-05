# sedlib

sedlib is an Ada 2022 library crate for a deterministic, bounded, embeddable sed-like transformation engine using `regexp` as its only regular-expression engine.

The crate provides separate script compilation and execution, reusable compiled programs, explicit input sources, structured output sinks, resource-provider hooks, diagnostics, cancellation, and finite execution limits. It intentionally does not provide a command-line sed executable and does not claim complete POSIX sed compatibility.

The implementation is still progressing toward the full documented V1 baseline.
Do not treat this repository as release-complete until the conditions in
`docs/release-status.md` are satisfied. Current V1 coverage and known semantic
gaps are tracked in `docs/v1-traceability.md`.

## Build

```sh
alr build
```

## Test

```sh
cd tests
alr exec -- ./bin/sedlib_tool test
```

## Examples

```sh
cd tests
alr exec -- ./bin/sedlib_tool examples
```

The examples cover the public API facade, simple substitution, filtered explicit
output, compile-once reuse, stream input, custom sinks, resource providers, and
cancellation.

## Documentation

Start with `docs/quickstart.md`, `docs/language-reference.md`, and
`docs/execution-model.md` for library use. Implementation status is tracked in
`docs/release-status.md` and `docs/v1-traceability.md`.

## Check

```sh
cd tests
alr exec -- ./bin/sedlib_tool check
```

The package gate validates metadata, stages a release source tree, builds and
tests the staged tree, creates and validates a source archive, extracts it,
rebuilds and retests the extracted tree, and writes an archive hash:

```sh
cd tests
alr exec -- ./bin/sedlib_tool package
```

## Minimal Use

```ada
declare
   Result : constant Sedlib.Convenience.Transform_Result :=
     Sedlib.Convenience.Transform
       ("s/world/sedlib/", "hello world" & ASCII.LF);
begin
   --  Result.Output contains "hello sedlib" & ASCII.LF on success.
   null;
end;
```

For reusable execution, keep the immutable program returned by `Sedlib.Convenience.Compile` or `Sedlib.Compilation.Compile`, then pass it to `Sedlib.Convenience.Transform` or `Sedlib.Execution.Execute` with caller-owned source and sink objects. The parent `Sedlib` package exposes project identity; executable convenience operations live in `Sedlib.Convenience` to preserve legal Ada parent/child dependencies.

## License

MIT.
