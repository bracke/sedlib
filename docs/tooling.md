# Tooling

Authoritative tooling belongs in the Ada executable `sedlib_tool` in the `tests` child crate. Shell, Python, Make, Node, Ruby, Perl, and PowerShell workflow logic are intentionally excluded.

The executable currently provides deterministic command discovery:

```sh
cd tests
./bin/sedlib_tool list
```

Registered workflow command names are:

```text
build test check format-check prove docs examples coverage package release-check clean
```

The `build`, `format-check`, `docs`, `package`, `test`, `examples`, `coverage`, `prove`, `check`, `release-check`, and `clean` gates are implemented through `project_tools` process execution. Run them under the Alire-managed environment so dependency project paths are available:

```sh
cd tests
alr exec -- ./bin/sedlib_tool build
alr exec -- ./bin/sedlib_tool format-check
alr exec -- ./bin/sedlib_tool docs
alr exec -- ./bin/sedlib_tool package
alr exec -- ./bin/sedlib_tool test
alr exec -- ./bin/sedlib_tool examples
alr exec -- ./bin/sedlib_tool coverage
alr exec -- ./bin/sedlib_tool prove
alr exec -- ./bin/sedlib_tool check
alr exec -- ./bin/sedlib_tool release-check
alr exec -- ./bin/sedlib_tool clean
```

`check` currently performs the root build, source/docs format check, documentation presence/stale-wording checks, documentation coverage checks, release metadata checks, example inventory checks, test inventory checks, static source checks, package metadata preflight, forbidden non-Ada tooling checks, the AUnit test gate, and the examples build-and-run gate.

`package` currently validates package metadata, development and release manifests, required docs, documentation coverage, release metadata, version consistency, required examples, test-suite inventory, local development pins, and forbidden tooling. It then stages a filtered release source tree with the pin-free release manifest installed as `alire.toml`, removes generated compiler and coverage artifacts from that staged tree, rejects generated archive content, rebuilds and retests the staged tree, cleans it again before packaging, creates and validates a 7z source archive, extracts the archive, validates the extracted source contents, rebuilds and retests the extracted tree, and writes a SHA-256 file for the archive.

`clean` removes generated root, tests, and examples build outputs, coverage reports, root-level generated binaries such as `diag_dump`, and stray compiler or coverage byproducts matching `*.ali`, `*.o`, `*.gcno`, `*.gcda`, `*.gcov`, `*.bexch`, `*.stdout`, and `*.stderr`. It leaves Alire dependency state alone by skipping `alire/` during recursive local byproduct cleanup.

`prove` runs `alr exec -- gnatprove -P sedlib.gpr --level=0 --mode=check` from the root crate. This checks SPARK legality and proof readiness for the current project; it is not a full proof-completion gate.

`release-check` runs the current `check` gate, validates development manifests with `alr show`, validates the pin-free release manifest template, performs root and tests release-profile builds with `alr build --release`, validates release notes and accepted findings, runs the GNATprove legality gate, runs the coverage gate, generates public GNATdoc output into scratch space, and then runs the same staged archive, extracted rebuild/retest, content-validation, and hash-generation workflow as `package`.

`coverage` performs an instrumented tests build, runs AUnit, runs gcov over the root library coverage data, filters results to sedlib `src/` files, writes `coverage/summary.txt`, and enforces the current 42.50% root line-coverage ratchet.

The forbidden tooling check rejects authoritative shell, Python, Make, Perl, Ruby, JavaScript, TypeScript, PowerShell, and Windows batch workflow files outside generated and dependency directories.
