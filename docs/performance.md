# Performance

`scip-ada` performs source-level semantic analysis and writes a SCIP index.
It does not compile or link the target project, and does not read
compiler-generated cross-reference files.

## Work performed per invocation

- Discover the selected source set.
- Load a GPR provider or construct a source-file unit map.
- Parse and resolve Ada declarations and references.
- Build the semantic model, sort/deduplicate output, and encode protobuf.

There is no incremental index or persistent analysis cache. The Libadalang
context and semantic model remain live during indexing. Time and memory depend
on the source set, dependency graph, generic/overload complexity, and emitted
symbol and occurrence counts.

## Measuring an indexing run

Use an optimized indexer build; see
[build instructions](../CONTRIBUTING.md#development-setup). Prepare the target
project's dependency environment before timing. Building the indexer and
fetching dependencies are separate from indexing.

On Unix, run from the target project with the indexer on `PATH`:

```bash
/usr/bin/time -p scip_ada index --project my_project.gpr --output index.scip --quiet
```

For Alire-managed projects, prefix the command with `alr exec --`.
`--quiet` suppresses progress, not diagnostics.

Record the indexer revision/build profile, toolchain and Libadalang versions,
platform, target revision, GPR environment, selected files, output size, and
warnings. Use the same input and configuration for repeated measurements and
distinguish cold filesystem-cache runs from warm runs.

GPR and source-directory modes are not equivalent benchmark inputs: GPR mode
can resolve runtime and imported sources that directory mode does not supply.
Compare completeness as well as elapsed time.

No measured throughput, memory budget, speedup ratio, or comparison with other
indexers is published. Skipping a target build does not by itself establish
semantic-analysis speed.
