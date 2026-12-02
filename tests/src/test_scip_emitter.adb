with AUnit.Assertions;
with Ada.Directories;
with Ada.Streams;
with Ada.Streams.Stream_IO;
with Ada.Strings.Unbounded;
with SCIP_Ada.LAL.Analyzer;
with SCIP_Ada.LAL.Types;
with SCIP_Ada.Project;
with SCIP_Ada.SCIP.Emitter;
with SCIP_Ada.SCIP.Symbols;

package body Test_SCIP_Emitter is

   use Ada.Streams;
   use Ada.Strings.Unbounded;
   use SCIP_Ada.LAL.Types;

   Output_File : constant String := "test_output.scip";

   function Make_Test_Model
     (With_Sig_And_Doc : Boolean := False) return Semantic_Model
   is
      Model : Semantic_Model;
      Key   : constant String := Make_Entity_Key ("src/hello.adb", 3, 11);
      Ent   : Entity_Info;
   begin
      Model.Project_Root := To_Unbounded_String ("file:///test/project");
      Model.Source_Files.Append (To_Unbounded_String ("src/hello.adb"));

      Ent.Key         := To_Unbounded_String (Key);
      Ent.Name        := To_Unbounded_String ("Hello");
      Ent.Source_Path := To_Unbounded_String ("src/hello.adb");
      Ent.Line        := 3;
      Ent.Column      := 11;
      Ent.Kind        := Function_Kind;
      Ent.Segments.Append
        ((Name     => To_Unbounded_String ("Hello"),
          Kind     => Method_Segment,
          Overload => 0));
      if With_Sig_And_Doc then
         Ent.Signature     := To_Unbounded_String ("procedure Hello");
         Ent.Documentation := To_Unbounded_String ("Test docs");
      end if;
      Model.Entities.Insert (Key, Ent);

      Model.Occurrences.Append
        ((Source_Path => To_Unbounded_String ("src/hello.adb"),
          Line        => 3,
          Column      => 11,
          Name_Length => 5,
          Role        => Role_Definition,
          Entity_Key  => To_Unbounded_String (Key)));
      Model.Occurrences.Append
        ((Source_Path => To_Unbounded_String ("src/hello.adb"),
          Line        => 10,
          Column      => 5,
          Name_Length => 5,
          Role        => Role_Read_Access,
          Entity_Key  => To_Unbounded_String (Key)));

      return Model;
   end Make_Test_Model;

   function Read_Output return Ada.Streams.Stream_Element_Array is
      Size : constant Natural :=
        Natural (Ada.Directories.Size (Output_File));
      F    : Ada.Streams.Stream_IO.File_Type;
      Data : Ada.Streams.Stream_Element_Array
        (1 .. Ada.Streams.Stream_Element_Offset (Size));
      Last : Ada.Streams.Stream_Element_Offset;
   begin
      Ada.Streams.Stream_IO.Open
        (F, Ada.Streams.Stream_IO.In_File, Output_File);
      Ada.Streams.Stream_IO.Read (F, Data, Last);
      Ada.Streams.Stream_IO.Close (F);
      return Data (1 .. Last);
   end Read_Output;

   function To_Bytes
     (Target : String) return Ada.Streams.Stream_Element_Array
   is
   begin
      if Target'Length = 0 then
         return (1 .. 0 => 0);
      end if;

      declare
         Result : Ada.Streams.Stream_Element_Array
           (1 .. Ada.Streams.Stream_Element_Offset (Target'Length));
      begin
         for I in Target'Range loop
            Result
              (Ada.Streams.Stream_Element_Offset
                 (I - Target'First + 1)) :=
              Ada.Streams.Stream_Element (Character'Pos (Target (I)));
         end loop;
         return Result;
      end;
   end To_Bytes;

   function Contains_Bytes
     (Data   : Ada.Streams.Stream_Element_Array;
      Target : Ada.Streams.Stream_Element_Array) return Boolean
   is
      Target_Length : constant Ada.Streams.Stream_Element_Offset :=
        Ada.Streams.Stream_Element_Offset (Target'Length);
   begin
      if Target'Length = 0 then
         return True;
      end if;
      if Data'Length < Target'Length then
         return False;
      end if;
      for I in Data'First .. Data'Last - Target_Length + 1 loop
         declare
            Match : Boolean := True;
         begin
            for J in Ada.Streams.Stream_Element_Offset range
              0 .. Target_Length - 1
            loop
               if Data (I + J) /= Target (Target'First + J) then
                  Match := False;
                  exit;
               end if;
            end loop;
            if Match then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Contains_Bytes;

   function Contains_Bytes
     (Data   : Ada.Streams.Stream_Element_Array;
      Target : String) return Boolean
   is
   begin
      return Contains_Bytes (Data, To_Bytes (Target));
   end Contains_Bytes;

   procedure Write_Test_Output (With_Sig_And_Doc : Boolean := False) is
      Model : constant Semantic_Model := Make_Test_Model (With_Sig_And_Doc);
      Ctx   : constant SCIP_Ada.SCIP.Symbols.Symbol_Context :=
        SCIP_Ada.SCIP.Symbols.Make_Context (".", "hello", ".");
   begin
      SCIP_Ada.SCIP.Emitter.Emit_Index
        (Model       => Model,
         Output_Path => Output_File,
         Pkg_Context => Ctx);
   end Write_Test_Output;

   procedure Assert_Non_Empty_Output (Message : String) is
   begin
      AUnit.Assertions.Assert
        (Ada.Directories.Exists (Output_File)
         and then Natural (Ada.Directories.Size (Output_File)) > 0,
         Message);
   end Assert_Non_Empty_Output;

   procedure Test_Emit_Creates_Non_Empty_File
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      Write_Test_Output;
      Assert_Non_Empty_Output ("Emit_Index did not create a non-empty file");
   end Test_Emit_Creates_Non_Empty_File;

   procedure Test_Output_Starts_With_Metadata_Tag
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      Write_Test_Output;
      declare
         D : constant Ada.Streams.Stream_Element_Array := Read_Output;
      begin
         AUnit.Assertions.Assert
           (D'Length > 0
            and then D (D'First) = Ada.Streams.Stream_Element (16#0A#),
            "Output does not start with metadata tag 16#0A#");
      end;
   end Test_Output_Starts_With_Metadata_Tag;

   procedure Test_Output_Contains_Tool_Name
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      Write_Test_Output;
      AUnit.Assertions.Assert
        (Contains_Bytes (Read_Output, "scip-ada"),
         "Output does not contain 'scip-ada'");
   end Test_Output_Contains_Tool_Name;

   procedure Test_Output_Contains_Relative_Path
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      Write_Test_Output;
      AUnit.Assertions.Assert
        (Contains_Bytes (Read_Output, "src/hello.adb"),
         "Output does not contain the expected relative path");
   end Test_Output_Contains_Relative_Path;

   procedure Test_Output_Contains_Entity_Name
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      Write_Test_Output;
      AUnit.Assertions.Assert
        (Contains_Bytes (Read_Output, "Hello"),
         "Output does not contain the expected entity name");
   end Test_Output_Contains_Entity_Name;

   procedure Test_Output_Uses_Signature_Documentation
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);

      Signature   : constant String := "procedure Hello";
      Doc_Comment : constant String := "Test docs";
      Signature_Target : constant Ada.Streams.Stream_Element_Array :=
        (1 => 16#3A#, 2 => 16#16#, 3 => 16#22#, 4 => 16#03#) &
        To_Bytes ("ada") &
        (1 => 16#2A#,
         2 => Ada.Streams.Stream_Element (Signature'Length)) &
        To_Bytes (Signature);
      Doc_Target : constant Ada.Streams.Stream_Element_Array :=
        (1 => 16#1A#,
         2 => Ada.Streams.Stream_Element (Doc_Comment'Length)) &
        To_Bytes (Doc_Comment);
      Signature_As_Doc_Target : constant Ada.Streams.Stream_Element_Array :=
        (1 => 16#1A#,
         2 => Ada.Streams.Stream_Element (Signature'Length)) &
        To_Bytes (Signature);
   begin
      Write_Test_Output (With_Sig_And_Doc => True);

      declare
         D : constant Ada.Streams.Stream_Element_Array := Read_Output;
      begin
         AUnit.Assertions.Assert
           (Contains_Bytes (D, Signature_Target),
            "Output does not contain signature_documentation");
         AUnit.Assertions.Assert
           (Contains_Bytes (D, Doc_Target),
            "Output does not contain documentation bytes");
         AUnit.Assertions.Assert
           (not Contains_Bytes (D, Signature_As_Doc_Target),
            "Signature is still encoded as generic documentation");
      end;
   end Test_Output_Uses_Signature_Documentation;

   procedure Test_Emit_Empty_Model_Creates_Output
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Empty_Model : Semantic_Model;
      Ctx         : constant SCIP_Ada.SCIP.Symbols.Symbol_Context :=
        SCIP_Ada.SCIP.Symbols.Make_Context (".", "empty", ".");
   begin
      Empty_Model.Project_Root := To_Unbounded_String ("file:///empty");
      SCIP_Ada.SCIP.Emitter.Emit_Index
        (Model       => Empty_Model,
         Output_Path => Output_File,
         Pkg_Context => Ctx);
      Assert_Non_Empty_Output
        ("Emit_Index with an empty model did not create output");
   end Test_Emit_Empty_Model_Creates_Output;

   procedure Test_Deterministic_Output
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Model : Semantic_Model := Make_Test_Model (True);
      Ctx : constant SCIP_Ada.SCIP.Symbols.Symbol_Context :=
        SCIP_Ada.SCIP.Symbols.Make_Context ("alire", "determinism", "1.0");
      Hello_Key : constant String :=
        Make_Entity_Key ("src/hello.adb", 3, 11);
      External_Key : constant String := "/dependency/base.ads:1:9";
      Keys : String_Vectors.Vector;
      Ent : Entity_Info;
   begin
      Model.Source_Files.Append (To_Unbounded_String ("src/other.adb"));
      for I in 1 .. 2 loop
         declare
            Path : constant String :=
              (if I = 1 then "src/hello.adb" else "src/other.adb");
            Key : constant String := Make_Entity_Key (Path, 20, 4);
            Local_Ent : Entity_Info;
         begin
            Local_Ent.Key := To_Unbounded_String (Key);
            Local_Ent.Name := To_Unbounded_String ("Value");
            Local_Ent.Source_Path := To_Unbounded_String (Path);
            Local_Ent.Line := 20;
            Local_Ent.Column := 4;
            Local_Ent.Is_Local := True;
            Local_Ent.Kind := Variable;
            Model.Entities.Insert (Key, Local_Ent);
            Model.Occurrences.Append
              ((Source_Path => To_Unbounded_String (Path),
                Line => 20, Column => 4, Name_Length => 5,
                Role => Role_Definition,
                Entity_Key => To_Unbounded_String (Key)));
            Model.Occurrences.Append
              ((Source_Path => To_Unbounded_String (Path),
                Line => 22, Column => 4, Name_Length => 5,
                Role => Role_Write_Access,
                Entity_Key => To_Unbounded_String (Key)));
         end;
      end loop;
      Ent.Key := To_Unbounded_String (External_Key);
      Ent.Name := To_Unbounded_String ("Base");
      Ent.Source_Path := To_Unbounded_String ("/dependency/base.ads");
      Ent.Kind := Class;
      Ent.Is_External := True;
      Ent.Segments.Append
        ((Name => Ent.Name, Kind => Type_Segment, Overload => 0));
      Model.Entities.Insert (External_Key, Ent);
      Ent := Model.Entities.Element (Hello_Key);
      Ent.Relationships.Append
        ((Target_Key => To_Unbounded_String (External_Key),
          Fallback_Target => Null_Unbounded_String,
          Kind => Extends, Is_Implementation => False,
          Is_Type_Definition => True));
      Model.Entities.Replace (Hello_Key, Ent);
      SCIP_Ada.SCIP.Emitter.Emit_Index (Model, Output_File, Ctx);
      declare
         Expected : constant Stream_Element_Array := Read_Output;
         Shuffled : Semantic_Model := Model;
      begin
         for C in Model.Entities.Iterate loop
            Keys.Append (To_Unbounded_String (Entity_Maps.Key (C)));
         end loop;
         Shuffled.Entities.Clear;
         for Key of reverse Keys loop
            Shuffled.Entities.Insert
              (To_String (Key), Model.Entities.Element (To_String (Key)));
         end loop;
         Shuffled.Source_Files.Reverse_Elements;
         Shuffled.Source_Files.Append (Model.Source_Files.First_Element);
         Shuffled.Occurrences.Reverse_Elements;
         Shuffled.Occurrences.Append (Model.Occurrences.First_Element);
         Ent := Shuffled.Entities.Element (Hello_Key);
         Ent.Relationships.Append (Ent.Relationships.First_Element);
         Ent.Relationships.Append
           ((Target_Key => Ent.Key,
             Fallback_Target => Null_Unbounded_String,
             Kind => Extends, Is_Implementation => False,
             Is_Type_Definition => True));
         Ent.Relationships.Append
           ((Target_Key => To_Unbounded_String ("unresolved"),
             Fallback_Target => To_Unbounded_String ("Guessed"),
             Kind => Extends, Is_Implementation => False,
             Is_Type_Definition => True));
         Ent.Relationships.Reverse_Elements;
         Shuffled.Entities.Replace (Hello_Key, Ent);
         SCIP_Ada.SCIP.Emitter.Emit_Index (Shuffled, Output_File, Ctx);
         AUnit.Assertions.Assert
           (Read_Output = Expected,
            "emission changed after shuffling/inserting duplicates, " &
            "self links or unresolved relationship fallbacks");
      end;
   end Test_Deterministic_Output;

   procedure Test_Analyzed_Source_Order
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      GPR : constant String :=
        Ada.Directories.Full_Name ("tests/fixtures/generics/generics.gpr");
      Info : constant SCIP_Ada.Project.Project_Info :=
        SCIP_Ada.Project.Discover_From_GPR (GPR);
      Sources : SCIP_Ada.Project.String_Vectors.Vector := Info.Source_Files;
      Original : constant Semantic_Model :=
        SCIP_Ada.LAL.Analyzer.Analyze_Project
          (GPR, Sources, To_String (Info.Project_Root));
      Ctx : constant SCIP_Ada.SCIP.Symbols.Symbol_Context :=
        SCIP_Ada.SCIP.Symbols.Make_Context (".", "generics", ".");
   begin
      SCIP_Ada.SCIP.Emitter.Emit_Index (Original, Output_File, Ctx);
      declare
         Expected : constant Stream_Element_Array := Read_Output;
      begin
         Sources.Reverse_Elements;
         declare
            Shuffled : constant Semantic_Model :=
              SCIP_Ada.LAL.Analyzer.Analyze_Project
                (GPR, Sources, To_String (Info.Project_Root));
         begin
            SCIP_Ada.SCIP.Emitter.Emit_Index (Shuffled, Output_File, Ctx);
            AUnit.Assertions.Assert
              (Read_Output = Expected,
               "source discovery order changed analyzed SCIP bytes");
         end;
      end;
   end Test_Analyzed_Source_Order;

   procedure Test_Invalid_References_Rejected
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Model : Semantic_Model := Make_Test_Model;
      Ctx : constant SCIP_Ada.SCIP.Symbols.Symbol_Context :=
        SCIP_Ada.SCIP.Symbols.Make_Context (".", "invalid", ".");
      Occ : Occurrence_Info := Model.Occurrences.First_Element;
      Ent : Entity_Info;
      Rejected : Boolean := False;
   begin
      Occ.Entity_Key := To_Unbounded_String ("missing");
      Model.Occurrences.Replace_Element (1, Occ);
      begin
         SCIP_Ada.SCIP.Emitter.Emit_Index (Model, Output_File, Ctx);
      exception
         when Constraint_Error => Rejected := True;
      end;
      AUnit.Assertions.Assert (Rejected, "dangling reference was accepted");
      Model := Make_Test_Model;
      Occ := Model.Occurrences.First_Element;
      Ent := Model.Entities.Element (To_String (Occ.Entity_Key));
      Ent.Is_Local := True;
      Model.Entities.Replace (To_String (Ent.Key), Ent);
      Occ.Source_Path := To_Unbounded_String ("another.adb");
      Model.Occurrences.Append (Occ);
      Rejected := False;
      begin
         SCIP_Ada.SCIP.Emitter.Emit_Index (Model, Output_File, Ctx);
      exception
         when Constraint_Error => Rejected := True;
      end;
      AUnit.Assertions.Assert
        (Rejected, "cross-document local reference was accepted");
   end Test_Invalid_References_Rejected;

end Test_SCIP_Emitter;
