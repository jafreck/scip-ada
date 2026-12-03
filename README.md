<div align="center">
   <h1>scip-ada</h1>
   <p><strong>An SCIP indexer for Ada and SPARK</strong></p>
   <p>
      <img alt="Ada 2022" src="https://img.shields.io/badge/Ada-2022-0F766E?style=for-the-badge">
      <img alt="SPARK supported" src="https://img.shields.io/badge/SPARK-supported-4338CA?style=for-the-badge">
      <img alt="SCIP by Sourcegraph" src="https://img.shields.io/badge/SCIP-Sourcegraph-F96316?style=for-the-badge&logo=sourcegraph&logoColor=white">
   </p>
   <p>
      <a href="https://github.com/jafreck/scip-ada/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/jafreck/scip-ada/actions/workflows/ci.yml/badge.svg"></a>
      <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-Apache--2.0-blue.svg"></a>
      <a href="https://alire.ada.dev/crates/scip_ada"><img alt="Alire" src="https://img.shields.io/badge/alire-scip__ada-orange"></a>
   </p>
</div>

An [SCIP](https://github.com/sourcegraph/scip) indexer for Ada and SPARK, producing language-agnostic code intelligence indices from Ada source code.

## Overview

`scip-ada` analyzes Ada and SPARK source files directly using [libadalang](https://github.com/AdaCore/libadalang) — with no compilation prerequisite — and emits an `index.scip` file containing definitions, cross-references, type signatures, documentation comments, tagged-type relationships, and symbol kinds.

The resulting `index.scip` can be consumed by any SCIP-compatible tool, including [Sourcegraph](https://sourcegraph.com), [Lore](https://github.com/AdalineAi/Lore), and others.

### Features

- **Direct source analysis** — indexes directly from `.gpr` projects or raw source directories without running `gprbuild`
- **Rich code intelligence** — definitions, cross-references, subprogram signatures, doc comments, overload disambiguation, tagged-type hierarchies, and override relationships
- **Error-tolerant** — built on Libadalang's error-recovering parser with automatic fallback when external GPR dependencies are missing
- **Ada 2022 & SPARK support** — handles Ada 2012/2022 and SPARK constructs recognized by Libadalang
- **Single binary** — trivial deployment across Linux x86_64, macOS arm64, and Windows x86_64

## Installation

### Binary download (recommended)

Download a pre-built binary from the [latest release](https://github.com/jafreck/scip-ada/releases/latest):

| Platform | Binary |
|----------|--------|
| Linux x86_64 | `scip-ada-linux-x86_64` |
| macOS arm64 (Apple Silicon) | `scip-ada-macos-arm64` |
| Windows x86_64 | `scip-ada-windows-x86_64.exe` |

#### Linux

```bash
curl -Lo scip-ada https://github.com/jafreck/scip-ada/releases/latest/download/scip-ada-linux-x86_64
chmod +x scip-ada
sudo mv scip-ada /usr/local/bin/
```

#### macOS (Apple Silicon)

```bash
curl -Lo scip-ada https://github.com/jafreck/scip-ada/releases/latest/download/scip-ada-macos-arm64
chmod +x scip-ada
mv scip-ada /usr/local/bin/
```

#### Windows

Download `scip-ada-windows-x86_64.exe` from the release page and place it on your `PATH`.

### Build from source with Alire

Requires [Alire](https://alire.ada.dev/) (the Ada package manager) and GNAT.

```bash
git clone https://github.com/jafreck/scip-ada.git
cd scip-ada
alr build --release
# Binary is at bin/scip_ada
```

## Quick Start

### Step-by-step example

1. **Run `scip-ada`** directly on your `.gpr` project (no prior `gprbuild` required):

   ```bash
   scip-ada index --project my_project.gpr
   ```

   Or point directly at a directory of Ada source files (`.ads`/`.adb`) without a `.gpr` file:

   ```bash
   scip-ada index --source-dir src/
   ```

   This writes `index.scip` in the current directory.

2. **Verify the output** (optional, requires the [SCIP CLI](https://github.com/sourcegraph/scip)):

   Install `scip` from the Sourcegraph releases and place it on your `PATH`:

   ```bash
   mkdir -p "$HOME/bin"
   TAG="v0.6.1"
   OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
   ARCH="$(uname -m | sed -e 's/x86_64/amd64/')"
   curl -fsSL "https://github.com/sourcegraph/scip/releases/download/$TAG/scip-$OS-$ARCH.tar.gz" \
     | tar -xzf - -C "$HOME/bin" scip
   chmod +x "$HOME/bin/scip"
   ```

   ```bash
   scip lint index.scip
   scip print --json index.scip | head -20
   ```

### Example output

Given a simple Ada project:

```ada
-- hello.ads
package Hello is
   procedure Say_Hello (Name : String);
end Hello;

-- hello.adb
with Ada.Text_IO;
package body Hello is
   procedure Say_Hello (Name : String) is
   begin
      Ada.Text_IO.Put_Line ("Hello, " & Name & "!");
   end Say_Hello;
end Hello;
```

Running `scip-ada index --project hello.gpr --verbose` produces an index containing:

- **Definitions** for `Hello` (package), `Say_Hello` (procedure), `Name` (parameter)
- **References** to `Ada.Text_IO.Put_Line`, `String`, and other standard library symbols
- **SCIP symbols** like `scip-ada . hello . Hello/Say_Hello().` and `scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).`
- **Occurrences** with precise file, line, and column positions

## CLI Reference

```
scip-ada <command> [OPTIONS]
```

### Commands

| Command | Description |
|---------|-------------|
| `index` | Index an Ada project and produce `index.scip` |
| `version` | Print version information |

### `scip-ada index`

```
scip-ada index [OPTIONS]
```

One of `--project` or `--source-dir` must be specified.

| Option | Short | Description |
|--------|-------|-------------|
| `--project <file.gpr>` | `-p` | GPR project file to index |
| `--source-dir <path>` | `-s` | Directory of Ada source files (`.ads`/`.adb`, recursive scan) |
| `--output <path>` | `-o` | Output file path (default: `index.scip`) |
| `--verbose` | | Show detailed progress information |
| `--quiet` | `-q` | Suppress progress; warnings and errors remain visible |
| `--exclude <pattern>` | | Exclude files matching pattern (repeatable) |
| `--package-manager <name>` | | Package manager (default: `alire` if `alire.toml` is present, else `.`) |
| `--package-name <name>` | | Package/crate name (default: `alire.toml` name or GPR project name) |
| `--package-version <ver>` | | Package version (default: `alire.toml` version or `.`) |
| `--help` | `-h` | Show help message |

### Examples

```bash
# Index a GPR project directly from source
scip-ada index --project my_project.gpr

# Index with custom output path
scip-ada index --project my_project.gpr --output my_index.scip

# Index a directory of Ada source files without a .gpr file
scip-ada index --source-dir src/

# Verbose output, exclude test files
scip-ada index --project my_project.gpr --verbose --exclude tests/

# Override SCIP package identity
scip-ada index --project my_project.gpr --package-manager alire --package-name my_crate --package-version 1.2.0

# Print version
scip-ada version
```

### Project selection, recovery and encoding

Valid GPR projects are **evaluated**, not text-scanned: variables, active
`case`/`external` branches, `Source_Files`, exclusions and naming rules determine
the source set. Root-project sources and inherited/overridden sources under the
GPR directory are indexed. Imported projects and sources outside that index
root remain available for resolution, but are emitted as external symbols, not
as documents belonging to the current package.

If a GPR cannot load (for example, an imported project is missing), diagnostics
identify the failure and indexing attempts a **limited literal `Source_Dirs`
fallback** with an explicit source-file unit provider. This fallback does not
evaluate variables, cases, custom naming or imports. Recoverable Ada syntax
errors and unresolved names produce warnings while valid declarations/references
are retained.
Unresolved targets are not guessed; no analyzable declarations, empty/excluded
inputs, invalid paths and output failures return nonzero.

`--source-dir` and fallback sources are decoded as UTF-8. LAL discovers unit
names and specification/body mappings from raw AST fields, including child,
separate and multi-unit sources, without initializing lexical environments.
Discovery and resolution use explicit providers:
source-directory mode needs no GNAT on `PATH` and starts no compiler-discovery
subprocess. Only supplied sources and LAL's built-in `Standard` are available;
unsupplied runtime/external dependencies remain unresolved, not guessed.
Duplicate name/kind pairs warn and retain the first file in source order;
files with parse diagnostics supply no mappings but still undergo recoverable
analysis. GPR mode honors the project charset (use `-gnatW8` for UTF-8).
SCIP ranges explicitly use
**UTF-32 code-unit offsets**: zero-based Unicode scalar columns, with each tab
counted once, independent of UTF-8 disk encoding. Project-root file URIs escape
spaces and reserved characters; document paths remain ordinary relative paths.
SCIP's disk-encoding metadata is left unspecified for charsets it cannot
represent, such as Latin-1.

Package manager, name and version default independently from `alire.toml`;
overriding any one on the command line preserves the other defaults.

## Supported Ada Constructs

`scip-ada` extracts definitions, references, kinds, signatures, documentation comments, and relationships directly from Libadalang's AST and semantic resolver.

### Entity kinds

| Ada Construct | SCIP Kind |
|---------------|-----------|
| Package / generic package / instantiation / renaming | Namespace |
| Procedure / function / generic subprogram / renaming | Function |
| Entry / entry body | Method |
| Tagged record / task type / protected type | Class |
| Interface type | Interface |
| Untagged record type | Struct |
| Enumeration type | Enum |
| Enumeration literal | EnumMember |
| Record component / discriminant | Field |
| Formal subprogram parameter | Parameter |
| Constant object / named number | Constant |
| Generic formal type | TypeParameter |
| Scalar / array / access / private type / subtype | Type |
| Variable / exception / task or protected object / label | Variable |

### Reference roles

| Reference | SCIP Role |
|-----------|-----------|
| Declaration / body / completion | Definition |
| `with` clause | Import |
| Assignment target / `out` or `in out` parameter | WriteAccess |
| Read reference / call / type reference / `end` name | ReadAccess |

### Rich semantic metadata

- **Type signatures** — subprogram parameter profiles encoded in `SymbolInformation.signature_documentation`
- **Documentation comments** — leading `--` comment blocks extracted and attached to symbols
- **Tagged type relationships** — `is_type_definition` for derived types and implemented interfaces, `is_implementation` for overriding operations
- **Overload disambiguation** — overloaded subprograms receive deterministic SCIP disambiguators (`Foo().`, `Foo(+1).`, `Foo(+2).`)
- **Cross-unit & generic resolution** — generic instantiation usages link directly back to their generic template declarations

## Known Limitations

- **Ada 2022 & complex generics** — semantic resolution coverage depends on Libadalang (`^26.0.0`). For overloaded calls, only independent declaration/type evidence can exclude competing profiles. Unknown expressions remain possible, so an unproven selection is omitted with a source-located warning, including callable references dependent on that context. Typed arithmetic, conditional, unary and concatenation evidence is bounded; this is not an Ada legality checker. Conservative omissions are preferable to guessed links.
- **Runtime resolution** — resolving GNAT runtime units (such as `Ada.Text_IO`) requires a GPR project with a detectable GNAT installation (`gnatls` on `PATH`). Runtime identity comes from the toolchain's predefined sources, excluding project/dependency sources—not filenames such as `g-custom.ads` or directories named `adainclude`. Source-directory mode still indexes local code and `Standard`, warning about unresolved runtime-dependent references.
- **No incremental indexing** — the entire project is analyzed on each run.

## Architecture

See [docs/design.md](docs/design.md) and [docs/libadalang.md](docs/libadalang.md) for design details.

```
┌─────────────┐     ┌──────────────────────┐     ┌──────────────┐
│  Ada Source │────▷│  Libadalang Analyzer │────▷│ SCIP Emitter │──▷ index.scip
│ (.gpr / dir)│     │  (single-pass AST +  │     │  (protobuf)  │
└─────────────┘     │  semantic analysis)  │     └──────────────┘
                    └──────────────────────┘
```

1. **Project Discovery** — evaluates `.gpr` source selection through `GNATCOLL.Projects`, or recursively scans a source directory, and reads `alire.toml` package metadata when present
2. **Libadalang Analyzer** — loads the project via `Libadalang.Project_Provider` (using an explicit source-file provider for source directories or GPR recovery) and walks each AST in a single pass to collect canonical entities, cross-references, signatures, docs, and relationships
3. **SCIP Emitter** — assigns deterministic SCIP symbols, encodes protobuf messages, and writes `index.scip`

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development setup, testing, and contribution guidelines.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE) for the full text.
