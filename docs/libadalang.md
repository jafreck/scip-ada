# Libadalang integration

[Libadalang](https://github.com/AdaCore/libadalang) provides parsing, ASTs, and
semantic queries. The indexer uses its Ada API directly; Python bindings or a
language-server process are not required. The dependency constraint is
declared in [alire.toml](../alire.toml).

## Analysis context

[SCIP_Ada.LAL.Analyzer](../src/lal/scip_ada-lal-analyzer.adb) selects a provider
according to the input:

| Input | Unit provider | Source charset |
|-------|---------------|----------------|
| Loaded GPR project | `Libadalang.Project_Provider` with GNATCOLL.Projects | Project charset |
| Source directory | `SCIP_Ada.LAL.Source_Provider` | UTF-8 |
| Failed-GPR recovery | `SCIP_Ada.LAL.Source_Provider` | UTF-8 |

The GPR provider owns the project tree and environment for context lifetime.
Imported dependencies and predefined runtime sources can participate in name
resolution without becoming local index documents.

Contexts retain trivia for documentation extraction. `Tab_Stop => 1` makes
source columns count Unicode scalars rather than expanded tab stops.

## Explicit source-file provider

[Source_Provider.Create](../src/lal/scip_ada-lal-source_provider.ads) builds a
case-insensitive unit-name/kind map using Libadalang's parser.

1. A parse-only context reads supplied UTF-8 files with an explicit provider
   that rejects dependency lookup.
2. Raw AST fields supply unit names and specification/body kinds. Each mapping
   records a filename and a PLE root index for the compilation unit.
3. The completed provider supplies files and roots for semantic analysis.

Discovery must not perform name resolution or populate lexical environments.
It uses `Kind`, `F_` accessors, and syntax text rather than `P_` properties:
semantic property wrappers can populate environments before the map is ready.
Even discovery's context has an explicit provider, so source-directory
indexing does not initialize a default GPR provider or invoke `gnatls`.

The map supports Unicode and dotted names, child and generic units, separate
subunits, and multiple compilation units in one file. It does not infer unit
identity from filenames. Duplicate name/kind pairs warn and retain the first
source-vector entry.

Files with parse diagnostics and pragma-only files supply no mappings. The
analyzer still processes input files independently for recoverable declarations
and diagnostics. Missing units produce diagnostic-bearing analysis units;
only supplied sources and built-in `Standard` are available in this mode.

## Semantic extraction

The analyzer uses canonical and uninstantiated declaration identities to join
specifications, bodies, completions, and generic-template references.
`P_Referenced_Defining_Name` resolves name targets; `P_Is_Write_Reference`
helps classify access roles. Imprecise fallback is disabled.

The semantic model contains:

- Typed scope descriptors and declaration kinds.
- Definition, import, read, and write occurrences.
- Subprogram signatures and leading `--` documentation blocks.
- Derived-type/interface relationships and overriding-subprogram targets.
- Local versus external entities and runtime provenance.

See [architecture and SCIP mapping](design.md) for the output contract.

## Conservative resolution

Libadalang can return a candidate for illegal ambiguous code. The analyzer
therefore retains competing callable profiles unless independent
declaration/type evidence excludes them. Unknown expressions and failed
evidence queries do not count as incompatibility.

A selected profile must be the sole remaining candidate. Otherwise the
reference, and callable subreferences that depend on that unproven context,
are omitted with a source-located warning. Uncertain contexts are keyed by AST
node identity. Evidence analysis is bounded and is not an Ada legality checker.

Expected Libadalang `Property_Error`s are handled at the affected queries.
Unrelated exceptions reach the CLI and fail the command. Only resolved
relationship targets are emitted.

## Diagnostics and limits

Parse diagnostics and unresolved-name counts remain visible under `--quiet`.
Useful declarations can survive incomplete code; an analysis without
project-local declarations fails.

Full dependency and runtime resolution requires a usable GPR environment.
Source-directory mode intentionally does not discover a toolchain or search
for unsupplied units. Semantic coverage for complex generics, Ada 2022, and
erroneous code is limited by Libadalang and the indexer's conservative rules.

SCIP position encoding is UTF-32, independently of source disk encoding. GPR
charsets unsupported by SCIP's text-encoding enum leave disk-encoding metadata
unspecified.
