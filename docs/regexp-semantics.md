# Regexp Semantics

sedlib uses the `regexp` crate as its only regular-expression engine. sedlib does not implement a POSIX BRE parser or BRE-to-regexp translation engine.

Substitution commands compile their expression once and validate the adapted
replacement against that compiled regexp. Sed-style `&` is converted to the
regexp whole-match reference, and extended mode passes regexp named replacement
references such as `\k<name>` through unchanged.

Normal substitution matching is explicitly case-sensitive. In extended mode,
the `s///i` and `s///I` flags execute the same compiled regexp with regexp
case-insensitive match options. Portable mode rejects those flags instead of
silently changing language mode.

Compiled regexp addresses and substitutions use regexp `ASCII_Mode` when the
program is compiled in `Byte_Mode` and regexp `UTF_8_Mode` when the program is
compiled in `UTF8_Mode`. Execution passes the configured `Regexp_Steps` limit,
`Multiline_Anchors`, and `Dot_Matches_Newline` options to regexp match and
replacement operations.

By default, `^` and `$` anchor to the beginning and end of the complete current
pattern space, and `.` does not match internal LF bytes introduced by commands
such as `N`, `H`, or `G`. Callers may opt in to regexp multiline anchors and
dot-matches-newline behavior through `Sedlib.Options.Execution_Options` without
recompiling the sedlib program.

For sedlib's numbered-occurrence substitution loop, zero-length progress
advances by one byte in `Byte_Mode` and by one validated UTF-8 scalar in
`UTF8_Mode`.
