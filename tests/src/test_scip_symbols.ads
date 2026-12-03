--  Test suite for SCIP_Ada.SCIP.Symbols
--  Covers LAL symbol kinds, typed scope segments, qualified names,
--  descriptor formatting, local symbols, overloads, and escaping.

with SCIP_Ada.Tests;

package Test_SCIP_Symbols is
   procedure Test_Core_Symbol_Kinds
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Typed_Segments
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Descriptor_Helpers
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Kind_Values
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Name_Escaping
     (T : in out SCIP_Ada.Tests.Fixture);
end Test_SCIP_Symbols;
