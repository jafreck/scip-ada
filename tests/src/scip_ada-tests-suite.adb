with AUnit.Test_Caller;
with Test_LAL_Analyzer;
with Test_Project;
with Test_SCIP_Emitter;
with Test_SCIP_Symbols;

package body SCIP_Ada.Tests.Suite is

   package Caller is new AUnit.Test_Caller (SCIP_Ada.Tests.Fixture);

   function Suite return Access_Test_Suite is
      Result : constant Access_Test_Suite := AUnit.Test_Suites.New_Suite;
   begin
      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Creates Output",
            Test_SCIP_Emitter.Test_Emit_Creates_Non_Empty_File'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Metadata Tag",
            Test_SCIP_Emitter.Test_Output_Starts_With_Metadata_Tag'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Tool Name",
            Test_SCIP_Emitter.Test_Output_Contains_Tool_Name'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Relative Path",
            Test_SCIP_Emitter.Test_Output_Contains_Relative_Path'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Entity Name",
            Test_SCIP_Emitter.Test_Output_Contains_Entity_Name'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Signature Documentation",
            Test_SCIP_Emitter
              .Test_Output_Uses_Signature_Documentation'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Empty Model",
            Test_SCIP_Emitter.Test_Emit_Empty_Model_Creates_Output'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Deterministic and Deduplicated",
            Test_SCIP_Emitter.Test_Deterministic_Output'Access));
      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Analyzed Source Order",
            Test_SCIP_Emitter.Test_Analyzed_Source_Order'Access));
      Result.Add_Test
        (Caller.Create
           ("SCIP Emitter Rejects Invalid References",
            Test_SCIP_Emitter.Test_Invalid_References_Rejected'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Symbols Core Kinds",
            Test_SCIP_Symbols.Test_Core_Symbol_Kinds'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Symbols Typed Segments",
            Test_SCIP_Symbols.Test_Typed_Segments'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Symbols Descriptor Helpers",
            Test_SCIP_Symbols.Test_Descriptor_Helpers'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Symbols Kind Values",
            Test_SCIP_Symbols.Test_Kind_Values'Access));

      Result.Add_Test
        (Caller.Create
           ("SCIP Symbols Name Escaping",
            Test_SCIP_Symbols.Test_Name_Escaping'Access));

      Result.Add_Test
        (Caller.Create
           ("Project Discover GPR",
            Test_Project.Test_Discover_GPR'Access));

      Result.Add_Test
        (Caller.Create
           ("Project Discover Directory",
            Test_Project.Test_Discover_Directory'Access));

      Result.Add_Test
        (Caller.Create
           ("Project Relative Path",
            Test_Project.Test_Project_Relative_Path'Access));

      Result.Add_Test
        (Caller.Create
           ("Project Default Source Dirs",
            Test_Project.Test_Default_Source_Dirs'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Hello GPR",
            Test_LAL_Analyzer.Test_Analyze_Hello_GPR'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Tagged Types Relationships",
            Test_LAL_Analyzer
              .Test_Analyze_Tagged_Types_Relationships'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Overloads Distinct Symbols",
            Test_LAL_Analyzer
              .Test_Analyze_Overloads_Distinct_Symbols'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Generics Instantiation",
            Test_LAL_Analyzer.Test_Analyze_Generics_Instantiation'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Source Dir Without GPR",
            Test_LAL_Analyzer.Test_Analyze_Source_Dir_Without_GPR'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Source Provider Multi-Unit Unicode and Separate Units",
            Test_LAL_Analyzer.Test_Source_Provider_Multi_Unit'Access));
      Result.Add_Test
        (Caller.Create
           ("LAL Source Provider Duplicates and Recovery",
            Test_LAL_Analyzer.Test_Source_Provider_Recovery'Access));
      Result.Add_Test
        (Caller.Create
           ("LAL Source Provider Syntax-Only Body Discovery",
            Test_LAL_Analyzer.Test_Source_Provider_Syntax_Only'Access));

      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Advanced Constructs",
            Test_LAL_Analyzer.Test_Advanced_Constructs'Access));
      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Exact Roles",
            Test_LAL_Analyzer.Test_Exact_Roles'Access));
      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Local Shadowing",
            Test_LAL_Analyzer.Test_Local_Shadowing'Access));
      Result.Add_Test
        (Caller.Create
           ("LAL Analyzer Generic Callback and Private Overload",
            Test_LAL_Analyzer.Test_Callback_And_Private_Overload'Access));

      return Result;
   end Suite;

end SCIP_Ada.Tests.Suite;