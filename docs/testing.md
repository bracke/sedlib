# Testing

The child `tests` crate contains the AUnit runner, a growing set of semantic
suites, and the remaining broad smoke suite. Current coverage includes
foundation value tests, checked arithmetic boundaries, convenience transforms
and compiled-program reuse, compilation diagnostics, addresses and ranges,
grouping, branching, substitution flags, pattern and hold-space commands,
resource-provider behavior, stream input, a dedicated limits/options suite,
callback failures, cancellation, deterministic property-style tests with
explicit seeds, and deterministic parser fuzz-style tests.

Address and range coverage includes source-boundary cases where a caller-owned
record source changes source metadata while sedlib keeps one logical input
sequence with continuous line numbers and active range state. Cycle-control
coverage verifies that a range-selected `n` updates subsequent output events to
the newly read record's source metadata.

Resource coverage includes repeated extended `R` reads against one provider and
interleaved named resources, verifying that record cursors belong to provider
interaction state rather than the immutable Program.

The `examples/examples.gpr` project builds the public API examples. The `sedlib_tool examples` gate builds and runs them through `project_tools`; invoke it under the tests crate's Alire environment:

```sh
cd tests
alr exec -- ./bin/sedlib_tool examples
```

Run the current combined verification gate with:

```sh
cd tests
alr exec -- ./bin/sedlib_tool check
```

The combined gate includes root build, source/docs format check,
documentation checks, documentation coverage checks, generated diagnostic-code
inventory checking, release metadata checks, required example inventory,
current test-suite inventory, static source checks, forbidden-tooling checks,
AUnit execution, and examples build-and-run verification.

The current suite includes targeted fault injection for input sources, stream
sources, output sinks, resource providers, cancellation, and selected resource
limits. Root convenience API and compiled-program reuse tests live in
`Sedlib_Test_Suite.Convenience`. Automatic-output, addressed `n`, `N`, `D`,
`q`, and range-state cycle-control command tests live in
`Sedlib_Test_Suite.Cycle_Control`. Structured event ordering tests for
immediate, automatic, and deferred output live in
`Sedlib_Test_Suite.Output_Ordering`. Sink rejection and cancellation tests
include cycle-boundary checks that preserve already accepted output while
suppressing deferred pending output after failure or cancellation, plus
multi-record checks that stop before the next input read on cancellation and
count only accepted events after a later sink rejection. The
cycle-control suite also asserts explicit termination reasons for successful
`q`, `n` end-of-input, `N` end-of-input, and output-failure paths through `d`,
`q`, and `n`, plus `D` restart limit accounting and extended `Q` success and
pending-output failure metadata. Byte and UTF-8 transliteration tests live in
`Sedlib_Test_Suite.Transliteration`. The `l` command byte, UTF-8, addressing,
output-limit, and structured listed-event checks live in
`Sedlib_Test_Suite.List_Command`. Focused structured event assertions for `P`,
`a`, `i`, `c`, successful resource-read output, and failed resource reads live
with the pattern-space, text-command, and resource suites. Resource and
substitution-write termination tests include extended `R` missing-provider,
extended `W` provider-failure, substitution `w` missing-provider,
provider-failure, and callback-exception paths, including checks that automatic
output is not emitted after command-level resource failure. Resource output
sink-rejection tests also verify that deferred resource events retain named
input-source metadata across one-source and multi-source inputs and only
accepted output events are counted. Resource output limit and cancellation
tests verify that accepted automatic output is preserved when a deferred
resource output event cannot be emitted, and that accepted deferred
resource-read output is preserved when a later resource event is blocked by a
limit or cancellation. Sink-rejection tests also cover a failure after an
already accepted deferred resource-read event. Extended `R` cursor tests cover
independent named cursors, empty successful record events, and provider failure
after previously accepted resource output. Provider status mapping tests cover
unknown-resource and access-denied read/write results with stable resource
diagnostics. Multi-record resource termination tests cover later read and write
provider failures while preserving previously accepted cycle output and
statistics. Range-selected resource failure tests cover later selected `R` and
`w` provider failures while preserving only already accepted output and
statistics. Range-selected resource callback-exception tests cover the same
selected-read and selected-write boundaries when caller code raises and sedlib
is configured to convert callback exceptions. Resource preflight tests cover
selected and unselected ranged commands under both preflight and default
fail-when-executed policies. Substitution `w` preflight tests cover no-match
and unselected-address scripts under both policies. Multiline resource write
fault-injection tests verify complete
pattern-space write attempts remain externally atomic on failure. Resource write
metadata tests verify full-pattern `w` writes after `N` and `D` cycle-control
changes preserve resource names, payload bytes, and terminator state.
Substitution `w` provider-data tests verify changed multiline and post-`D`
restart pattern spaces are passed with resource names and terminator state.
Mixed resource provider tests verify `r`, command `w`, substitution `w`, and a
later `r` call the provider in script order while deferred read output still
flushes after automatic output. Extended mixed-provider tests additionally
distinguish `R` record reads from `r` full reads and `W` first-line writes from
full-pattern `w` writes. Mixed-operation resource failure tests verify read and
write diagnostics remain structured after earlier provider calls and accepted
output.
Multi-source resource metadata tests verify successful resource
output events carry the selected source name and line number, including after a
`D` restart leaves the appended input record as the remaining pattern space. Multi-command
resource ordering tests
verify immediate text, explicit print, automatic print, append, and multiple
deferred resource-read events in one cycle, plus resource-read output after
`n`, after `N`, across range-selected records, and around range `c` commands
that suppress following resource reads for selected cycles.
Substitution replacement coverage includes sed escapes, numbered and named
captures, inherited regexp case conversion, invalid replacement source spans,
zero-length progress, occurrence selection, and `w` resource behavior, including
unknown-resource and access-denied provider statuses. Regexp diagnostic mapping
coverage verifies invalid address expressions, invalid substitution
expressions, and duplicate named captures are reported through sedlib's stable
diagnostic codes, domains, and source spans while retaining regexp status as
technical detail.
Compile/resource policy checks,
text-mode and UTF-8 policy checks, execution limit boundaries, invalid-program
execution, and execution statistics live in `Sedlib_Test_Suite.Limits`. The
smoke suite is now limited to a high-level empty-script replay check. Remaining
V1 test-organization work is to continue splitting broad resource and
substitution coverage into responsibility-specific AUnit packages while
preserving deterministic test names and failure detail.

`sedlib_tool coverage` performs an instrumented tests build, runs AUnit, runs gcov over root library coverage data, writes `coverage/summary.txt`, and enforces the current 42.50% root line-coverage ratchet.

Control-flow coverage includes branch-to-label, branch-to-end, substitution-state
branches, branch limits, group guards, nested group guards, branch entry into
groups after guards, and branch-to-end from inside a nested group.

`sedlib_tool prove` runs the root GNATprove level-0 check through Alire. This is
a proof-readiness legality gate. Checked addition, private bounded-buffer
state, lexer source-span construction, UTF-8 scan bounds, substitution literal
classification, substitution output append sizing, address/range matching, and
pending output event-queue accounting now have explicit contracts or
invariants, but the gate is intentionally not documented as full proof
completion until contracts and proof scopes are expanded package by package.
