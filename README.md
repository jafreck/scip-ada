<div align="center">
   <h1>scip-ada</h1>
   <p><strong>A SCIP indexer for Ada and SPARK</strong></p>
   <p>
      <img alt="Ada 2022" src="https://img.shields.io/badge/Ada-2022-0F766E?style=for-the-badge">
      <img alt="SPARK supported" src="https://img.shields.io/badge/SPARK-supported-4338CA?style=for-the-badge">
      <img alt="SCIP by Sourcegraph" src="https://img.shields.io/badge/SCIP-Sourcegraph-F96316?style=for-the-badge&logo=sourcegraph&logoColor=white">
   </p>
   <p>
      <a href="https://github.com/jafreck/scip-ada/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/jafreck/scip-ada/actions/workflows/ci.yml/badge.svg"></a>
      <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-Apache--2.0-blue.svg"></a>
   </p>
</div>

`scip-ada` analyzes Ada and SPARK source code with
[Libadalang](https://github.com/AdaCore/libadalang) and writes an
[`index.scip`](https://github.com/sourcegraph/scip) code-intelligence index.
The project being indexed does not need to be compiled.

## Features

- Index evaluated GPR projects or recursively scan a source directory.
- Extract definitions, references, signatures, leading documentation comments,
  symbol kinds, type hierarchies, and override relationships.
- Preserve canonical specification/body targets, generic-template references,
  overload identities, and local scopes.
- Recover useful information from incomplete code and missing dependencies,
  with visible diagnostics rather than guessed targets.
- Emit deterministic SCIP protobuf with explicit Unicode position encoding.

CI builds and tests Linux x86_64, macOS arm64, and Windows x86_64.

## Installation

Install [Alire](https://alire.ada.dev/) and select a compatible GNAT/GPRbuild
toolchain with `alr toolchain --select`. Alire resolves the dependencies in
[alire.toml](alire.toml).

```bash
git clone https://github.com/jafreck/scip-ada.git
cd scip-ada
alr build
./bin/scip_ada --help
```

The executable is `bin/scip_ada` on Unix and `bin/scip_ada.exe` on Windows.
Add that directory to your `PATH` to use the commands below from other projects.
The executable name uses an underscore; the SCIP symbol scheme is `scip-ada`.

For optimized builds, use `alr build --release`. On macOS, use
`alr build --release -- -XSTATIC_LINK=no`.

## Quick start

Run from the project you want to index:

```bash
scip_ada index --project my_project.gpr
```

For an Alire-managed target project, run inside its environment so imported
GPR projects and the selected toolchain are available:

```bash
alr exec -- scip_ada index --project my_project.gpr
```

Alternatively, index `.ads` and `.adb` files without a GPR file:

```bash
scip_ada index --source-dir src/
```

Each command writes `index.scip` in the current working directory. Use
`--output` to choose another path.

### Inspect the index

Install the [SCIP CLI](https://github.com/sourcegraph/scip/releases) separately
to inspect or validate an index:

```bash
scip print --json index.scip
scip lint index.scip
```

SCIP-compatible consumers can load the generated file using their own import
workflow; `scip-ada` does not upload it. See the
[SCIP lint limitation](CONTRIBUTING.md#scip-validation) when validating
cross-document relationships with SCIP CLI v0.6.1.

## CLI reference

```text
scip_ada <command> [OPTIONS]
```

| Command | Description |
|---------|-------------|
| `index` | Analyze Ada sources and write a SCIP index |
| `version` | Print version information |
| `--help`, `-h` | Show general help |

### Index options

Specify exactly one of `--project` or `--source-dir`.

| Option | Short | Description |
|--------|-------|-------------|
| `--project <file.gpr>` | `-p` | GPR project to index |
| `--source-dir <path>` | `-s` | Recursively scan a directory for `.ads` and `.adb` files |
| `--output <path>` | `-o` | Output path; defaults to `index.scip` |
| `--verbose` | | Show detailed progress |
| `--quiet` | `-q` | Suppress progress, but keep warnings and errors |
| `--exclude <text>` | | Exclude source paths containing this literal substring; repeatable |
| `--package-manager <name>` | | Override the SCIP package manager |
| `--package-name <name>` | | Override the SCIP package name |
| `--package-version <version>` | | Override the SCIP package version |
| `--help` | `-h` | Show index-command help |

Exclusions are case-sensitive substring matches, not glob or regular-expression
patterns.

Package identity defaults come from `alire.toml` in the index root. Without
Alire metadata, the name comes from the GPR project or source-directory name,
and manager/version default to `.`. Each CLI override is independent.

```bash
scip_ada index --project my_project.gpr --output my_index.scip
scip_ada index --project my_project.gpr --verbose --exclude tests/
scip_ada index --source-dir src/ --package-name my_library --package-version 1.2.0
scip_ada version
```

## Source selection and resolution

### GPR projects

GPR projects are evaluated through GNATCOLL.Projects. Variables, active
`case`/`external` branches, source lists, exclusions, naming rules, and project
extensions determine the source set.

The index root is the GPR file's directory. Root-project and inherited sources
under that root become documents. Imported projects and sources outside the
root are available for resolution but remain external symbols. Full runtime
resolution requires a configured GNAT installation and accessible dependencies.

### Source directories

The supplied directory is the index root. Sources are decoded as UTF-8.
Libadalang discovers unit names from syntax, supporting specification/body,
child, generic, separate, and multiple-compilation-unit mappings without
requiring standard filenames.

This mode needs no compiler on `PATH` and starts no compiler-discovery process.
Only supplied sources and Libadalang's built-in `Standard` are available;
unsupplied runtime and dependency units remain unresolved.

### Recovery and failures

If a GPR cannot load, diagnostics identify the failure and indexing attempts a
limited literal `Source_Dirs` fallback. That fallback does not evaluate
variables, cases, naming rules, or imported projects.

Recoverable parse errors and unresolved names produce warnings while usable
declarations and references are retained. Unproven ambiguous targets are
omitted. A successful exit can therefore represent a partial index; review
warnings when completeness matters.

Invalid arguments or paths, empty or fully excluded inputs, analysis with no
project-local declarations, and output failures return nonzero.

## Output and limitations

- Documents use root-relative paths; the project-root URI escapes spaces and
  reserved characters.
- Ranges are zero-based, with UTF-32 Unicode-scalar columns. A tab counts as one
  column. Disk encoding is separate: source-directory input is UTF-8; GPR input
  honors the project's charset.
- GNAT `Standard` and runtime declarations have external package identities.
  Runtime classification uses toolchain source provenance, not filename
  spelling.
- Ada 2022, SPARK, complex generic, and erroneous-code resolution depend on
  Libadalang's capabilities. The indexer is not an Ada legality checker or
  SPARK proof tool.
- Every invocation analyzes the selected source set. There is no incremental
  indexing or published performance benchmark.

## Documentation

- [Architecture and SCIP mapping](docs/design.md)
- [Libadalang providers and semantic analysis](docs/libadalang.md)
- [Performance and measurement](docs/performance.md)
- [Development, testing, and contributions](CONTRIBUTING.md)

## License

See [LICENSE](LICENSE) for the Apache License, Version 2.0.
