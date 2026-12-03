with AUnit.Assertions;
with Ada.Directories;
with Ada.Strings.Unbounded;
with Langkit_Support.Slocs;
with Langkit_Support.Text;
with Libadalang.Analysis;
with Libadalang.Common;
with SCIP_Ada.LAL.Analyzer;
with SCIP_Ada.LAL.Source_Provider;
with SCIP_Ada.LAL.Types;
with SCIP_Ada.Project;

package body Test_LAL_Analyzer is

   use Ada.Strings.Unbounded;
   use SCIP_Ada.LAL.Types;

   Fixtures : constant String := "tests/fixtures/";

   function Entity_At
     (Model : Semantic_Model;
      Path  : String;
      Line, Column : Positive) return Entity_Info
   is
      Key : constant String := Make_Entity_Key (Path, Line, Column);
   begin
      AUnit.Assertions.Assert
        (Model.Entities.Contains (Key), "missing canonical entity " & Key);
      return Model.Entities.Element (Key);
   end Entity_At;

   procedure Assert_Occurrence
     (Model : Semantic_Model;
      Path  : String;
      Line, Column : Positive;
      Target : Entity_Info;
      Role : Natural := Role_Read_Access)
   is
      Matches : Natural := 0;
   begin
      for Occ of Model.Occurrences loop
         if To_String (Occ.Source_Path) = Path
           and then Occ.Line = Line and then Occ.Column = Column
         then
            Matches := Matches + 1;
            AUnit.Assertions.Assert
              (Occ.Entity_Key = Target.Key and then Occ.Role = Role,
               Make_Entity_Key (Path, Line, Column) &
               ": wrong target/role; got " & To_String (Occ.Entity_Key) &
               Natural'Image (Occ.Role) & ", expected " &
               To_String (Target.Key) & Natural'Image (Role));
         end if;
      end loop;
      AUnit.Assertions.Assert
        (Matches = 1, Make_Entity_Key (Path, Line, Column) &
         ": expected exactly one occurrence, got" & Natural'Image (Matches));
   end Assert_Occurrence;

   function Analyze_Fixture
     (Name : String; Source_Only : Boolean := False) return Semantic_Model
   is
      GPR : constant String :=
        Ada.Directories.Full_Name (Fixtures & Name & "/" & Name & ".gpr");
      Info : constant SCIP_Ada.Project.Project_Info :=
        (if Source_Only then SCIP_Ada.Project.Discover_From_Directory
           (Ada.Directories.Containing_Directory (GPR))
         else SCIP_Ada.Project.Discover_From_GPR (GPR));
   begin
      return SCIP_Ada.LAL.Analyzer.Analyze_Project
        ((if Source_Only then "" else GPR),
         Info.Source_Files, To_String (Info.Project_Root));
   end Analyze_Fixture;

   procedure Test_Analyze_Hello_GPR
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      GPR   : constant String :=
        Ada.Directories.Full_Name (Fixtures & "hello/hello.gpr");
      Info  : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_GPR (GPR);
      Model : constant Semantic_Model :=
        SCIP_Ada.LAL.Analyzer.Analyze_Project
          (Project_Path => GPR,
           Source_Files => Info.Source_Files,
           Project_Root => To_String (Info.Project_Root),
           Verbose      => False);
      Hello_Ent : Entity_Info;
      Has_Ref   : Boolean := False;
   begin
      AUnit.Assertions.Assert
        (Natural (Model.Entities.Length) >= 2,
         "hello: expected >= 2 entities");
      AUnit.Assertions.Assert
        (Natural (Model.Occurrences.Length) >= 4,
         "hello: expected >= 4 occurrences");

      Hello_Ent := Entity_At (Model, "src/hello.adb", 4, 11);
      AUnit.Assertions.Assert
        (Hello_Ent.Kind = Function_Kind,
         "hello: Hello has Function_Kind");
      AUnit.Assertions.Assert
        (To_String (Hello_Ent.Signature) = "procedure Hello",
         "hello: Hello signature is 'procedure Hello'");
      AUnit.Assertions.Assert
        (Length (Hello_Ent.Documentation) > 0,
         "hello: Hello has leading doc comment");

      for Occ of Model.Occurrences loop
         if Occ.Role = Role_Read_Access then
            Has_Ref := True;
            exit;
         end if;
      end loop;
      AUnit.Assertions.Assert
        (Has_Ref, "hello: expected at least one ReadAccess reference");
   end Test_Analyze_Hello_GPR;

   procedure Test_Analyze_Tagged_Types_Relationships
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      GPR   : constant String :=
        Ada.Directories.Full_Name
          (Fixtures & "tagged_types/tagged_types.gpr");
      Info  : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_GPR (GPR);
      Model : constant Semantic_Model :=
        SCIP_Ada.LAL.Analyzer.Analyze_Project
          (Project_Path => GPR,
           Source_Files => Info.Source_Files,
           Project_Root => To_String (Info.Project_Root),
           Verbose      => False);
      Drawable_E : Entity_Info;
      Shape_E    : Entity_Info;
      Circle_E   : Entity_Info;
      Area_E     : Entity_Info;
      DX, DY     : Entity_Info;
   begin
      Drawable_E := Entity_At (Model, "src/shapes.ads", 4, 9);
      AUnit.Assertions.Assert
        (Drawable_E.Kind = Interface_Kind,
         "tagged: Drawable has Interface_Kind");

      Shape_E := Entity_At (Model, "src/shapes.ads", 10, 9);
      AUnit.Assertions.Assert
        (Shape_E.Kind = Class, "tagged: Shape has Class kind");
      AUnit.Assertions.Assert
        (To_String (Shape_E.Display_Name) = "abstract Shape",
         "tagged: Shape has abstract display name");

      Circle_E := Entity_At (Model, "src/shapes.ads", 24, 9);
      AUnit.Assertions.Assert
        (Natural (Circle_E.Relationships.Length) = 2,
         "Circle: exactly parent and interface relationships");
      for Rel of Circle_E.Relationships loop
         AUnit.Assertions.Assert
           (((Rel.Kind = Extends and then Rel.Target_Key = Shape_E.Key)
             or else
             (Rel.Kind = Implements and then Rel.Target_Key = Drawable_E.Key))
            and then Rel.Is_Type_Definition
            and then not Rel.Is_Implementation,
            "Circle: exact relationship target and flags");
      end loop;
      Area_E := Entity_At (Model, "src/shapes.ads", 28, 24);
      AUnit.Assertions.Assert
        (Natural (Area_E.Relationships.Length) = 1
         and then Area_E.Relationships (1).Target_Key =
           Entity_At (Model, "src/shapes.ads", 16, 13).Key
         and then Area_E.Relationships (1).Kind = Overrides
         and then Area_E.Relationships (1).Is_Implementation
         and then not Area_E.Relationships (1).Is_Type_Definition,
         "Circle.Area: exact override target and flags");
      Assert_Occurrence
        (Model, "src/shapes.adb", 10, 24, Area_E, Role_Definition);
      DX := Entity_At (Model, "src/shapes.ads", 18, 38);
      DY := Entity_At (Model, "src/shapes.ads", 18, 42);
      AUnit.Assertions.Assert (DX.Key /= DY.Key, "DX and DY are distinct");
      Assert_Occurrence (Model, "src/shapes.adb", 6, 20, DX);
      Assert_Occurrence (Model, "src/shapes.adb", 7, 20, DY);
   end Test_Analyze_Tagged_Types_Relationships;

   procedure Test_Analyze_Overloads_Distinct_Symbols
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      GPR   : constant String :=
        Ada.Directories.Full_Name (Fixtures & "overloads/overloads.gpr");
      Info  : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_GPR (GPR);
      Model : constant Semantic_Model :=
        SCIP_Ada.LAL.Analyzer.Analyze_Project
          (Project_Path => GPR,
           Source_Files => Info.Source_Files,
           Project_Root => To_String (Info.Project_Root),
           Verbose      => False);
      To_String_Count : Natural := 0;
      Saw_Ovr_0       : Boolean := False;
      Saw_Ovr_1       : Boolean := False;
      Saw_Ovr_2       : Boolean := False;
      Spec_Path       : constant String := "src/converters.ads";
      Main_Path       : constant String := "src/overloads_main.adb";
   begin
      for C in Model.Entities.Iterate loop
         declare
            Ent : constant Entity_Info := Entity_Maps.Element (C);
         begin
            if not Ent.Is_External
              and then To_String (Ent.Name) = "To_String"
              and then not Ent.Segments.Is_Empty
            then
               To_String_Count := To_String_Count + 1;
               case Ent.Segments.Last_Element.Overload is
                  when 0 => Saw_Ovr_0 := True;
                  when 1 => Saw_Ovr_1 := True;
                  when 2 => Saw_Ovr_2 := True;
                  when others => null;
               end case;
            end if;
         end;
      end loop;

      AUnit.Assertions.Assert
        (To_String_Count = 3,
         "overloads: expected 3 To_String entities, got" &
         Natural'Image (To_String_Count));
      AUnit.Assertions.Assert
        (Saw_Ovr_0 and then Saw_Ovr_1 and then Saw_Ovr_2,
         "overloads: expected overload indices 0, 1, 2");
      for I in 0 .. 2 loop
         Assert_Occurrence
           (Model, Main_Path, 5 + I, 15,
            Entity_At (Model, Spec_Path, 11 + 2 * I, 14));
         Assert_Occurrence
           (Model, Main_Path, 10 + I, 42,
            Entity_At (Model, Spec_Path, 4 + 2 * I, 13));
         Assert_Occurrence
           (Model, "src/converters.adb", 4 + 5 * I, 13,
            Entity_At (Model, Spec_Path, 4 + 2 * I, 13),
            Role_Definition);
      end loop;
   end Test_Analyze_Overloads_Distinct_Symbols;

   procedure Test_Analyze_Generics_Instantiation
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      GPR   : constant String :=
        Ada.Directories.Full_Name (Fixtures & "generics/generics.gpr");
      Info  : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_GPR (GPR);
      Model : constant Semantic_Model :=
        SCIP_Ada.LAL.Analyzer.Analyze_Project
          (Project_Path => GPR,
           Source_Files => Info.Source_Files,
           Project_Root => To_String (Info.Project_Root),
           Verbose      => False);
      Elem_Ent  : Entity_Info;
      Push_Ent  : Entity_Info;
      Stack_Ent : Entity_Info;
   begin
      Elem_Ent := Entity_At (Model, "src/generic_stack.ads", 2, 9);
      AUnit.Assertions.Assert
        (Elem_Ent.Kind = TypeParameter,
         "generics: Element_Type has TypeParameter kind");

      Push_Ent := Entity_At (Model, "src/generic_stack.ads", 7, 14);
      Assert_Occurrence (Model, "src/generics_main.adb", 16, 14, Push_Ent);
      Assert_Occurrence (Model, "src/generics_main.adb", 17, 14, Push_Ent);
      Assert_Occurrence (Model, "src/generics_main.adb", 19, 15, Push_Ent);
      Assert_Occurrence
        (Model, "src/generic_stack.adb", 2, 14, Push_Ent, Role_Definition);
      Stack_Ent := Entity_At (Model, "src/generic_stack.ads", 5, 9);
      Assert_Occurrence
        (Model, "src/generic_stack.ads", 15, 9, Stack_Ent, Role_Definition);
      Assert_Occurrence (Model, "src/generics_main.adb", 13, 18, Stack_Ent);
      Assert_Occurrence (Model, "src/generics_main.adb", 14, 19, Stack_Ent);
   end Test_Analyze_Generics_Instantiation;

   procedure Test_Analyze_Source_Dir_Without_GPR
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Dir   : constant String :=
        Ada.Directories.Full_Name (Fixtures & "multi_unit/src");
      Info  : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_Directory (Dir);
      Model : constant Semantic_Model :=
        SCIP_Ada.LAL.Analyzer.Analyze_Project
          (Project_Path => "",
           Source_Files => Info.Source_Files,
           Project_Root => To_String (Info.Project_Root),
           Verbose      => False);
      Add_Ent  : Entity_Info;
   begin
      Add_Ent := Entity_At (Model, "utils.ads", 2, 13);
      Assert_Occurrence (Model, "multi_main.adb", 6, 37, Add_Ent);
   end Test_Analyze_Source_Dir_Without_GPR;

   function Referenced_Name
     (Unit : Libadalang.Analysis.Analysis_Unit;
      Line, Column : Positive)
      return Libadalang.Analysis.Defining_Name
   is
      use Langkit_Support.Slocs;
      use Libadalang.Analysis;
      Result : constant Defining_Name := Unit.Root.Lookup
        ((Line_Number (Line), Column_Number (Column)))
        .As_Name.P_Referenced_Defining_Name;
   begin
      AUnit.Assertions.Assert
        (not Result.Is_Null, "source provider: unresolved test reference at " &
         Unit.Get_Filename & Positive'Image (Line) & ":" &
         Positive'Image (Column));
      return Result;
   end Referenced_Name;

   procedure Test_Source_Provider_Multi_Unit
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      use Langkit_Support.Slocs;
      use Libadalang.Analysis;
      use Libadalang.Common;
      Dir : constant String :=
        Ada.Directories.Full_Name (Fixtures & "source_provider/src");
      Info : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_Directory (Dir);
      Provider : Unit_Provider_Reference :=
        SCIP_Ada.LAL.Source_Provider.Create (Info.Source_Files);
      Context : constant Analysis_Context := Create_Context
        (Charset => "utf-8", Unit_Provider => Provider, Tab_Stop => 1);
      Library_Path : constant String :=
        SCIP_Ada.Project.Normalize_Path (Dir & "/library.adb");

      procedure Assert_Target
        (Name : Defining_Name; Line, Column : Positive)
      is
      begin
         AUnit.Assertions.Assert
           (SCIP_Ada.Project.Normalize_Path (Name.Unit.Get_Filename) =
              Library_Path
            and then Name.Sloc_Range.Start_Line = Line_Number (Line)
            and then Name.Sloc_Range.Start_Column = Column_Number (Column),
            "source provider: reference chose the wrong unit or PLE root");
      end Assert_Target;
   begin
      --  The context must retain the completed map after the caller drops it.
      Provider := No_Unit_Provider_Reference;
      declare
         Main : constant Analysis_Unit :=
           Context.Get_From_Provider ("CHECK_MAPPING", Unit_Body);
         Read_Value : constant Defining_Name :=
           Referenced_Name (Main, 5, 35);
         Adjust : constant Defining_Name :=
           Referenced_Name (Main, 7, 19);
         Child : constant Defining_Name :=
           Referenced_Name (Main, 5, 29);
         Child_Body : constant Package_Body :=
           Child.P_Basic_Decl.As_Base_Package_Decl.P_Body_Part;
         Adjust_Body : constant Body_Node :=
           Adjust.P_Basic_Decl.P_Body_Part_For_Decl;
         Integer_Name : constant Defining_Name :=
           Referenced_Name (Main, 5, 13);
      begin
         AUnit.Assertions.Assert
           (not Main.Has_Diagnostics, "source provider: driver parse failed");
         Assert_Target (Read_Value, 9, 13);
         Assert_Target (Adjust, 3, 13);
         Assert_Target (Referenced_Name (Main, 8, 8), 22, 4);
         AUnit.Assertions.Assert
           (not Child_Body.Is_Null
            and then SCIP_Ada.Project.Normalize_Path
              (Child_Body.Unit.Get_Filename) = Library_Path
            and then Child_Body.Sloc_Range.Start_Line = 11,
            "source provider: child specification/body mapping failed");
         AUnit.Assertions.Assert
           (not Adjust_Body.Is_Null
            and then SCIP_Ada.Project.Normalize_Path
              (Adjust_Body.Unit.Get_Filename) = Library_Path
            and then Adjust_Body.Sloc_Range.Start_Line = 15,
            "source provider: separate body mapping failed");
         Assert_Target
           (Referenced_Name (Adjust_Body.Unit, 17, 11), 15, 18);
         AUnit.Assertions.Assert
           (Integer_Name.P_Fully_Qualified_Name = "Standard.Integer",
            "source provider: built-in Standard.Integer did not resolve");
      end;
      declare
         Model : constant Semantic_Model :=
           SCIP_Ada.LAL.Analyzer.Analyze_Project
             ("", Info.Source_Files, Dir);
         Read_Value : constant Entity_Info :=
           Entity_At (Model, "library.adb", 9, 13);
         Adjust : constant Entity_Info :=
           Entity_At (Model, "library.adb", 3, 13);
      begin
         Assert_Occurrence (Model, "driver.adb", 5, 35, Read_Value);
         Assert_Occurrence (Model, "driver.adb", 7, 19, Adjust);
         Assert_Occurrence
           (Model, "library.adb", 12, 13, Read_Value, Role_Definition);
         Assert_Occurrence
           (Model, "library.adb", 6, 13, Adjust, Role_Definition);
         Assert_Occurrence
           (Model, "library.adb", 15, 10, Adjust, Role_Definition);
      end;
   end Test_Source_Provider_Multi_Unit;

   procedure Test_Source_Provider_Recovery
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      use Langkit_Support.Slocs;
      use Langkit_Support.Text;
      use Libadalang.Analysis;
      use Libadalang.Common;
      Dir : constant String :=
        Ada.Directories.Full_Name (Fixtures & "source_provider/recovery");
      Files : SCIP_Ada.Project.String_Vectors.Vector;
   begin
      Files.Append (To_Unbounded_String (Dir & "/first.ads"));
      Files.Append (To_Unbounded_String (Dir & "/second.ads"));
      Files.Append (To_Unbounded_String (Dir & "/broken.ads"));
      Files.Append (To_Unbounded_String (Dir & "/pragmas.ads"));
      Files.Append (To_Unbounded_String (Dir & "/no_body.adb"));
      Files.Append (To_Unbounded_String (Dir & "/absent.ads"));
      declare
         Context : constant Analysis_Context := Create_Context
           (Charset => "utf-8",
            Unit_Provider => SCIP_Ada.LAL.Source_Provider.Create (Files));
         Main : constant Analysis_Unit := Context.Get_From_Buffer
           ("recovery.adb", Buffer =>
              "with DUPLICATE; procedure Recovery is " &
              "X : Integer := Duplicate.Selected; begin null; end Recovery;");
         Selected : constant Defining_Name :=
           Referenced_Name (Main, 1, 64);

         procedure Assert_Missing
           (Name : Text_Type; Kind : Analysis_Unit_Kind := Unit_Specification)
         is
            Missing : constant Analysis_Unit :=
              Context.Get_From_Provider (Name, Kind);
         begin
            AUnit.Assertions.Assert
              (Missing.Has_Diagnostics and then Missing.Root.Is_Null,
               "source provider: missing/broken unit gained a target");
         end Assert_Missing;
      begin
         AUnit.Assertions.Assert
           (SCIP_Ada.Project.Normalize_Path (Selected.Unit.Get_Filename) =
              SCIP_Ada.Project.Normalize_Path (Dir & "/first.ads")
            and then Selected.Sloc_Range.Start_Line = 2,
            "source provider: duplicate selection is not first-wins");
         Assert_Missing ("Broken");
         Assert_Missing ("Absent");
         Assert_Missing ("Unknown");
         Assert_Missing ("Duplicate", Unit_Body);
      end;
   end Test_Source_Provider_Recovery;

   procedure Test_Source_Provider_Syntax_Only
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      use Langkit_Support.Slocs;
      use Langkit_Support.Text;
      use Libadalang.Analysis;
      use Libadalang.Common;
      Dir : constant String :=
        Ada.Directories.Full_Name (Fixtures & "source_provider/discovery");
      Files : SCIP_Ada.Project.String_Vectors.Vector;

      procedure Assert_Location
        (Provider : Unit_Provider_Reference;
         Name : Text_Type;
         Kind : Analysis_Unit_Kind;
         File : String;
         Index : Positive)
      is
         Filename : Unbounded_String;
         PLE_Root : Natural := 0;
      begin
         Provider.Get.Get_Unit_Location (Name, Kind, Filename, PLE_Root);
         AUnit.Assertions.Assert
           (SCIP_Ada.Project.Normalize_Path (To_String (Filename)) =
              SCIP_Ada.Project.Normalize_Path (Dir & "/" & File)
            and then PLE_Root = Index,
            "syntax-only discovery lost a body or its PLE root");
      end Assert_Location;

      procedure Assert_Target
        (Name : Defining_Name; Line, Column : Positive;
         File : String := "specs.ads")
      is
      begin
         AUnit.Assertions.Assert
           (SCIP_Ada.Project.Normalize_Path (Name.Unit.Get_Filename) =
              SCIP_Ada.Project.Normalize_Path (Dir & "/" & File)
            and then Name.Sloc_Range.Start_Line = Line_Number (Line)
            and then Name.Sloc_Range.Start_Column = Column_Number (Column),
            "completed provider chose the wrong declaration");
      end Assert_Target;
   begin
      Files.Append (To_Unbounded_String (Dir & "/bodies.adb"));
      Files.Append (To_Unbounded_String (Dir & "/orphan.adb"));
      Files.Append (To_Unbounded_String (Dir & "/forms.adb"));
      Files.Append (To_Unbounded_String (Dir & "/subunits.adb"));
      declare
         Provider : constant Unit_Provider_Reference :=
           SCIP_Ada.LAL.Source_Provider.Create (Files);
      begin
         --  Neither body's task/protected types can resolve from these files.
         Assert_Location
           (Provider, "DEFERRED", Unit_Body, "bodies.adb", 2);
         Assert_Location
           (Provider, "UNRESOLVED", Unit_Body, "orphan.adb", 1);
         Assert_Location
           (Provider, "Roots.Box", Unit_Specification, "forms.adb", 2);
         Assert_Location
           (Provider, "Roots.Apply", Unit_Specification, "forms.adb", 3);
         Assert_Location
           (Provider, "Instance", Unit_Specification, "forms.adb", 4);
         Assert_Location
           (Provider, "Apply", Unit_Specification, "forms.adb", 5);
         Assert_Location
           (Provider, "Alias", Unit_Specification, "forms.adb", 6);
         Assert_Location
           (Provider, "Box_Alias", Unit_Specification, "forms.adb", 7);
         Assert_Location
           (Provider, "Apply_Alias", Unit_Specification, "forms.adb", 8);
         Assert_Location
           (Provider, "Run", Unit_Specification, "forms.adb", 9);
         Assert_Location
           (Provider, "Run", Unit_Body, "forms.adb", 10);
         Assert_Location
           (Provider, "Shortcut", Unit_Body, "forms.adb", 11);
         Assert_Location
           (Provider, "Nothing", Unit_Body, "forms.adb", 12);
         Assert_Location
           (Provider, "Value", Unit_Body, "forms.adb", 13);
         Assert_Location
           (Provider, "Roots.Nested.Worker", Unit_Body, "subunits.adb", 1);
         Assert_Location
           (Provider, "Roots.Nested.Gate", Unit_Body, "subunits.adb", 2);
         Assert_Location
           (Provider, "Roots.Nested.Inner", Unit_Body, "subunits.adb", 3);
      end;
      Files.Append (To_Unbounded_String (Dir & "/specs.ads"));
      declare
         Provider : constant Unit_Provider_Reference :=
           SCIP_Ada.LAL.Source_Provider.Create (Files);
         Context : constant Analysis_Context := Create_Context
           (Charset => "utf-8", Unit_Provider => Provider, Tab_Stop => 1);
         Client : constant Analysis_Unit := Context.Get_From_Buffer
           ("client.adb", Buffer =>
              "with Deferred; procedure Client is " &
              "W : Deferred.Worker; begin W.Start; Deferred.Gate.Open; " &
              "end Client;");
         Body_Unit : constant Analysis_Unit :=
           Context.Get_From_Provider ("Deferred", Unit_Body);
         Forms_Client : constant Analysis_Unit := Context.Get_From_Buffer
           ("forms_client.adb", Buffer =>
              "with Alias; with Box_Alias; procedure Forms_Client is " &
              "package Box is new Box_Alias (Integer); " &
              "X : Integer := Alias.Value; begin X := Box.Value; " &
              "end Forms_Client;");
      begin
         Assert_Location
           (Provider, "Deferred", Unit_Body, "bodies.adb", 2);
         Assert_Location
           (Provider, "Deferred", Unit_Specification, "specs.ads", 1);
         Assert_Target
           (Body_Unit.Root.Lookup ((5, 14)).Parent
              .As_Defining_Name.P_Canonical_Part, 3, 13);
         Assert_Target (Referenced_Name (Body_Unit, 10, 10), 8, 7);
         Assert_Target (Referenced_Name (Client, 1, 49), 2, 14);
         Assert_Target (Referenced_Name (Client, 1, 65), 3, 13);
         Assert_Target (Referenced_Name (Client, 1, 86), 6, 17);
         Assert_Target
           (Referenced_Name (Forms_Client, 1, 116), 6, 4, "forms.adb");
         Assert_Target
           (Referenced_Name (Forms_Client, 1, 138), 6, 4, "forms.adb");
      end;
   end Test_Source_Provider_Syntax_Only;

   procedure Check_Advanced_Constructs (Source_Only : Boolean) is
      Model : constant Semantic_Model :=
        Analyze_Fixture ("semantics", Source_Only);
      Spec : constant String := "src/semantics.ads";
      Main : constant String := "src/semantic_main.adb";
      Plus : constant Entity_Info := Entity_At (Model, Spec, 3, 13);
      Minus : constant Entity_Info := Entity_At (Model, Spec, 4, 13);
      Step : constant Entity_Info := Entity_At (Model, Spec, 5, 14);
      Alias_Step : constant Entity_Info := Entity_At (Model, Spec, 7, 14);
      Separate_Step : constant Entity_Info :=
        Entity_At (Model, Spec, 20, 14);
      Start : constant Entity_Info := Entity_At (Model, Spec, 13, 13);
      Open : constant Entity_Info := Entity_At (Model, Spec, 16, 13);
   begin
      Assert_Occurrence (Model, Main, 23, 11, Plus);
      Assert_Occurrence (Model, Main, 24, 9, Minus);
      Assert_Occurrence (Model, Main, 25, 9, Plus);
      Assert_Occurrence (Model, Spec, 7, 58, Step);
      Assert_Occurrence (Model, Main, 21, 4, Alias_Step);
      Assert_Occurrence (Model, Main, 22, 4, Separate_Step);
      Assert_Occurrence
        (Model, "src/semantics.adb", 24, 14,
         Separate_Step, Role_Definition);
      Assert_Occurrence
        (Model, "src/semantics-separate_step.adb", 2, 11,
         Separate_Step, Role_Definition);
      Assert_Occurrence (Model, Main, 27, 6, Start);
      Assert_Occurrence
        (Model, "src/semantics.adb", 16, 14, Start, Role_Definition);
      Assert_Occurrence (Model, Main, 28, 6, Open);
      Assert_Occurrence
        (Model, "src/semantics.adb", 19, 13, Open, Role_Definition);
   end Check_Advanced_Constructs;

   procedure Test_Advanced_Constructs (T : in out SCIP_Ada.Tests.Fixture) is
      pragma Unreferenced (T);
   begin
      Check_Advanced_Constructs (Source_Only => False);
      Check_Advanced_Constructs (Source_Only => True);
   end Test_Advanced_Constructs;

   procedure Test_Exact_Roles (T : in out SCIP_Ada.Tests.Fixture) is
      pragma Unreferenced (T);
      Model : constant Semantic_Model := Analyze_Fixture ("semantics");
      Main : constant String := "src/semantic_main.adb";
      Spec : constant String := "src/semantics.ads";
      A : constant Entity_Info := Entity_At (Model, Main, 3, 4);
      B : constant Entity_Info := Entity_At (Model, Main, 3, 7);
      R : constant Entity_Info := Entity_At (Model, Main, 4, 4);
      Items : constant Entity_Info := Entity_At (Model, Main, 5, 4);
      Index : constant Entity_Info := Entity_At (Model, Main, 6, 4);
   begin
      AUnit.Assertions.Assert (A.Key /= B.Key, "A and B remain distinct");
      Assert_Occurrence
        (Model, Main, 1, 6, Entity_At (Model, Spec, 1, 9), Role_Import);
      Assert_Occurrence
        (Model, Main, 1, 21, Entity_At (Model, Spec, 1, 9));
      Assert_Occurrence (Model, Main, 3, 4, A, Role_Definition);
      Assert_Occurrence (Model, Main, 3, 7, B, Role_Definition);
      Assert_Occurrence (Model, Main, 16, 4, A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 16, 9, B);
      Assert_Occurrence (Model, Main, 17, 4, R, Role_Write_Access);
      Assert_Occurrence
        (Model, Main, 17, 6, Entity_At (Model, Spec, 9, 7),
         Role_Write_Access);
      Assert_Occurrence (Model, Main, 17, 15, A);
      Assert_Occurrence (Model, Main, 18, 4, Items, Role_Write_Access);
      Assert_Occurrence (Model, Main, 18, 11, Index);
      Assert_Occurrence (Model, Main, 18, 21, B);
      Assert_Occurrence
        (Model, Main, 19, 4, Entity_At (Model, Spec, 6, 14));
      Assert_Occurrence (Model, Main, 19, 11, A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 20, 10, B, Role_Write_Access);
      Assert_Occurrence (Model, Main, 21, 16, A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 42, 20, A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 43, 19, Items, Role_Write_Access);
      Assert_Occurrence (Model, Main, 43, 26, Index);
   end Test_Exact_Roles;

   procedure Test_Local_Shadowing (T : in out SCIP_Ada.Tests.Fixture) is
      pragma Unreferenced (T);
      Model : constant Semantic_Model := Analyze_Fixture ("semantics");
      Main : constant String := "src/semantic_main.adb";
      Outer_A : constant Entity_Info := Entity_At (Model, Main, 3, 4);
      Nested_A : constant Entity_Info := Entity_At (Model, Main, 11, 7);
      First_A : constant Entity_Info := Entity_At (Model, Main, 30, 7);
      Second_A : constant Entity_Info := Entity_At (Model, Main, 35, 7);
      Loop_A : constant Entity_Info := Entity_At (Model, Main, 39, 8);
      Other_A : constant Entity_Info :=
        Entity_At (Model, "src/secondary.adb", 2, 4);
   begin
      Assert_Occurrence (Model, Main, 13, 7, Nested_A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 13, 12, Nested_A);
      Assert_Occurrence (Model, Main, 16, 4, Outer_A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 32, 7, First_A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 32, 12, First_A);
      Assert_Occurrence (Model, Main, 37, 7, Second_A, Role_Write_Access);
      Assert_Occurrence (Model, Main, 37, 12, Second_A);
      Assert_Occurrence (Model, Main, 40, 12, Loop_A);
      Assert_Occurrence
        (Model, "src/secondary.adb", 4, 9, Other_A);
      for Occ of Model.Occurrences loop
         declare
            Ent : constant Entity_Info :=
              Model.Entities.Element (To_String (Occ.Entity_Key));
            Has_Definition : Boolean := False;
         begin
            if Ent.Is_Local then
               AUnit.Assertions.Assert
                 (Ent.Source_Path = Occ.Source_Path,
                  "local entity leaked across documents");
               for Def of Model.Occurrences loop
                  if Def.Entity_Key = Ent.Key
                    and then Def.Source_Path = Occ.Source_Path
                    and then Def.Role = Role_Definition
                  then
                     Has_Definition := True;
                  end if;
               end loop;
               AUnit.Assertions.Assert
                 (Has_Definition, "local reference lacks same-document def");
            end if;
         end;
      end loop;
   end Test_Local_Shadowing;

   procedure Check_Callback_And_Private_Overload (Source_Only : Boolean)
   is
      Model : constant Semantic_Model :=
        Analyze_Fixture ("semantics", Source_Only);
      Spec : constant String := "src/callback_cases.ads";
      Body_Path : constant String := "src/callback_cases.adb";
      Public_Find : constant Entity_Info := Entity_At (Model, Spec, 4, 13);
      Private_Find : constant Entity_Info :=
        Entity_At (Model, Body_Path, 2, 13);
      Spec_E : constant Entity_Info := Entity_At (Model, Spec, 5, 64);
      Body_E : constant Entity_Info := Entity_At (Model, Body_Path, 6, 64);
   begin
      AUnit.Assertions.Assert
        (Public_Find.Segments.Last_Element.Overload = 0
         and then Private_Find.Segments.Last_Element.Overload = 1,
         "generic body-only overload must follow public declarations");
      Assert_Occurrence
        (Model, Body_Path, 3, 13, Private_Find, Role_Definition);
      Assert_Occurrence
        (Model, Body_Path, 5, 13, Public_Find, Role_Definition);
      Assert_Occurrence (Model, Body_Path, 8, 10, Public_Find);
      AUnit.Assertions.Assert
        (Spec_E.Is_Local and then Body_E.Is_Local
         and then Spec_E.Key /= Body_E.Key,
         "anonymous callback profile parameters are document-local");
      Assert_Occurrence (Model, Body_Path, 9, 24, Body_E);
   end Check_Callback_And_Private_Overload;

   procedure Test_Callback_And_Private_Overload
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      Check_Callback_And_Private_Overload (Source_Only => False);
      Check_Callback_And_Private_Overload (Source_Only => True);
   end Test_Callback_And_Private_Overload;

end Test_LAL_Analyzer;
