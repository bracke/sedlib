# Resources

Resource names are opaque and must be handled by caller-provided resource providers. The interpreter core must not open files or execute commands.

The public resource boundary is `Sedlib.Resources.Resource_Provider`. Commands
`r`, `R`, `w`, `W`, and substitution flag `w` call that provider only when the
addressed command is actually executed, except when execution options request
`Fail_At_Preflight`. A missing provider under the default
`Fail_When_Executed` policy is reported as a structured resource failure at the
selected instruction.

Provider operations preserve command ordering:

* `r` reads a complete named resource and schedules it as resource-read output;
* `R` is extended-mode only and reads one logical resource record per call;
* `w` writes the complete pattern space with its terminator state;
* `W` is extended-mode only and writes the first logical line;
* substitution `w` writes only after a substitution has completed successfully.

Provider statuses distinguish success, unknown resource, access denied, and
operation failure. Unexpected provider exceptions are converted to structured
diagnostics by default, or propagated when the execution callback-exception
policy is set for development testing.

Invariant: resource names are never interpreted as filesystem paths by the
interpreter core. Any filesystem, database, network, or memory-backed behavior
belongs entirely to the caller's provider implementation.
