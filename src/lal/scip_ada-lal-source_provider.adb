with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with Ada.Strings.Wide_Wide_Unbounded;
with Ada.Text_IO;

with Langkit_Support.Text;
with Libadalang.Common;
with Libadalang.Unit_Files;

package body SCIP_Ada.LAL.Source_Provider is

   use Ada.Strings.Unbounded;
   use Langkit_Support.Text;
   use Libadalang.Analysis;
   use Libadalang.Common;
   package WWU renames Ada.Strings.Wide_Wide_Unbounded;

   type Unit_Location is record
      Filename : Unbounded_String;
      PLE_Root : Positive;
   end record;

   package Unit_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Unit_Location,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   type Source_Unit_Provider is new Unit_Provider_Interface with record
      Units : Unit_Maps.Map;
   end record;

   overriding function Get_Unit_Filename
     (Provider : Source_Unit_Provider;
      Name     : Text_Type;
      Kind     : Analysis_Unit_Kind) return String;

   overriding procedure Get_Unit_Location
     (Provider       : Source_Unit_Provider;
      Name           : Text_Type;
      Kind           : Analysis_Unit_Kind;
      Filename       : in out Unbounded_String;
      PLE_Root_Index : in out Natural);

   overriding function Get_Unit
     (Provider : Source_Unit_Provider;
      Context  : Analysis_Context'Class;
      Name     : Text_Type;
      Kind     : Analysis_Unit_Kind;
      Charset  : String := "";
      Reparse  : Boolean := False) return Analysis_Unit'Class;

   overriding procedure Get_Unit_And_PLE_Root
     (Provider       : Source_Unit_Provider;
      Context        : Analysis_Context'Class;
      Name           : Text_Type;
      Kind           : Analysis_Unit_Kind;
      Charset        : String := "";
      Reparse        : Boolean := False;
      Unit           : in out Analysis_Unit'Class;
      PLE_Root_Index : in out Natural);

   overriding procedure Release (Provider : in out Source_Unit_Provider);

   function Unit_Key
     (Name : Text_Type; Kind : Analysis_Unit_Kind) return String
   is
     (Analysis_Unit_Kind'Image (Kind) & ":" &
      Libadalang.Unit_Files.Unit_String_Name (Name));

   overriding function Get_Unit_Filename
     (Provider : Source_Unit_Provider;
      Name     : Text_Type;
      Kind     : Analysis_Unit_Kind) return String
   is
      Filename : Unbounded_String;
      PLE_Root : Natural := 0;
   begin
      Provider.Get_Unit_Location (Name, Kind, Filename, PLE_Root);
      return To_String (Filename);
   end Get_Unit_Filename;

   overriding procedure Get_Unit_Location
     (Provider       : Source_Unit_Provider;
      Name           : Text_Type;
      Kind           : Analysis_Unit_Kind;
      Filename       : in out Unbounded_String;
      PLE_Root_Index : in out Natural)
   is
      Position : constant Unit_Maps.Cursor :=
        Provider.Units.Find (Unit_Key (Name, Kind));
   begin
      Filename := Null_Unbounded_String;
      PLE_Root_Index := 1;
      if Unit_Maps.Has_Element (Position) then
         Filename := Unit_Maps.Element (Position).Filename;
         PLE_Root_Index := Unit_Maps.Element (Position).PLE_Root;
      end if;
   end Get_Unit_Location;

   overriding function Get_Unit
     (Provider : Source_Unit_Provider;
      Context  : Analysis_Context'Class;
      Name     : Text_Type;
      Kind     : Analysis_Unit_Kind;
      Charset  : String := "";
      Reparse  : Boolean := False) return Analysis_Unit'Class
   is
      Unit : Analysis_Unit;
      PLE_Root : Natural := 0;
   begin
      Provider.Get_Unit_And_PLE_Root
        (Context, Name, Kind, Charset, Reparse, Unit, PLE_Root);
      return Unit;
   end Get_Unit;

   overriding procedure Get_Unit_And_PLE_Root
     (Provider       : Source_Unit_Provider;
      Context        : Analysis_Context'Class;
      Name           : Text_Type;
      Kind           : Analysis_Unit_Kind;
      Charset        : String := "";
      Reparse        : Boolean := False;
      Unit           : in out Analysis_Unit'Class;
      PLE_Root_Index : in out Natural)
   is
      Filename : Unbounded_String;
   begin
      Provider.Get_Unit_Location (Name, Kind, Filename, PLE_Root_Index);
      if Length (Filename) /= 0 then
         Unit := Analysis_Unit'Class
           (Context.Get_From_File (To_String (Filename), Charset, Reparse));
      else
         --  A cache identity only: never probe guessed filenames or ask GPR
         --  for naming conventions for dependencies outside the source set.
         Unit := Analysis_Unit'Class (Context.Get_With_Error
           (Filename => ".scip-ada-missing/" &
              Libadalang.Unit_Files.Unit_String_Name (Name) &
              (if Kind = Unit_Specification then ".ads" else ".adb"),
            Error    => "No source supplied for unit " & Name &
              (if Kind = Unit_Specification then " (specification)"
               else " (body)"),
            Charset  => Charset));
      end if;
   end Get_Unit_And_PLE_Root;

   overriding procedure Release (Provider : in out Source_Unit_Provider) is
   begin
      Provider.Units.Clear;
   end Release;

   function Create
     (Source_Files : SCIP_Ada.Project.String_Vectors.Vector)
      return Unit_Provider_Reference
   is
      Provider : Source_Unit_Provider;
      --  The reference owns an empty map copy. Discovery uses only syntax;
      --  neither context needs the default provider.
      Discovery : constant Analysis_Context := Create_Context
        (Charset       => "utf-8",
         Unit_Provider => Create_Unit_Provider_Reference (Provider),
         With_Trivia   => False,
         Tab_Stop      => 1);

      procedure Register
        (CU : Compilation_Unit; Filename : Unbounded_String; Index : Positive)
      is
         Name : WWU.Unbounded_Wide_Wide_String;
      begin
         for Part of CU.P_Syntactic_Fully_Qualified_Name loop
            if WWU.Length (Name) > 0 then
               WWU.Append (Name, '.');
            end if;
            WWU.Append (Name, WWU.To_Wide_Wide_String (Part));
         end loop;
         declare
            Key : constant String :=
              Unit_Key (WWU.To_Wide_Wide_String (Name), CU.P_Unit_Kind);
            Position : Unit_Maps.Cursor;
            Inserted : Boolean;
         begin
            Provider.Units.Insert
              (Key, (Filename, Index), Position, Inserted);
            if not Inserted then
               Ada.Text_IO.Put_Line
                 (Ada.Text_IO.Standard_Error,
                  "warning: duplicate Ada unit " & Key & "; keeping " &
                  To_String (Unit_Maps.Element (Position).Filename) &
                  " (PLE root" &
                  Positive'Image (Unit_Maps.Element (Position).PLE_Root) &
                  "), ignoring " & To_String (Filename) &
                  " (PLE root" & Positive'Image (Index) & ")");
            end if;
         end;
      end Register;
   begin
      for Filename of Source_Files loop
         declare
            Unit : constant Analysis_Unit :=
              Discovery.Get_From_File (To_String (Filename));
         begin
            if not Unit.Has_Diagnostics then
               declare
                  Root : constant Ada_Node := Unit.Root;
               begin
                  case Libadalang.Unit_Files.Root_Nodes (Root.Kind) is
                     when Ada_Compilation_Unit =>
                        Register (Root.As_Compilation_Unit, Filename, 1);
                     when Ada_Compilation_Unit_List =>
                        for Index in 1 .. Root.Children_Count loop
                           Register
                             (Root.Child (Index).As_Compilation_Unit,
                              Filename, Index);
                        end loop;
                     when Ada_Pragma_Node_List =>
                        null;
                  end case;
               end;
            end if;
         end;
      end loop;
      return Create_Unit_Provider_Reference (Provider);
   end Create;

end SCIP_Ada.LAL.Source_Provider;
