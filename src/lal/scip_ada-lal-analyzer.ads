--  SCIP_Ada.LAL.Analyzer — Single-pass Libadalang semantic analyzer
--
--  Analyzes Ada source files directly using Libadalang to extract canonical
--  entities, definitions, cross-references, signatures, documentation
--  comments, symbol kinds, and type/override relationships into a
--  Semantic_Model ready for SCIP emission.

with SCIP_Ada.LAL.Types;
with SCIP_Ada.Project;

package SCIP_Ada.LAL.Analyzer is

   Analysis_Error : exception;
   --  Raised when no source can provide analyzable Ada declarations.

   --  Analyze all Source_Files in a project and return the populated
   --  Semantic_Model.
   --
   --  If Project_Path is non-empty, loads the GPR project via
   --  GNATCOLL.Projects + Libadalang.Project_Provider (with automatic
   --  fallback to an explicit source-file provider if GPR loading fails, e.g.
   --  due to missing external dependencies).  When Project_Path is empty, uses
   --  the same provider over UTF-8 Source_Files, without compiler discovery.
   function Analyze_Project
     (Project_Path : String;
      Source_Files : SCIP_Ada.Project.String_Vectors.Vector;
      Project_Root : String;
      Verbose      : Boolean := False)
      return SCIP_Ada.LAL.Types.Semantic_Model;

end SCIP_Ada.LAL.Analyzer;
