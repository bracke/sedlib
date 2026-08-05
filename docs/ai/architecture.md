# AI Architecture

The architecture separates immutable compiled programs from execution-local mutable state. `regexp` remains the only regular-expression implementation.

Compilation lowers scripts into `Sedlib.Programs.Program`. Execution consumes a program plus caller-owned source/sink/provider/cancellation objects. Program values must not store pattern space, hold space, range activity, substitution state, pending events, callback objects, or statistics.

The parent package `Sedlib` intentionally remains minimal because Ada parent units cannot depend on child units without circular dependencies. This is a settled public API decision; executable convenience operations live in `Sedlib.Convenience`.

Authoritative repository automation belongs to the tests child crate in `sedlib_tool`, implemented in Ada with `project_tools`.
