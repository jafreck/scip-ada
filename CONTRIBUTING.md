# Contributing to scip-ada

## Development setup

Install [Alire](https://alire.ada.dev/) and a compatible GNAT/GPRbuild toolchain.
Use `alr toolchain --select` for toolchain selection. Dependencies and version
constraints are declared in [alire.toml](alire.toml).

```bash
git clone https://github.com/jafreck/scip-ada.git
cd scip-ada
alr build
./bin/scip_ada --help
```

On Windows, use `.\bin\scip_ada.exe`. The Make targets and shell test harnesses
require a Unix-style shell and their command-line prerequisites.

For a release build:

```bash
alr build --release
```

On macOS, disable static linking:

```bash
alr build --release -- -XSTATIC_LINK=no
```

Building the indexer requires a compiler. Indexing a target project does not
compile that project. See the [usage guide](README.md#quick-start) for GPR and
source-directory commands.

## Tests

### Unit tests

[AUnit](https://github.com/AdaCore/aunit) tests cover project discovery,
Libadalang analysis and providers, exact navigation targets and roles, symbol
construction, deterministic output, and protobuf emission.

```bash
make test
```

The equivalent direct commands are:

```bash
alr build
alr exec -- gprbuild -p -P tests/scip_ada_tests.gpr
alr exec -- ./bin/test_runner
```

On Windows, run `alr exec -- .\bin\test_runner.exe`. Keep `gprbuild -p`: it
creates missing test object and executable directories on fresh checkouts.

### Fixture and regression tests

Install `bash`, `jq`, and the [SCIP CLI](https://github.com/sourcegraph/scip/releases)
on `PATH`. CI uses SCIP CLI v0.6.1.

```bash
make e2e
```

This runs both harnesses:

- [e2e_test.sh](tests/e2e_test.sh) copies fixture sources and GPR files into
  isolated directories without build artifacts. It checks exact document sets,
  key symbols, index integrity, clean `scip lint`, and strict snapshots.
- [regression_test.sh](tests/regression_test.sh) checks decoded indices for
  evaluated GPR selection, missing dependencies, recovery, overload ambiguity,
  external boundaries, Unicode/tab/CRLF positions, package identity, and CLI
  failures. Compiler sentinels verify that source-directory indexing starts no
  compiler-discovery subprocess. Negative cases exercise snapshot-harness
  failures.

For a focused run:

```bash
bash tests/e2e_test.sh hello
bash tests/regression_test.sh
```

Expected and generated snapshot file sets must match exactly and contain
nonempty files. Snapshot comparisons are byte-for-byte; the snapshot-only Git
whitespace attribute permits SCIP-generated blank-line separators. Harnesses
clean their own temporary directories, not fixture baselines.

To add a snapshot fixture:

1. Add a self-contained GPR project and `src/` directory under
   `tests/fixtures/<name>/`.
2. Register its name, exact document set, and key symbol in
   [e2e_test.sh](tests/e2e_test.sh).
3. Generate an index and inspect its `scip snapshot --strict` output before
   committing the `snapshot/` baseline. The harness requires an existing
   baseline and does not create one.

Use focused AUnit or regression cases for behavior that does not need a full
snapshot fixture.

### Pinned live repositories

```bash
make e2e-repos
```

[e2e_repos_test.sh](tests/e2e_repos_test.sh) indexes pinned revisions of
ada-toml, ada-traits-containers, PragmARC, whitakers-words, and SPARKNaCl without
compiling them. It defines exact document, definition-occurrence, and occurrence
baselines, plus source-coordinate symbol checks. Definition counts include
specifications and bodies, not just unique symbols.

The suite uses evaluated wrapper GPR projects for runtime resolution.
Its prerequisites are `git`, `jq`, and the SCIP CLI, in addition to the built
indexer and configured Alire environment.

| Variable | Purpose |
|----------|---------|
| `REPOS_CACHE_DIR` | Clone cache; defaults to `tests/.repos-cache/` |
| `SKIP_CLONE=1` | Use existing pinned, unmodified caches only |
| `KEEP_REPO_INDICES=1` | Retain indices and decoded JSON for diagnosis |

For a fresh run, choose a new `REPOS_CACHE_DIR` under `tests/.repos-cache/`.
Mismatched or modified caches are rejected, not deleted. Baselines have no
percentage tolerance; source or toolchain changes require reviewed
remeasurement rather than lowered thresholds.

### SCIP validation

The fixture suite requires clean, unmodified `scip lint` and strict snapshots.
The live-repository suite validates references, relationships, duplicates, and
document-local symbols against the complete decoded index.

SCIP CLI v0.6.1's
[relationship lint pass](https://github.com/sourcegraph/scip/blob/v0.6.1/cmd/scip/lint.go)
can report cross-document targets as missing because it checks relationships
before registering all documents' symbols. The live suite uses complete-index
checks instead of that order-dependent pass. This does not relax relationship
integrity requirements.

## Repository structure

| Location | Responsibility |
|----------|----------------|
| [src/scip_ada-main.adb](src/scip_ada-main.adb) | Executable entry point |
| [src/scip_ada-cli.adb](src/scip_ada-cli.adb) | CLI, exclusions, package identity, and execution |
| [src/scip_ada-project.adb](src/scip_ada-project.adb) | Evaluated GPR and directory discovery |
| [src/lal/](src/lal/) | Semantic analyzer and explicit source-file unit provider |
| [src/scip_ada-lal-types.ads](src/scip_ada-lal-types.ads) | Shared semantic model |
| [src/scip_ada-scip-symbols.adb](src/scip_ada-scip-symbols.adb) | SCIP descriptors and symbol identities |
| [src/scip_ada-scip-emitter.adb](src/scip_ada-scip-emitter.adb) | Deterministic index emission |
| [src/scip_ada-scip-protobuf.adb](src/scip_ada-scip-protobuf.adb) | Protobuf encoding |
| [tests/src/](tests/src/) | AUnit tests |
| [tests/fixtures/](tests/fixtures/) | Analysis inputs and snapshot baselines |

See the [architecture](docs/design.md) and [Libadalang guide](docs/libadalang.md)
for implementation contracts.

## CI and distribution

[CI](.github/workflows/ci.yml) builds and runs unit tests on Linux x86_64,
macOS arm64, and Windows x86_64. Linux also runs fixture and regression tests.
Windows exercises the production source-directory command, caches dependency
builds, and collects native exit status and GDB diagnostics on test failures.

The [release workflow](.github/workflows/release.yml) runs for `v*` tags.
It builds optimized binaries with these asset names:

| Platform | Asset |
|----------|-------|
| Linux x86_64 | `scip-ada-<tag>-linux-x86_64` |
| macOS arm64 | `scip-ada-<tag>-macos-arm64` |
| Windows x86_64 | `scip-ada-<tag>-windows-x86_64.exe` |

## Contribution guidelines

- Branch from `main` and keep changes focused.
- Follow the surrounding Ada naming and formatting conventions.
- Add focused tests for behavior being introduced or corrected. Preserve exact
  navigation targets, diagnostics, and integrity checks.
- Run the smallest relevant test set; semantic or emission changes should also
  pass `make e2e`.
- Report issues with the platform, toolchain, exact command, diagnostics, and a
  minimal reproducer where possible.
