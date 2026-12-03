with Libadalang.Analysis;
with SCIP_Ada.Project;

package SCIP_Ada.LAL.Source_Provider is

   function Create
     (Source_Files : SCIP_Ada.Project.String_Vectors.Vector)
      return Libadalang.Analysis.Unit_Provider_Reference;
   --  Discover UTF-8 compilation units using LAL syntax properties, without
   --  initializing a default GPR provider or discovering a compiler/runtime.
   --  Diagnostic-bearing files and pragma-only files supply no mappings.
   --  Duplicate name/kind pairs warn and retain the first source-vector entry.
   --  Missing units produce error-bearing analysis units, not guessed files.

end SCIP_Ada.LAL.Source_Provider;
