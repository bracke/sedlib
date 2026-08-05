# Portability

Portable mode and extended mode are represented in compile options.

Portable mode accepts the conservative sed-like command set documented for sedlib and rejects documented extensions with stable diagnostics. Extended mode enables the current extension surface, including `Q`, `R`, `T`, `W`, periodic addresses, `0,/regexp/` ranges, and relative range endings.

sedlib does not implement POSIX BRE compatibility or a BRE-to-`regexp` translation layer. Regular-expression syntax and matching behavior come from the Ada `regexp` dependency.
