# Libadalang Integration Notes

## Overview

[Libadalang](https://github.com/AdaCore/libadalang) is AdaCore's library for
parsing and semantic analysis of Ada code. Licensed under **Apache 2.0 + LLVM
Exception** — the most permissive license in the Ada tooling ecosystem.

## Key APIs for SCIP

### Name Resolution
```python
import libadalang as lal

ctx = lal.AnalysisContext()
unit = ctx.get_from_file("hello.adb")

for name in unit.root.findall(lal.Name):
    decl = name.p_referenced_decl()
    if decl:
        print(f"{name.text} -> {decl.p_defining_name().text}")
```

### Type Information
```python
for expr in unit.root.findall(lal.Expr):
    typ = expr.p_expression_type()
    if typ:
        print(f"{expr.text} : {typ.p_defining_name().text}")
```

### Subprogram Signatures
```python
for subp in unit.root.findall(lal.SubpDecl):
    spec = subp.f_subp_spec
    params = spec.f_subp_params
    ret = spec.f_subp_returns
    # Build signature string from these
```

### Tagged Type Hierarchies
```python
for typ in unit.root.findall(lal.TypeDecl):
    if typ.p_is_tagged_type():
        # Find parent type
        parent = typ.p_base_type()
        # Find all primitive operations
        prims = typ.p_get_primitives()
```

## Use in scip-ada

Libadalang is `scip-ada`'s **primary single-pass analysis engine** (`SCIP_Ada.LAL.Analyzer`).
In one AST traversal per source file it extracts:

1. **Definitions & cross-references** — via `P_Referenced_Defining_Name`, `P_Canonical_Part`, `P_Get_Uninstantiated_Node`, and `P_Is_Write_Reference`
2. **Type signatures** — for `SymbolInformation.signature_documentation`
3. **Documentation comments** — leading `--` comments before declarations
4. **Type & override relationships** — derived types, implemented interfaces, and `P_Base_Subp_Declarations`
5. **Fine-grained symbol kinds** — `Interface`, `Class` (tagged/task/protected), `Struct` (untagged record), `Parameter`, `Field`, `TypeParameter`, etc.
6. **Project resolution** — uses `Libadalang.Project_Provider` (with `GNATCOLL.Projects`) for `.gpr` projects, with an explicit `SCIP_Ada.LAL.Source_Provider` when GPR loading fails or when indexing via `--source-dir`

Discovery also uses `GNATCOLL.Projects`, so the files indexed match evaluated
GPR source attributes rather than a textual approximation. The local set is
root-project and inherited sources under the GPR directory; imported projects
are resolution-only. Invalid GPRs produce diagnostics before limited literal
source-directory recovery.

The source-file provider discovers names/kinds using LAL's raw AST fields
and records each compilation unit's file and PLE root index. It handles multiple
units per file, child/generic units and separate subunits without filename
assumptions. Even its parse-only discovery context has an explicit empty
provider: no default empty-GPR initialization or `gnatls` subprocess is needed.
It never calls `P_` properties during discovery, including those named
"syntactic": these can initialize lexical environments and prematurely resolve
task/protected types against an incomplete map. The parse-only provider rejects
dependency lookups; only the completed provider enables semantic resolution.
Only supplied sources and LAL's built-in `Standard` are available in this mode;
missing runtime/external units return diagnostic-bearing analysis units.
Duplicate name/kind pairs warn and keep the first source-vector entry.
Diagnostic-bearing and pragma-only files supply no mappings; the analyzer still
parses input files independently for recoverable declarations and diagnostics.

Reference queries disable `Imprecise_Fallback`. Expected `Property_Error`s are
handled narrowly; unrelated exceptions reach the CLI and cause failure.
LAL may choose a first solution for illegal ambiguous code. Competing call
profiles are therefore retained as possible unless independent declaration/type
evidence rules them out. Unknown syntax and failed evidence queries never count
as incompatibility. A selected declaration must be the sole remaining profile;
otherwise a source-located diagnostic accompanies the omission. Callable
subreferences that rely on that unproven context are omitted too. The bounded
evidence analysis is intentionally conservative, not a legality checker.
Uncertainty is keyed by AST node identity, not overlapping source coordinates,
so a first-statement failure cannot suppress later sibling calls.
Only resolved relationship keys are emitted, never synthesized target names.
Parse diagnostics and unresolved-name counts remain visible even with
`--quiet`; an analysis with no project-local declarations fails.

Source-directory and fallback contexts/providers both use UTF-8. GPR contexts
honor the project's charset. `Tab_Stop => 1` makes LAL columns count Unicode
scalars, which are emitted with `Document.position_encoding = 3` (UTF-32).
This is separate from `Metadata.text_document_encoding`, which describes
source bytes and is unspecified for unsupported disk encodings.

Runtime symbol identity uses GNATCOLL's actual predefined source provenance,
excluding every source in the loaded project/dependency tree. Neither
GNAT-looking basenames nor directory spelling establishes runtime identity.

## Installation

### Via Alire (recommended)
```sh
alr get libadalang
alr build
```

### Via pip (Python bindings)
```sh
pip install libadalang
```

### From source
See https://github.com/AdaCore/libadalang/blob/master/user_manual/building.rst

## Memory Characteristics

- ~300MB per 100k lines of Ada code
- 450MB baseline for the runtime
- Generics and tagged types increase usage
- Aggregate projects may multiply usage

## Limitations

- Name resolution is not 100% complete for all Ada constructs
- Some complex generics may not resolve
- Ada 2022 support is in progress (not yet complete)
- Requires Ada project configuration (`.gpr` file) for full resolution
