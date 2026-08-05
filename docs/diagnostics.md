# Diagnostics

Diagnostics use stable `sedlib.*` identifiers and structured fields for severity, domain, source span, limits, counts, and technical detail.

Compilation diagnostics are accumulated in deterministic source order where possible. The parser reports structured source spans for command, address, label, substitution, transliteration, resource-policy, and grouping failures covered by the current suite.

Execution diagnostics are returned in occurrence order. Runtime failures include invalid program execution, input failures, output failures, resource failures, cancellation, and limit enforcement.

Invalid UTF-8 diagnostics use byte-based offsets. Script diagnostics report the
invalid byte with source span offsets and columns measured in bytes. Input
diagnostics report the invalid record byte offset in `Actual` and include the
logical input line and source name when the source provides one.

External identifiers are produced by `Sedlib.Diagnostics.Identifier`; callers should not depend on Ada enumeration image text as a stable API.

## Diagnostic Identifier Inventory

`sedlib_tool check` verifies that every public diagnostic code produces a
unique stable identifier and that this inventory covers the complete generated
set.

* `sedlib.unexpected-character`
* `sedlib.unexpected-end-of-script`
* `sedlib.unknown-command`
* `sedlib.unsupported-command`
* `sedlib.unsupported-extension`
* `sedlib.invalid-address`
* `sedlib.too-many-addresses`
* `sedlib.address-not-allowed`
* `sedlib.negation-not-allowed`
* `sedlib.invalid-range`
* `sedlib.invalid-delimiter`
* `sedlib.unterminated-expression`
* `sedlib.invalid-expression`
* `sedlib.missing-previous-expression`
* `sedlib.unterminated-replacement`
* `sedlib.invalid-replacement`
* `sedlib.invalid-capture-reference`
* `sedlib.invalid-substitution-flag`
* `sedlib.conflicting-substitution-flags`
* `sedlib.invalid-occurrence-number`
* `sedlib.invalid-transliteration`
* `sedlib.transliteration-length-mismatch`
* `sedlib.invalid-label`
* `sedlib.duplicate-label`
* `sedlib.undefined-label`
* `sedlib.unclosed-command-group`
* `sedlib.unexpected-command-group-end`
* `sedlib.invalid-text-command`
* `sedlib.program-not-executable`
* `sedlib.input-read-failed`
* `sedlib.output-write-failed`
* `sedlib.resource-provider-missing`
* `sedlib.resource-read-failed`
* `sedlib.resource-write-failed`
* `sedlib.regexp-execution-failed`
* `sedlib.pattern-space-limit-exceeded`
* `sedlib.hold-space-limit-exceeded`
* `sedlib.input-record-limit-exceeded`
* `sedlib.output-limit-exceeded`
* `sedlib.pending-output-limit-exceeded`
* `sedlib.instruction-limit-exceeded`
* `sedlib.branch-limit-exceeded`
* `sedlib.regexp-match-limit-exceeded`
* `sedlib.allocation-limit-exceeded`
* `sedlib.numeric-overflow`
* `sedlib.invalid-utf-8`
* `sedlib.cancelled`
* `sedlib.internal-invariant-failure`
* `sedlib.compilation-diagnostic-limit-reached`
