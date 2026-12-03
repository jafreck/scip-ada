# Architecture

`scip-ada` is an Ada command-line application that turns source-level
Libadalang analysis into a SCIP protobuf index. The target project is not
compiled, and compiler-generated cross-reference files are not inputs.

```text
GPR project or source directory
              |
       Source discovery
              |
   Libadalang unit provider
              |
       Semantic analysis
              |
        Semantic_Model
              |
     Symbols and protobuf
              |
          index.scip
```

## Execution pipeline

1. The [CLI](../src/scip_ada-cli.adb) validates arguments, discovers sources,
   applies path-substring exclusions, and selects package identity.
2. [Project discovery](../src/scip_ada-project.adb) evaluates a GPR project
   through GNATCOLL.Projects or recursively scans a directory. The source set
   is sorted and deduplicated.
3. The [analyzer](../src/lal/scip_ada-lal-analyzer.adb) creates a Libadalang
   context, visits input ASTs, and collects canonical entities, occurrences,
   signatures, comments, and relationships.
4. The [emitter](../src/scip_ada-scip-emitter.adb) assigns symbols, orders and
   deduplicates output, and writes the index through the
   [protobuf encoder](../src/scip_ada-scip-protobuf.adb).

## Discovery and index boundaries

For GPR input, the project-file directory is the index root. Evaluated root
and inherited sources under that directory are indexed. Imported projects
and sources outside the root remain available for name resolution but are not
emitted as project documents.

GPR evaluation honors active scenario branches, source lists and exclusions,
naming rules, and project extensions. The caller must supply the environment
needed to locate imported projects and the GNAT toolchain.

For directory input, the supplied directory is the root and `.ads`/`.adb`
files are found recursively. An explicit provider maps parsed unit names to
files and compilation-unit roots. Only supplied sources and built-in
`Standard` are available for semantic resolution.

Failed GPR loading is diagnosed before limited literal `Source_Dirs`
discovery. This recovery path does not evaluate GPR expressions or imports.
It uses the same explicit provider as directory mode.

See [Libadalang integration](libadalang.md) for provider and resolution
invariants.

## Semantic model

[SCIP_Ada.LAL.Types](../src/scip_ada-lal-types.ads) separates analysis from
serialization:

- **Entities** carry canonical declaration keys, typed scope segments, kinds,
  source locations, local/external classification, signatures, documentation,
  and relationships.
- **Occurrences** identify source locations, roles, and entity keys.
- **Relationships** identify resolved entity targets and type/implementation
  flags.
- **Model metadata** records the project root, selected source paths, source
  encoding, and unresolved-reference count.

Canonical keys are based on declaration path, line, and column. Specification,
body, and completion occurrences share the canonical target. Generic usages
link to template declarations where Libadalang supplies that identity.

## SCIP symbols

Global symbols have this shape:

```text
scip-ada <manager> <package> <version> <descriptor-chain>
```

Package identity comes from index-root Alire metadata, project/directory
defaults, and independent CLI overrides.

| Descriptor | Meaning |
|------------|---------|
| `Name/` | Package or namespace |
| `Name#` | Type |
| `Name.` | Term or field |
| `Name().`, `Name(+1).` | Subprogram with deterministic overload identity |
| `[Name]` | Generic formal type parameter |
| `(Name)` | Subprogram parameter |

For example:

```text
scip-ada . Multi_Unit . Utils/Add().
scip-ada . Tagged_Types . Shapes/Circle#
```

Typed scope segments preserve package, type, subprogram, and parameter
boundaries. Local declarations use per-document `local N` symbols.

External definitions are included in `external_symbols`. Built-in declarations
use `gnat standard`; actual GNAT runtime sources use `gnat ada_runtime`.
Runtime membership comes from predefined-source provenance, excluding sources
in the loaded project/dependency tree.

## Ada-to-SCIP mapping

| Ada declaration | SCIP kind |
|-----------------|-----------|
| Package, generic package, package instantiation or renaming | Namespace |
| Procedure, function, generic subprogram or subprogram renaming | Function |
| Entry or entry body | Method |
| Tagged record, task type, protected type | Class |
| Interface type | Interface |
| Untagged record | Struct |
| Enumeration / enumeration literal | Enum / EnumMember |
| Record component or discriminant | Field |
| Subprogram parameter | Parameter |
| Constant or named number | Constant |
| Generic formal type | TypeParameter |
| Scalar, array, access, private type, or subtype | Type |
| Variable, exception, label, task object, protected object | Variable |

Declarations, bodies, and completions carry the definition role. `with`
references carry the import role. Assignment targets and writable actual
parameters carry write access; reads, calls, type references, and `end` names
carry read access.

Signatures are emitted as `signature_documentation`; leading Ada comments
become documentation. Derived types and implemented interfaces carry
`is_type_definition`; overriding operations carry `is_implementation`.
Relationships require resolved targets, not synthesized names.

## Encoding and determinism

Document paths are relative to the index root, with `/` separators. The
absolute project-root URI percent-encodes reserved characters.

Ranges use zero-based lines and UTF-32 Unicode-scalar columns. A tab occupies
one column. Source-directory and recovery inputs are UTF-8; GPR input uses the
project charset. Disk-encoding metadata is separate from range encoding and
is unspecified when SCIP cannot represent the charset.

The emitter sorts documents, entities, occurrences, relationships, and
external symbols, deduplicating repeated occurrences and relationships.
Local symbol numbering is deterministic within each document.

## Failure contract

Recoverable parse and resolution problems produce diagnostics while preserving
usable information. An unresolved or unproven ambiguous target is not guessed.
Partial output can be successful, so consumers should retain warnings.

Invalid or empty inputs, an analysis with no project-local declarations, and
output errors fail the command. Warnings and errors remain visible under
`--quiet`. See the [CLI reference](../README.md#cli-reference) and
[test guide](../CONTRIBUTING.md#tests).
