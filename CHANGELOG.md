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

### Added

- **`Compile_Limits.Expression_States`**, bounding the states one compiled
  expression may occupy. The engine bounds the compiled state count as well as
  the source length, so raising `Expression_Bytes` on its own would have moved
  the refusal rather than lifted it. Adding a field changes any positional
  aggregate over `Compile_Limits`; named associations are unaffected.

## 0.1.0-dev

- Initial repository baseline for sedlib.
