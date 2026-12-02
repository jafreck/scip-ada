--  SCIP_Ada.SCIP.Emitter — SCIP protobuf writer
--
--  Takes a Libadalang Semantic_Model and emits a deterministic SCIP-format
--  index file (index.scip).

with SCIP_Ada.LAL.Types;
with SCIP_Ada.SCIP.Symbols;

package SCIP_Ada.SCIP.Emitter is

   --  Emit a SCIP index from an analyzed Semantic_Model to Output_Path.
   procedure Emit_Index
     (Model       : SCIP_Ada.LAL.Types.Semantic_Model;
      Output_Path : String;
      Pkg_Context : SCIP_Ada.SCIP.Symbols.Symbol_Context);

end SCIP_Ada.SCIP.Emitter;
