# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- **Libadalang-primary architecture** (#23) — replaced the GNAT `.ali` cross-reference parser and dual ALI+LAL enrichment pipeline with a single-pass Libadalang semantic analyzer (`SCIP_Ada.LAL.Analyzer`), eliminating the requirement to compile projects with `gprbuild` before indexing
- **Accurate hierarchical SCIP symbols** — symbols now preserve typed Ada scope chains (`Package/Type#Field.`, `Package/Subp(+N).(Param)`), deterministic overload disambiguation, canonical spec/body unification, generic template linking, per-document `local N` symbols, and `gnat standard` / `gnat ada_runtime` external package identities
- **CLI flags** — replaced `--ali-dir`/`-d` with `--source-dir`/`-s` for indexing directories of `.ads`/`.adb` files without a `.gpr` file; removed `--enrich`, `--no-enrich`, and the `ENRICH` GPR scenario toggle
- **Tooling & CI updates** — updated Alire (`2.1.1`), `setup-alire@v6.0.0`, GitHub Actions workflow actions, and E2E scripts (now validating with `scip lint` and strict `scip snapshot` without compilation)
- **Evaluated project discovery** — GPR variables, scenario branches, source lists, exclusions, naming and project extensions now select actual indexed sources; imported dependencies remain external. Invalid GPR recovery is explicitly diagnosed and limited to literal source directories.
- **Hardening and encoding** — UTF-8 source-directory decoding, explicit Unicode-scalar position encoding (including tabs/CRLF), escaped root URIs, visible recovery diagnostics, nonzero invalid/unanalyzable-input failures, independent package-identity overrides, user-defined operator references and resolved-only deduplicated relationships.
- **Conservative overload evidence** — unknown argument forms no longer eliminate candidate overloads; arithmetic, conditional, unary, aggregate and prefixed-call regressions distinguish omitted unproven bindings from retained typed compounds. Runtime identity now uses actual toolchain provenance, and snapshot comparisons require complete nonempty file sets.
- **Live-source verification** — pinned repositories use measured exact document/definition/occurrence baselines and source-coordinate symbol checks. Live testing also fixed generic body-only overload collisions and anonymous callback-profile symbol leakage.

### Added

- Focused semantic/role/local-scope and deterministic-emission AUnit regressions; isolated source-only, evaluated-GPR, partial-code, Unicode, CLI and fail-closed E2E harness regressions, run by `make e2e` and CI.

### Removed

- Removed the GNAT `.ali` parser (`SCIP_Ada.ALI.*`), ALI-to-SCIP mapping (`SCIP_Ada.SCIP.Mapping`), `src/lal_stubs/`, and legacy `ENRICH=no` minimal build targets

## [0.1.0] - 2026-03-23

### Added

- **ALI parser** — reads GNAT `.ali` cross-reference data, handling all 30+ entity kind characters and 15+ reference kind characters from `lib-writ.ads`
- **SCIP protobuf emitter** — hand-written minimal protobuf encoder (varint + length-delimited wire types), no external protobuf dependency
- **SCIP symbol strings** — fully qualified symbol string construction with package/type/method/parameter descriptors, overload disambiguation, and child package chains
- **ALI→SCIP kind mapping** — maps all ALI entity kinds to SCIP `SymbolInformation.Kind` and reference kinds to SCIP `SymbolRole` bitsets
- **GPR project discovery** — lightweight GPR file parser to locate source directories and object directories for `.ali` file collection
- **Directory mode** — `--ali-dir` flag for projects without a `.gpr` file; recursively scans for `.ali` files
- **Libadalang enrichment** — optional pass adding type signatures, documentation comments, tagged-type dispatch relationships (`is_type_definition`, `is_implementation`), and fine-grained symbol kinds (`Interface`, abstract display names)
- **Ada 2022 support** — all Ada 2022 constructs recognized by GNAT are handled (declare expressions, delta aggregates, iterated component associations, user-defined literals, parallel blocks, `'Reduce`)
- **CLI** — `scip-ada index` and `scip-ada version` commands with `--project`, `--ali-dir`, `--output`, `--verbose`, `--quiet`, `--exclude`, `--enrich`, `--no-enrich` flags
- **Multi-platform builds** — CI on Linux x86_64, macOS arm64, macOS x86_64, Windows x86_64
- **Static binary distribution** — release workflow producing single-binary artifacts for all supported platforms
- **Conditional compilation** — `ENRICH` scenario variable selects libadalang (`yes`) or stub (`no`) implementation at build time
