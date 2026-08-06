# Changelog

## Unreleased

Defects found by building a POSIX `sed` command-line program on this library,
and by running that program against the GNU sed test suite. Each has tests
here.

### Fixed

- **Blanks between an address and its command were a syntax error.** `1 p` and
  `/re/ d` were refused. POSIX allows blanks there and on either side of the
  `!`, and real scripts use them to line commands up under their addresses;
  `uniq.sed` and `mac-mf.sed` from the GNU sed suite both do.
- **A backslash before an ordinary character in a replacement was reported as
  an invalid escape.** POSIX leaves the case undefined and every
  implementation takes the character literally, so `s/x/\./` now yields a full
  stop. The escapes the replacement engine defines — capture references, named
  references, case conversion — keep their meaning.
- **`Compile_Limits.Expression_Bytes` never reached the regular-expression
  engine.** The engine's own default of 256 bytes was therefore the bound that
  applied, so a caller raising the declared limit saw no effect and a
  300-byte expression was refused while the record said 8192 were allowed.
- **A delimiter inside a bracket expression ended the expression.** `/[/]/d`
  and `s/[/]/:/` were refused, because the scan for the closing delimiter did
  not know about brackets. Brackets have their meaning before the delimiter is
  looked for; `[: :]`, `[. .]` and `[= =]` and a leading `]` are all honoured
  by the scan now. An unclosed bracket expression consequently leaves the
  command unterminated, which is how the reference implementation reports it
  too.
- **An address preceded by blanks was not recognised.** Blanks were skipped
  only after the address had been parsed, so in `    /re/ s/x/y/` the address
  scanner saw a blank, reported no address, and the leading `/` was then read
  as a command. Indented scripts could not be compiled at all.
- **`N` at the end of the input wrote the pattern space.** POSIX has `N` quit
  without starting a new cycle and without writing, which is why the `$!N`
  idiom exists; writing it is a GNU extension that GNU itself turns off under
  `--posix`. The tests that recorded the old reading are rewritten around the
  guarded forms, checked against the reference implementation.
- **`l` did not fold long lines and escaped bytes in hexadecimal.** POSIX has
  long lines folded, with the fold shown as a backslash ending the line, and
  names `\a \b \f \n \r \t \v` and a three-digit octal number for everything
  else. `Listed_Text` now produces exactly that, folding at
  `Default_List_Fold_Width` (70) without ever splitting an escape. Output is
  byte-identical to the reference implementation over every byte value.

### Added

- **`Compile_Limits.Expression_States`**, bounding the states one compiled
  expression may occupy. The engine bounds the compiled state count as well as
  the source length, so raising `Expression_Bytes` on its own would have moved
  the refusal rather than lifted it. Adding a field changes any positional
  aggregate over `Compile_Limits`; named associations are unaffected.

## 0.1.0-dev

- Initial repository baseline for sedlib.
