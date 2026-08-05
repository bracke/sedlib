# Quickstart

Build the root library crate with:

```sh
alr build
```

Run the AUnit smoke suite from the child crate with:

```sh
cd tests
alr run sedlib_tests
```

For whole-text use, call `Sedlib.Convenience.Transform` with a script and input string. For repeated use, compile through `Sedlib.Convenience.Compile` or `Sedlib.Compilation.Compile`, keep the returned immutable `Program`, and execute it with fresh input sources and output sinks. The parent package `Sedlib` exposes project identity; executable convenience operations live in `Sedlib.Convenience` to avoid Ada parent/child circular dependencies.

For streaming use, create a `Sedlib.Input.Strings.String_Source` or `Sedlib.Input.Streams.Stream_Source`, create a sink such as `Sedlib.Output.Strings.String_Sink`, and call `Sedlib.Execution.Execute`.

Build the public API examples with:

```sh
alr exec -- gprbuild -P examples/examples.gpr
```
