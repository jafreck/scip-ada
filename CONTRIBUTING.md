# Contributing to scip-ada

Thank you for your interest in contributing to scip-ada! This guide covers development setup, testing, and contribution workflows.

## Development Setup

### Prerequisites

- **GNAT** — the Ada compiler (GCC-based). Version 14 or later recommended.
- **Alire** — the Ada package manager. Install from [alire.ada.dev](https://alire.ada.dev/).
- **GPRbuild** — the Ada build system (usually installed alongside GNAT).

#### Linux (Debian/Ubuntu)

```bash
# Install GNAT and GPRbuild
sudo apt install gnat gprbuild

# Install Alire
curl -Lo alr https://github.com/alire-project/alire/releases/latest/download/alr-linux-x86_64
chmod +x alr
sudo mv alr /usr/local/bin/
```

#### macOS

```bash
# Install Alire (includes GNAT toolchain management)
brew install alire

# Or download directly:
curl -Lo alr https://github.com/alire-project/alire/releases/latest/download/alr-macos
chmod +x alr
mv alr /usr/local/bin/

# Alire will install the GNAT toolchain on first build
```

#### Windows

1. Download [`alr.exe`](https://github.com/alire-project/alire/releases/latest) and add it to your `PATH`.
2. Run `alr toolchain --select` to install a GNAT toolchain.
3. Use a terminal that supports Unix-style paths (Git Bash, MSYS2, or Windows Terminal with PowerShell).

> **Windows note:** The project builds and tests pass on Windows. Use `.\bin\scip_ada.exe` instead of `./bin/scip_ada`. Test fixtures use forward slashes internally; this is handled automatically.

### Building

```bash
git clone https://github.com/jafreck/scip-ada.git
cd scip-ada

# Development build
alr build

# Release build
alr build --release
```

### Running

```bash
# From the project root
./bin/scip_ada --help
./bin/scip_ada index --project my_project.gpr
./bin/scip_ada index --source-dir src/
./bin/scip_ada version
```

## Testing

### Unit tests

Unit tests use [AUnit](https://github.com/AdaCore/aunit) and cover Libadalang analysis, project discovery, SCIP symbol construction, and SCIP protobuf emission.

```bash
# Build and run unit tests
make test
```

Or manually:

```bash
alr build
alr exec -- gprbuild -p -P tests/scip_ada_tests.gpr
alr exec -- ./bin/test_runner
```

The `-p` flag creates missing test object and executable directories on a fresh
checkout, including on Windows.
Windows CI caches resolved dependency builds separately from test results and
collects a GDB backtrace if the native test process fails.

Automatic exception traceback capture (`-Es`) is disabled on Windows for both
the application and tests. GNAT's traceback collector can fail in
`RtlVirtualUnwind` while handling an ordinary `GNAT.Expect.Process_Died`
exception. Exception handling and error messages remain enabled; Linux and
macOS retain symbolic traceback capture.

### End-to-end tests

E2E tests copy only fixture sources and GPR files into fresh directories under
`tests/` (no object directory or ALI files), require exact document sets and key
symbols, require clean `scip lint`, and strictly compare `scip snapshot`
baselines. Both baseline and generated snapshots must contain exactly the
expected nonempty files; even two empty `src/` directories fail. Tests never clean
fixture/user snapshot directories.
SCIP's generated blank-line separators are permitted by a snapshot-only Git
whitespace attribute; snapshot content is still compared byte-for-byte.

`make e2e` also runs `tests/regression_test.sh`: decoded-JSON assertions cover
missing dependencies, broken/ambiguous code, evaluated GPR configuration and
external boundaries, local integrity, exact relationships, Unicode/tab/CRLF
positions, package identity and CLI failures. Controlled command failures test
the actual snapshot harness's negative paths. Created directories are cleaned
on exit. AUnit covers exact source-coordinate targets/roles, advanced Ada
constructs and byte-identical emission under shuffled input.

```bash
make e2e
```

Prerequisites for E2E tests:
- `jq` for semantic JSON assertions.
- `scip` CLI installed from the Sourcegraph releases, for example:

    ```bash
    mkdir -p "$HOME/bin"
    TAG="v0.6.1"
    OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
    ARCH="$(uname -m | sed -e 's/x86_64/amd64/')"
    curl -fsSL "https://github.com/sourcegraph/scip/releases/download/$TAG/scip-$OS-$ARCH.tar.gz" \
        | tar -xzf - -C "$HOME/bin" scip
    chmod +x "$HOME/bin/scip"
    ```

### Test fixtures

Test fixtures live in `tests/fixtures/`. Each E2E fixture is a self-contained Ada project directory with a `.gpr` file, `src/` directory, and `snapshot/` golden directory.

#### Adding a new fixture

1. Create a new directory under `tests/fixtures/`:
   ```
   tests/fixtures/my_feature/
   ├── my_feature.gpr
   └── src/
       └── my_feature.adb
   ```

2. Add the fixture, exact document set and key symbol to `tests/e2e_test.sh`,
   then deliberately generate and inspect its golden snapshot with
   `scip snapshot`. The test harness does not create missing baselines.

For focused runs, use `bash tests/e2e_test.sh hello` or
`bash tests/regression_test.sh`. CI runs both through `make e2e`.

### Pinned live repositories

`make e2e-repos` indexes five pinned, uncompiled repositories. For a fresh run,
set `REPOS_CACHE_DIR` to a new directory under `tests/.repos-cache/`; existing
caches must match the pinned commit and have no tracked changes. The harness
never deletes a mismatched cache. `KEEP_REPO_INDICES=1` retains indices and
decoded JSON for diagnosis.

The following exact baselines were measured on fresh clones on 2026-12-02 with
Libadalang 26.0.0, Alire's `gnat_native` 15.1.2 toolchain
(`gnatls` reports 15.0.1 20250418 prerelease), macOS arm64, and SCIP v0.6.1.
Definitions are definition-role occurrences, including specs and bodies—not
unique symbol counts. All projects use evaluated wrapper GPRs so runtime
resolution is available; PragmARC excludes `compile_all.adb`. Source-directory
mode remains covered by the fixture/regression suites.

| Repository | Pinned commit | Documents | Definitions | Occurrences |
|---|---|---:|---:|---:|
| ada-toml | `f51ff9730aa916f33981db4589666577e9dd05c7` | 8 | 967 | 5185 |
| ada-traits-containers | `2adadb542a92981bc1c988add1184013a203add3` | 82 | 3923 | 17134 |
| PragmARC | `0f279b9c99ace7d4c1b3fe4d5a3ff4b0ca233545` | 196 | 4869 | 22694 |
| whitakers-words | `9b11477e53f4adfb17d6f6aa563669dc71e0a680` | 112 | 4807 | 38501 |
| SPARKNaCl | `8e3cc2e6a67826cbfb1e36559238e03cb024a706` | 51 | 2593 | 13795 |

These are LAL measurements, not reduced/scaled ALI thresholds. There is no
automatic percentage tolerance: a justified source/toolchain change requires
remeasurement and review. Symbol kind/signature assertions select exact source
coordinates. For example, ATC's tagged `Vector`/`List`/`Map` extensions are
Class (7), their subtype aliases are Type (54), and SPARKNaCl's SHA-256 `Hash`
procedure is Function (17), not a same-named local object.

Using AST identity for uncertain contexts restored 4 TOML, 126 ATC and 226
Whitaker's Words read/call references previously hidden by coordinate collisions.
Direct old/new comparisons on identical pinned sources found no removed
occurrences or changed definition counts; every addition has a defined or
external target. Examples include `Length` at `src/toml-generic_dump.adb:499:33`,
`Has_Element` at `src/conts-lists-impl.ads:168:32`, and `Set_Col` at
`src/commands/makedict_main.adb:120:16`. Only those three occurrence baselines
increased; the other expectations and zero-tolerance policy are unchanged.

The live suite checks references, relationships, duplicates and per-document
locals against the complete decoded index. It does not use SCIP v0.6.1's
order-dependent cross-document relationship lint pass: that
[implementation](https://github.com/sourcegraph/scip/blob/v0.6.1/cmd/scip/lint.go)
checks each document's relationships before registering all other documents'
symbols and can falsely report existing targets as missing. Valid relationships
are not removed to work around the checker. The snapshot suite still requires
unmodified `scip lint` to be clean and a strict byte-for-byte snapshot match.

## Project Structure

```
src/
├── scip_ada.ads                    # Root package (version constant)
├── scip_ada-main.adb               # Entry point
├── scip_ada-cli.ads/.adb           # CLI argument parsing
├── scip_ada-project.ads/.adb       # GPR/directory source discovery
├── scip_ada-lal.ads                # LAL subsystem parent
├── scip_ada-lal-types.ads/.adb     # Semantic model types
├── lal/
│   └── scip_ada-lal-analyzer.*     # Single-pass Libadalang analyzer
├── scip_ada-scip.ads               # SCIP subsystem parent
├── scip_ada-scip-emitter.ads/.adb  # SCIP index emitter
├── scip_ada-scip-symbols.ads/.adb  # SCIP symbol string builder
└── scip_ada-scip-protobuf.ads/.adb # Minimal protobuf encoder
```

## Code Style

- Follow standard Ada naming conventions (Mixed_Case for identifiers).
- Keep packages focused — one responsibility per child package.
- The project uses `-gnatwa` (all warnings) and `-gnatyg` (GNAT style checks) by default.
- Run `make format` to auto-format with `gnatpp` (optional).

## Pull Request Guidelines

1. **Fork and branch** — create a feature branch from `main`.
2. **Test** — ensure `make test` passes before submitting.
3. **Describe** — write a clear PR description explaining what and why.
4. **Scope** — keep PRs focused on a single change.

## Reporting Issues

Open an issue on GitHub with:
- Your platform (OS, GNAT version, Alire version)
- The Ada project you're indexing (or a minimal reproducer)
- The exact command you ran
- The error output or unexpected behavior
