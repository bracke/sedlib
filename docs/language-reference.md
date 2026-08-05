# Language Reference

sedlib compiles sed-like scripts into immutable programs and executes them over
logical LF-delimited input records. The interpreter has no implicit standard
input, standard output, shell, or filesystem behavior: input, output, resources,
and cancellation are supplied through public Ada interfaces.

This reference documents the current implemented language surface. It is a
sed-like language, not a POSIX sed compatibility promise. Regular expressions
and replacement validation are delegated to the Ada `regexp` dependency.
sedlib does not include a POSIX BRE parser or a BRE translation layer.

## Scripts

A script is a sequence of commands. Commands may be separated by physical LF
characters or by semicolons. Empty commands are accepted when enabled by compile
options. A `#` command starts a comment that runs to the end of the physical
line.

Most executable commands have this shape:

```text
[address[,address]][!]command[operand]
```

`!` negates command-body selection. It does not invert address-range state
transitions. A negation marker must be followed by an actual command token;
`!;` and `!` before a physical newline are syntax errors.

Portable command letters are:

```text
{ } : a b c d D g G h H i l n N p P q r s t w x y =
```

Extended command letters are:

```text
Q R T W
```

The `e` command is unsupported. sedlib never executes operating-system
commands.

## Modes

`Portable_Mode` accepts the portable command set. Extended commands and extended
address forms are rejected with structured diagnostics.

`Extended_Mode` additionally accepts `Q`, `R`, `T`, `W`, periodic addresses,
`0,/regexp/` ranges, and relative range endings.

`Byte_Mode` treats Ada `String` values as byte sequences. Current
transliteration is byte-oriented. `UTF8_Mode` is part of the public option
surface and program identity. With `Reject_Invalid_UTF8`, malformed script
bytes are rejected during compilation and malformed input records are rejected
during execution with `Invalid_UTF_8` diagnostics. With
`Treat_Invalid_As_Bytes`, malformed bytes are preserved and processed as byte
data by the current interpreter core.

## Addresses

Commands without an address are selected whenever reached.

Positive numeric addresses select only the current logical input line number.
Line numbers start at 1 and continue across the logical source sequence.

`$` selects only the final logical input record. sedlib determines this with
one-record lookahead; lookahead failure terminates execution with an input
diagnostic instead of guessing finality.

`/regexp/` selects when the compiled `regexp` expression matches anywhere in
the complete current pattern space, including internal LF bytes introduced by
commands such as `N`, `H`, and `G`. Address regexp matches do not affect the
substitution-success state used by `t` and `T`.

In `Extended_Mode`, `first~step` selects line `first` and then every `step`
lines after that. `step` must be nonzero. `0~step` is accepted as an extended
periodic form.

Standalone `0` addresses are rejected except as the first address in the
extended `0,/regexp/` range form.

## Ranges

A two-address command selects every record from the first-address match through
the second-address match, inclusive. Each ranged instruction has independent
execution state, so two identical textual ranges do not share activation.

When a range is inactive, sedlib evaluates the first address. If it matches, the
range activates and the current pattern space is selected. Numeric second
addresses may terminate immediately when the current line number has already
reached or passed the end address.

When a range is active, the current pattern space is selected before testing the
second address. Regexp second addresses are not tested on the same instruction
visit that activated the range. A later `D` restart can revisit the instruction
without permanently suppressing the regexp end test.

Extended range endings:

`+N` ends after the activation record and the next `N` logical input records.
`+0` ends on the activation record.

`~N` ends on the smallest later line whose number is divisible by `N`. `N` must
be nonzero.

`0,/regexp/` starts active before the first input record and ends at the first
record matching the regexp.

Range state persists across normal cycles, `d`, `D`, `n`, `N`, branches, and
source boundaries within one execution. It ends when the second address matches
or when the execution context ends.

## Command Summary

| Command | Mode | Addresses | Negation | Effect |
| --- | --- | --- | --- | --- |
| `{` `}` | portable | 0-2 on `{` | yes on `{` | Group commands under one selection guard. |
| `:label` | portable | none | no | Define a branch target. |
| `b [label]` | portable | 0-2 | yes | Branch unconditionally, or to end of script without a label. |
| `t [label]` | portable | 0-2 | yes | Branch when a substitution has succeeded since the last reset. |
| `T [label]` | extended | 0-2 | yes | Branch when no substitution has succeeded since the last reset. |
| `s` | portable | 0-2 | yes | Substitute regexp matches in pattern space. |
| `p` | portable | 0-2 | yes | Emit the full pattern space immediately. |
| `P` | portable | 0-2 | yes | Emit the first logical line of pattern space. |
| `d` | portable | 0-2 | yes | Delete pattern space and start the next cycle. |
| `D` | portable | 0-2 | yes | Delete through first internal LF and restart, or behave like `d`. |
| `n` | portable | 0-2 | yes | Output current pattern when automatic output is on, read next record, continue. |
| `N` | portable | 0-2 | yes | Append next record to pattern space with an internal LF. |
| `q` | portable | 0-2 | yes | Quit after optional automatic output and pending appends. |
| `Q` | extended | 0-2 | yes | Quit without automatic pattern-space output. |
| `h` | portable | 0-2 | yes | Copy pattern space to hold space. |
| `H` | portable | 0-2 | yes | Append LF and pattern space to hold space. |
| `g` | portable | 0-2 | yes | Copy hold space to pattern space. |
| `G` | portable | 0-2 | yes | Append LF and hold space to pattern space. |
| `x` | portable | 0-2 | yes | Exchange pattern and hold spaces. |
| `a text` | portable | 0-2 | yes | Schedule text for deferred appended output. |
| `i text` | portable | 0-2 | yes | Emit text immediately before normal output. |
| `c text` | portable | 0-2 | yes | Replace selected cycle output; ranged `c` emits once per range. |
| `=` | portable | 0-2 | yes | Emit the current logical line number. |
| `l` | portable | 0-2 | yes | Emit a visible representation of pattern space. |
| `y/src/dst/` | portable | 0-2 | yes | Transliterate pattern-space bytes. |
| `r name` | portable | 0-2 | yes | Read a named resource and output it in deferred order. |
| `R name` | extended | 0-2 | yes | Read one logical record from a named resource. |
| `w name` | portable | 0-2 | yes | Write the full pattern space to a named resource. |
| `W name` | extended | 0-2 | yes | Write the first logical line to a named resource. |

Labels, comments, and closing group tokens do not accept addresses. Labels,
comments, and closing group tokens also reject negation.

## Grouping

An addressed group evaluates its address once at the group entry. Compilation
lowers groups to a linear instruction stream with a guard that skips to the
instruction after the group when the group is not selected. Branches may target
labels inside or outside groups. A branch into the middle of a group enters
after the opening guard and therefore bypasses that guard.

## Branching

Labels use the portable form `[A-Za-z_][A-Za-z0-9_]*`. Duplicate labels,
undefined labels, invalid labels, and overlong labels are compilation errors.
Branches are resolved to instruction indexes during compilation.

`b` with no label branches to the end of the script. This behaves like normal
fall-through for the current cycle: automatic output and pending append events
are handled by the executor.

When selected, `t` copies and resets the substitution-success state, then
branches only if the copied value was true. `T` is the extended inverse: it
branches only if the copied value was false. If an addressed `t` or `T` is not
selected, it does not inspect or reset the state.

## Pattern And Hold Space

Pattern space and hold space each carry text plus an external
`Has_Terminator` state. Internal LF bytes are ordinary bytes inside those
spaces and are distinct from the external terminator flag.

`h` and `g` replace the destination with an independent copy, including
terminator state. `H` and `G` always insert one internal LF before the appended
text, even when the destination is initially empty. `x` exchanges both text and
terminator state.

## Cycle Control

At normal end of a cycle, sedlib emits automatic output when enabled, then
flushes pending appended events in execution order.

`d` suppresses automatic pattern-space output for the current cycle, flushes
pending appends, and begins the next normal cycle.

`D` removes bytes through the first internal LF and restarts execution at the
first instruction without reading a new input record. It does not reset
substitution state or range state. Without an internal LF, `D` behaves like
`d`.

`n` emits automatic output when enabled, flushes pending appends, reads the next
record, resets substitution state, and continues after the `n` command. At end
of input it terminates successfully without executing later instructions.

`N` appends an internal LF and the next record to pattern space, updates the
pattern-space terminator state from the appended record, and continues. At end
of input it terminates the current cycle, performs automatic output when
enabled, flushes appends, and finishes successfully.

`q` terminates successfully after automatic output when enabled and after
pending appends. `Q` terminates successfully without automatic pattern-space
output and still flushes already scheduled append events.

## Output Commands

`p` emits the complete pattern space immediately as explicit output and does not
suppress later automatic output.

`P` emits only bytes before the first internal LF, with a terminator. If there
is no internal LF, it behaves like `p`.

`a` schedules each execution's text as a separate pending append event. These
events are emitted after the current cycle's pattern-space output.

`i` emits its text immediately.

`c` with one address emits replacement text and starts the next cycle. With a
range, it suppresses each selected record and emits replacement text once when
the range ends, or once at end of input if the range remains active.

`=` emits the current logical input line number as ASCII decimal text with a
line terminator. After `N`, this is the most recently appended record number.

`l` emits a deterministic visible representation of pattern space. It escapes
internal LF as `\n`, tab as `\t`, backslash as `\\`, non-printable bytes with
fixed byte escapes, appends `$`, and emits a terminator. In `UTF8_Mode`, valid
non-ASCII UTF-8 scalar byte sequences remain visible. If
`Treat_Invalid_As_Bytes` admits malformed input bytes, `l` escapes those bytes
with the same fixed byte escapes used by `Byte_Mode`.

## Substitution

Substitution syntax is:

```text
s<delimiter>regexp<delimiter>replacement<delimiter>[flags]
```

The delimiter may be any non-LF character. Empty regexps reuse the most recent
preceding non-empty regexp in textual script order. Empty regexp reuse is
resolved at compilation time; an empty regexp before any previous non-empty
regexp is a compilation error.

Supported flags are:

`g`: replace all non-overlapping matches.

`p`: print the resulting complete pattern space immediately when at least one
replacement succeeds.

`N`: a positive decimal occurrence number, replacing only occurrence `N`.

`Ng`: replace occurrence `N` and every later non-overlapping occurrence.

`w name`: write the resulting complete pattern space to a named resource when
at least one replacement succeeds.

`i` or `I` (extended): match the regexp case-insensitively using the regexp
library's configured case-folding semantics.

Without `g` or an occurrence number, only the first match is replaced.
Occurrence counting starts at 1 for each execution of the substitution command.

Replacement syntax is adapted from sed syntax to the `regexp` replacement
contract. `&` inserts the whole match. Escaped `&`, escaped delimiters, and
escaped backslashes are treated as literals. Replacement validation is performed
during compilation against the compiled regexp. Extended mode also permits
regexp named capture replacement references such as `\k<name>` when the
compiled expression defines that capture. Portable mode rejects named capture
replacement syntax and `i`/`I` flags with an unsupported-extension diagnostic.
Substitution matching is case-sensitive unless an extended `i` or `I` flag is
present.

Zero-length global and iterative substitutions never process the same position
twice. Progress is one byte in `Byte_Mode` and one validated UTF-8 scalar in
`UTF8_Mode`, while still permitting end-of-string zero-length matches.

A substitution is successful when at least one selected replacement is made,
even if the replacement text is byte-for-byte identical to the original text. A
regexp match that is not selected by the occurrence flags does not set
substitution-success state.

Substitution commits atomically: sedlib builds and validates the complete output
before replacing pattern space, printing, or writing through a resource
provider.

## Transliteration

Transliteration syntax is:

```text
y<delimiter>source<delimiter>destination<delimiter>
```

In `Byte_Mode`, source and destination are byte sequences with equal element
counts. The compiled command uses a 256-entry translation table and translates
each pattern-space byte independently.

In `UTF8_Mode`, valid UTF-8 source and destination operands are compared by
Unicode scalar count, not byte count. Transliteration maps one scalar to one
scalar, so a mapping may change pattern-space byte length. The command builds
the complete output before committing and enforces the pattern-space limit.
When `Treat_Invalid_As_Bytes` permits malformed operands or input, the current
interpreter falls back to byte-table transliteration for those bytes.

Malformed operands, length mismatches, and duplicate source elements are
compilation errors.

`y` does not affect substitution-success state.

## Resources

Resource names are opaque strings. sedlib passes them to the caller-provided
`Sedlib.Resources.Resource_Provider` and does not interpret them as paths.

`r` reads a named resource and emits its content as `Resource_Read_Output` in
the deferred output order. `R` reads one logical record from the resource.

`w` writes the complete pattern space. `W` writes only the first logical line.
The `s///w name` flag writes the complete resulting pattern space only after a
successful substitution.

If resource commands are disabled in compile options, resource command syntax is
rejected during compilation. During execution, a missing provider fails only
when a selected resource operation is reached unless preflight failure is
enabled.

## Limits And Failure

Compilation and execution use finite default limits. Limit failures, malformed
scripts, source failures, sink failures, resource-provider failures, invalid
programs, and cancellation are reported as structured result values and
diagnostics.

Successful external output is never rolled back. For command-level internal
mutations, sedlib validates sizes and builds temporary output before committing
pattern-space or hold-space changes.
