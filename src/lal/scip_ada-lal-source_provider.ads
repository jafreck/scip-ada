with Libadalang.Analysis;
with SCIP_Ada.Project;

package SCIP_Ada.LAL.Source_Provider is

   function Create
     (Source_Files : SCIP_Ada.Project.String_Vectors.Vector)
      return Libadalang.Analysis.Unit_Provider_Reference;
   --  Discover UTF-8 compilation units using only LAL's raw AST fields.
   --  Never initialize a default GPR provider or discover a compiler/runtime.
   --  Discovery performs no name resolution or lexical environment population.
   --  Diagnostic-bearing files and pragma-only files supply no mappings.
   --  Duplicate name/kind pairs warn and retain the first source-vector entry.
   --  Missing units produce error-bearing analysis units, not guessed files.

end SCIP_Ada.LAL.Source_Provider;
