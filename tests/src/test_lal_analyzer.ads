--  Test suite for SCIP_Ada.LAL.Analyzer

with SCIP_Ada.Tests;

package Test_LAL_Analyzer is
   procedure Test_Analyze_Hello_GPR
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Analyze_Tagged_Types_Relationships
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Analyze_Overloads_Distinct_Symbols
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Analyze_Generics_Instantiation
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Analyze_Source_Dir_Without_GPR
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Source_Provider_Multi_Unit
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Source_Provider_Recovery
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Source_Provider_Syntax_Only
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Advanced_Constructs
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Exact_Roles
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Local_Shadowing
     (T : in out SCIP_Ada.Tests.Fixture);
   procedure Test_Callback_And_Private_Overload
     (T : in out SCIP_Ada.Tests.Fixture);
end Test_LAL_Analyzer;
