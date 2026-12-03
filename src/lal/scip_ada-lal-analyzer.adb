with Ada.Characters.Handling;
with Ada.Containers.Hashed_Sets;
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Vectors;
with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with GNATCOLL.Projects;
with GNATCOLL.VFS;

with Langkit_Support.Slocs;
with Libadalang.Analysis;
with Libadalang.Auto_Provider;
with Libadalang.Common;
with Libadalang.Project_Provider;

package body SCIP_Ada.LAL.Analyzer is

   use Ada.Strings.Unbounded;
   use Langkit_Support.Slocs;
   use Libadalang.Analysis;
   use Libadalang.Common;
   use SCIP_Ada.LAL.Types;

   package Prj renames GNATCOLL.Projects;
   package VFS renames GNATCOLL.VFS;
   use type Prj.Project_Environment_Access;
   use type Prj.Project_Tree_Access;

   package String_Sets is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Boolean,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   package Unbounded_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Unbounded_String);

   ---------------------------------------------------------------------------
   --  Wide_Wide_String -> UTF-8 String conversion
   ---------------------------------------------------------------------------

   function W (S : Wide_Wide_String) return String is
      Buf : Unbounded_String;
   begin
      for Ch of S loop
         declare
            Code : constant Natural := Wide_Wide_Character'Pos (Ch);
         begin
            if Code < 16#80# then
               Append (Buf, Character'Val (Code));
            elsif Code < 16#800# then
               Append (Buf, Character'Val (16#C0# + Code / 64));
               Append (Buf, Character'Val (16#80# + Code mod 64));
            elsif Code < 16#10000# then
               Append (Buf, Character'Val (16#E0# + Code / 4096));
               Append (Buf, Character'Val (16#80# + (Code / 64) mod 64));
               Append (Buf, Character'Val (16#80# + Code mod 64));
            else
               Append (Buf, Character'Val (16#F0# + Code / 262144));
               Append (Buf, Character'Val (16#80# + (Code / 4096) mod 64));
               Append (Buf, Character'Val (16#80# + (Code / 64) mod 64));
               Append (Buf, Character'Val (16#80# + Code mod 64));
            end if;
         end;
      end loop;
      return To_String (Buf);
   end W;

   function To_Lower (S : String) return String is
   begin
      return Ada.Characters.Handling.To_Lower (S);
   end To_Lower;

   ---------------------------------------------------------------------------
   --  Project diagnostics must remain visible during recovery.
   ---------------------------------------------------------------------------

   procedure On_Project_Error (Msg : String) is
   begin
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error, "[gpr] " & Msg);
   end On_Project_Error;

   ---------------------------------------------------------------------------
   --  Create LAL Analysis_Context (Project_Provider / Auto_Provider fallback)
   ---------------------------------------------------------------------------

   function Make_Auto_Provider
     (Source_Files : SCIP_Ada.Project.String_Vectors.Vector)
      return Unit_Provider_Reference
   is
      Count : constant Natural := Natural (Source_Files.Length);
      Files : VFS.File_Array_Access := null;
   begin
      Files := new VFS.File_Array (1 .. Count);
      for I in 1 .. Count loop
         Files (I) := VFS.Create (VFS."+" (To_String (Source_Files (I))));
      end loop;
      declare
         Provider : constant Unit_Provider_Reference :=
           Libadalang.Auto_Provider.Create_Auto_Provider_Reference
             (Files.all, Charset => "utf-8");
      begin
         VFS.Unchecked_Free (Files);
         return Provider;
      end;
   exception
      when others =>
         VFS.Unchecked_Free (Files);
         raise;
   end Make_Auto_Provider;

   function Create_Analysis_Context
     (Project_Path : String;
      Source_Files : SCIP_Ada.Project.String_Vectors.Vector;
      Verbose      : Boolean;
      Runtime_Files : out String_Sets.Map) return Analysis_Context
   is
      Provider : Unit_Provider_Reference := No_Unit_Provider_Reference;
      Charset  : Unbounded_String := To_Unbounded_String ("utf-8");
   begin
      Runtime_Files.Clear;
      if Project_Path'Length > 0 then
         declare
            Env  : Prj.Project_Environment_Access := null;
            Tree : Prj.Project_Tree_Access := null;
         begin
            Prj.Initialize (Env);
            Tree := new Prj.Project_Tree;
            Tree.Load
              (Root_Project_Path   => VFS.Create (VFS."+" (Project_Path)),
               Env                 => Env,
               Errors              => On_Project_Error'Access,
               Report_Missing_Dirs => False);

            declare
               Current_Dir : constant String :=
                 SCIP_Ada.Project.Normalize_Path
                   (Ada.Directories.Current_Directory);
               Project_Files : VFS.File_Array_Access :=
                 Tree.Root_Project.Source_Files (Recursive => True);
            begin
               --  Use GNAT's actual predefined source provenance, not names
               --  such as g-*.ads or application folders called adainclude.
               for File of Env.Predefined_Source_Files loop
                  declare
                     Path : constant String :=
                       SCIP_Ada.Project.Normalize_Path
                         (VFS."+" (File.Full_Name));
                  begin
                     for Dir of Env.Predefined_Source_Path loop
                        declare
                           Root : constant String :=
                             SCIP_Ada.Project.Normalize_Path
                               (VFS."+" (Dir.Full_Name));
                        begin
                           if Root /= Current_Dir
                             and then SCIP_Ada.Project.Is_Under_Root
                               (Root, Path)
                           then
                              Runtime_Files.Include (Path, True);
                           end if;
                        end;
                     end loop;
                  end;
               end loop;
               for File of Project_Files.all loop
                  Runtime_Files.Exclude
                    (SCIP_Ada.Project.Normalize_Path
                       (VFS."+" (File.Full_Name)));
               end loop;
               VFS.Unchecked_Free (Project_Files);
            end;

            declare
               Det : constant String :=
                 Libadalang.Project_Provider.Default_Charset_From_Project
                   (Tree.all);
            begin
               if Det'Length > 0 then
                  Charset := To_Unbounded_String (Det);
               end if;
            end;

            Provider :=
              Libadalang.Project_Provider.Create_Project_Unit_Provider
                (Tree             => Tree,
                 Env              => Env,
                 Is_Project_Owner => True);

            if Verbose then
               Ada.Text_IO.Put_Line
                 (Ada.Text_IO.Standard_Error,
                  "Loaded GPR project provider: " & Project_Path);
            end if;
         exception
            when Prj.Invalid_Project =>
               Ada.Text_IO.Put_Line
                 (Ada.Text_IO.Standard_Error,
                  "warning: GPR project load failed; " &
                  "falling back to Auto_Provider (UTF-8 sources)");
               if Tree /= null then
                  Tree.Unload;
                  Prj.Free (Tree);
               end if;
               if Env /= null then
                  Prj.Free (Env);
               end if;
               Charset := To_Unbounded_String ("utf-8");
               Runtime_Files.Clear;
               Provider := Make_Auto_Provider (Source_Files);
         end;
      else
         Provider := Make_Auto_Provider (Source_Files);
      end if;

      return Create_Context
        (Charset       => To_String (Charset),
         Unit_Provider => Provider,
        With_Trivia   => True,
        Tab_Stop      => 1);
   end Create_Analysis_Context;

   ---------------------------------------------------------------------------
   --  Relative defining name token helper
   ---------------------------------------------------------------------------

   --  Return the leaf defining token for DN (e.g. "Strings" for
   --  "Utils.Strings", or "Foo" for "Foo").
   function Leaf_Defining_Token (DN : Defining_Name) return Name is
      N : constant Name := DN.F_Name;
   begin
      if N.Is_Null then
         return No_Name;
      end if;
      declare
         Rel : constant Name := N.P_Relative_Name;
      begin
         if not Rel.Is_Null then
            return Rel;
         end if;
      exception
         when Property_Error => null;
      end;
      return N;
   end Leaf_Defining_Token;

   function Token_Length (N : Ada_Node'Class) return Natural is
      SR : constant Source_Location_Range := N.Sloc_Range;
   begin
      if SR.Start_Line = SR.End_Line and then SR.End_Column > SR.Start_Column
      then
         return Natural (SR.End_Column - SR.Start_Column);
      end if;
      declare
         Txt : constant String := W (N.Text);
      begin
         return Txt'Length;
      end;
   end Token_Length;

   ---------------------------------------------------------------------------
   --  Canonicalization: uninstantiate generics + map to canonical part
   ---------------------------------------------------------------------------

   function Canonicalize_Defining_Name
     (DN : Defining_Name) return Defining_Name
   is
      Cur : Defining_Name := DN;
   begin
      if Cur.Is_Null then
         return No_Defining_Name;
      end if;

      --  1. Map instantiated generic nodes back to their generic template
      begin
         declare
            Uninst : constant Ada_Node := Cur.P_Get_Uninstantiated_Node;
         begin
            if not Uninst.Is_Null
              and then Uninst.Kind = Ada_Defining_Name
            then
               Cur := Uninst.As_Defining_Name;
            end if;
         end;
      exception
         when Property_Error => null;
      end;

      --  2. Map bodies / completions to their canonical declaration (spec)
      begin
         declare
            Canon : constant Defining_Name :=
              Cur.P_Canonical_Part;
         begin
            if not Canon.Is_Null then
               Cur := Canon;
            end if;
         end;
      exception
         when Property_Error => null;
      end;

      --  3. Re-uninstantiate if P_Canonical_Part returned an instantiated node
      begin
         declare
            Uninst : constant Ada_Node := Cur.P_Get_Uninstantiated_Node;
         begin
            if not Uninst.Is_Null
              and then Uninst.Kind = Ada_Defining_Name
            then
               Cur := Uninst.As_Defining_Name;
            end if;
         end;
      exception
         when Property_Error => null;
      end;

      return Cur;
   end Canonicalize_Defining_Name;

   ---------------------------------------------------------------------------
   --  Determine SCIP_Symbol_Kind and optional Display_Name override
   ---------------------------------------------------------------------------

   procedure Classify_Decl
     (Decl         : Basic_Decl;
      Name_Text    : String;
      Kind         : out SCIP_Symbol_Kind;
      Display_Name : out Unbounded_String)
   is
   begin
      Kind := Variable;
      Display_Name := Null_Unbounded_String;

      if Decl.Is_Null then
         return;
      end if;

      --  Check enclosing generic formal wrappers first: in Libadalang,
      --  Generic_Formal_Type_Decl wraps a Type_Decl (its F_Decl), so
      --  P_Basic_Decl on the Defining_Name returns the inner Type_Decl.
      if not Decl.Parent.Is_Null then
         case Decl.Parent.Kind is
            when Ada_Generic_Formal_Type_Decl =>
               Kind := TypeParameter;
               return;
            when Ada_Generic_Formal_Subp_Decl =>
               Kind := Function_Kind;
               return;
            when Ada_Generic_Formal_Obj_Decl =>
               Kind := Constant_Kind;
               return;
            when Ada_Generic_Formal_Package =>
               Kind := Namespace;
               return;
            when others =>
               null;
         end case;
      end if;

      case Decl.Kind is
         when Ada_Package_Decl
            | Ada_Package_Body
            | Ada_Generic_Package_Decl
            | Ada_Generic_Package_Internal
            | Ada_Generic_Package_Instantiation
            | Ada_Package_Renaming_Decl
            | Ada_Generic_Formal_Package =>
            Kind := Namespace;

         when Ada_Subp_Decl
            | Ada_Subp_Body
            | Ada_Expr_Function
            | Ada_Generic_Subp_Decl
            | Ada_Generic_Subp_Internal
            | Ada_Generic_Subp_Instantiation
            | Ada_Null_Subp_Decl
            | Ada_Abstract_Subp_Decl
            | Ada_Subp_Renaming_Decl
            | Ada_Generic_Formal_Subp_Decl
            | Ada_Subp_Body_Stub =>
            Kind := Function_Kind;

         when Ada_Entry_Decl
            | Ada_Entry_Body =>
            Kind := Method;

         when Ada_Enum_Literal_Decl =>
            Kind := EnumMember;

         when Ada_Component_Decl
            | Ada_Discriminant_Spec =>
            Kind := Field;

         when Ada_Param_Spec =>
            Kind := Parameter_Kind;

         when Ada_Number_Decl =>
            Kind := Constant_Kind;

         when Ada_Object_Decl =>
            declare
               OD : constant Object_Decl := Decl.As_Object_Decl;
            begin
               if OD.F_Has_Constant then
                  Kind := Constant_Kind;
               else
                  Kind := Variable;
               end if;
            exception
               when Property_Error =>
                  Kind := Variable;
            end;

         when Ada_Generic_Formal_Obj_Decl =>
            Kind := Constant_Kind;

         when Ada_Generic_Formal_Type_Decl =>
            Kind := TypeParameter;

         when Ada_Task_Type_Decl
            | Ada_Protected_Type_Decl
            | Ada_Incomplete_Tagged_Type_Decl =>
            Kind := Class;

         when Ada_Single_Task_Decl
            | Ada_Single_Protected_Decl
            | Ada_Exception_Decl
            | Ada_Label_Decl
            | Ada_Named_Stmt_Decl
            | Ada_For_Loop_Var_Decl
            | Ada_Extended_Return_Stmt_Object_Decl =>
            Kind := Variable;

         when Ada_Subtype_Decl
            | Ada_Incomplete_Type_Decl =>
            Kind := Type_Kind;

         when Ada_Type_Decl =>
            declare
               TD  : constant Type_Decl := Decl.As_Type_Decl;
               Def : constant Type_Def := TD.F_Type_Def;
            begin
               if Def.Is_Null then
                  Kind := Type_Kind;
               else
                  case Def.Kind is
                     when Ada_Interface_Type_Def =>
                        Kind := SCIP_Ada.LAL.Types.Interface_Kind;

                     when Ada_Enum_Type_Def =>
                        Kind := Enum;

                     when Ada_Record_Type_Def =>
                        declare
                           RTD : constant Record_Type_Def :=
                             Def.As_Record_Type_Def;
                        begin
                           if RTD.F_Has_Tagged then
                              Kind := Class;
                              if RTD.F_Has_Abstract then
                                 Display_Name :=
                                   To_Unbounded_String
                                     ("abstract " & Name_Text);
                              end if;
                           else
                              Kind := Struct;
                           end if;
                        end;

                     when Ada_Derived_Type_Def =>
                        declare
                           DTD       : constant Derived_Type_Def :=
                             Def.As_Derived_Type_Def;
                           Is_Tagged : Boolean := False;
                        begin
                           begin
                              Is_Tagged := TD.P_Is_Tagged_Type;
                           exception
                              when Property_Error =>
                                 Is_Tagged :=
                                   not DTD.F_Record_Extension.Is_Null;
                           end;
                           if Is_Tagged then
                              Kind := Class;
                              if DTD.F_Has_Abstract then
                                 Display_Name :=
                                   To_Unbounded_String
                                     ("abstract " & Name_Text);
                              end if;
                           else
                              Kind := Type_Kind;
                           end if;
                        end;

                     when Ada_Private_Type_Def =>
                        declare
                           PTD : constant Private_Type_Def :=
                             Def.As_Private_Type_Def;
                        begin
                           if PTD.F_Has_Tagged then
                              Kind := Class;
                              if PTD.F_Has_Abstract then
                                 Display_Name :=
                                   To_Unbounded_String
                                     ("abstract " & Name_Text);
                              end if;
                           else
                              Kind := Type_Kind;
                           end if;
                        end;

                     when others =>
                        Kind := Type_Kind;
                  end case;
               end if;
            end;

         when others =>
            Kind := Variable;
      end case;
   end Classify_Decl;

   ---------------------------------------------------------------------------
   --  Check whether a canonical declaration is file-local (inside a body,
   --  block, loop, or expression — not addressable across files).
   ---------------------------------------------------------------------------

   function Is_Local_Decl (Decl : Basic_Decl) return Boolean is
      Cur : Ada_Node := Decl.Parent;
   begin
      while not Cur.Is_Null loop
         case Cur.Kind is
            when Ada_Decl_Block
               | Ada_Begin_Block
               | Ada_For_Loop_Spec
               | Ada_Iterated_Assoc
               | Ada_Quantified_Expr
               | Ada_Decl_Expr
               | Ada_Handled_Stmts
               | Ada_Accept_Stmt
               | Ada_Accept_Stmt_With_Stmts
               | Ada_Task_Body
               | Ada_Entry_Body =>
               return True;

            when Ada_Subp_Body =>
               --  A Param_Spec belonging directly to a non-local Subp_Body's
               --  Subp_Spec is only local if the Subp_Body itself is local;
               --  anything inside the Subp_Body's Declarative_Part IS local.
               if Decl.Kind = Ada_Param_Spec then
                  --  Check if Decl is in Cur's F_Subp_Spec (not nested inside
                  --  Cur's declarative part)
                  declare
                     Spec : constant Subp_Spec := Cur.As_Subp_Body.F_Subp_Spec;
                     P    : Ada_Node := Decl.Parent;
                     In_Spec : Boolean := False;
                  begin
                     while not P.Is_Null and then P /= Cur loop
                        if P = Spec.As_Ada_Node then
                           In_Spec := True;
                           exit;
                        end if;
                        P := P.Parent;
                     end loop;
                     if not In_Spec then
                        return True;
                     end if;
                  end;
               else
                  return True;
               end if;

            when Ada_Access_To_Subp_Def =>
               declare
                  Owner : Ada_Node := Cur.Parent;
               begin
                  while not Owner.Is_Null loop
                     if Owner.Kind = Ada_Param_Spec then
                        --  Callback-profile names belong to this particular
                        --  spec/body profile, not to the enclosing function.
                        return True;
                     elsif Owner.Kind in Ada_Basic_Decl
                       and then Owner.Kind /= Ada_Anonymous_Type_Decl
                     then
                        exit;
                     end if;
                     Owner := Owner.Parent;
                  end loop;
               end;

            when Ada_Expr_Function =>
               if Decl.Kind /= Ada_Param_Spec then
                  return True;
               end if;

            when others =>
               null;
         end case;
         Cur := Cur.Parent;
      end loop;
      return False;
   end Is_Local_Decl;

   ---------------------------------------------------------------------------
   --  Subprogram helpers & deterministic overload index computation
   ---------------------------------------------------------------------------

   function Is_Subp_Kind (K : Ada_Node_Kind_Type) return Boolean is
   begin
      return K in Ada_Subp_Decl
                | Ada_Subp_Body
                | Ada_Expr_Function
                | Ada_Generic_Subp_Decl
                | Ada_Generic_Subp_Instantiation
                | Ada_Null_Subp_Decl
                | Ada_Abstract_Subp_Decl
                | Ada_Subp_Renaming_Decl
                | Ada_Generic_Formal_Subp_Decl
                | Ada_Entry_Decl
                | Ada_Entry_Body;
   end Is_Subp_Kind;

   function Decl_Relative_Name_Lower (D : Basic_Decl) return String is
      DN : constant Defining_Name := D.P_Defining_Name;
   begin
      if DN.Is_Null then
         return "";
      end if;
      declare
         Tok : constant Name := Leaf_Defining_Token (DN);
      begin
         if Tok.Is_Null then
            return "";
         end if;
         return To_Lower (W (Tok.Text));
      end;
   exception
      when Property_Error =>
         return "";
   end Decl_Relative_Name_Lower;

   --  Count canonical subprograms in List with matching lower-case name,
   --  stopping when Stop_At is reached (if Stop_At is non-null).
   function Count_Matching_Subps_In_List
     (List        : Ada_Node_List;
      Target_Low  : String;
      Stop_At     : Basic_Decl := No_Basic_Decl) return Natural
   is
      Count : Natural := 0;
   begin
      if List.Is_Null then
         return 0;
      end if;
      for I in 1 .. List.Children_Count loop
         declare
            Child : constant Ada_Node := List.Child (I);
         begin
            if not Child.Is_Null then
               if not Stop_At.Is_Null and then Child = Stop_At.As_Ada_Node then
                  exit;
               end if;
               if Is_Subp_Kind (Child.Kind) then
                  declare
                     BD    : constant Basic_Decl := Child.As_Basic_Decl;
                     Canon : Basic_Decl := BD;
                  begin
                     begin
                        declare
                           C : constant Basic_Decl :=
                             BD.P_Canonical_Part;
                        begin
                           if not C.Is_Null then
                              Canon := C;
                           end if;
                        end;
                     exception
                        when Property_Error => null;
                     end;
                     --  Count only canonical declarations (avoid double-count
                     --  of a body whose spec is already counted).
                     if Canon = BD
                       and then Decl_Relative_Name_Lower (BD) = Target_Low
                     then
                        Count := Count + 1;
                     end if;
                  end;
               end if;
            end if;
         end;
      end loop;
      return Count;
   end Count_Matching_Subps_In_List;

   --  Deterministically compute the 0-based overload index of a canonical
   --  subprogram declaration among sibling declarations in the same scope.
   function Compute_Overload_Index (Canon_Decl : Basic_Decl) return Natural is
      Target_Low : constant String := Decl_Relative_Name_Lower (Canon_Decl);
      Parent     : constant Ada_Node := Canon_Decl.Parent;
      Total      : Natural := 0;
   begin
      if Target_Low'Length = 0 or else Parent.Is_Null then
         return 0;
      end if;

      if Parent.Kind = Ada_Ada_Node_List then
         declare
            Owner : constant Ada_Node := Parent.Parent;
         begin
            --  If in Private_Part of a package, count public part first
            if not Owner.Is_Null and then Owner.Kind = Ada_Private_Part then
               declare
                  Pkg : constant Ada_Node := Owner.Parent;
               begin
                  if not Pkg.Is_Null and then Pkg.Kind = Ada_Package_Decl then
                     declare
                        Pub : constant Public_Part :=
                          Pkg.As_Package_Decl.F_Public_Part;
                     begin
                        if not Pub.Is_Null then
                           Total := Total + Count_Matching_Subps_In_List
                             (Pub.F_Decls, Target_Low);
                        end if;
                     end;
                  elsif not Pkg.Is_Null
                    and then Pkg.Kind = Ada_Generic_Package_Internal
                  then
                     declare
                        Pub : constant Public_Part :=
                          Pkg.As_Generic_Package_Internal.F_Public_Part;
                     begin
                        if not Pub.Is_Null then
                           Total := Total + Count_Matching_Subps_In_List
                             (Pub.F_Decls, Target_Low);
                        end if;
                     end;
                  end if;
               end;

            --  In Package_Body Declarative_Part, count spec decls first
            elsif not Owner.Is_Null
              and then Owner.Kind = Ada_Declarative_Part
              and then not Owner.Parent.Is_Null
              and then Owner.Parent.Kind = Ada_Package_Body
            then
               begin
                  declare
                     PB   : constant Package_Body :=
                       Owner.Parent.As_Package_Body;
                     Spec : constant Basic_Decl :=
                       PB.P_Canonical_Part;
                  begin
                     if not Spec.Is_Null
                       and then Spec.Kind = Ada_Package_Decl
                     then
                        declare
                           PD : constant Package_Decl :=
                             Spec.As_Package_Decl;
                        begin
                           if not PD.F_Public_Part.Is_Null then
                              Total := Total + Count_Matching_Subps_In_List
                                (PD.F_Public_Part.F_Decls, Target_Low);
                           end if;
                           if not PD.F_Private_Part.Is_Null then
                              Total := Total + Count_Matching_Subps_In_List
                                (PD.F_Private_Part.F_Decls, Target_Low);
                           end if;
                        end;
                     elsif not Spec.Is_Null
                       and then Spec.Kind in
                         Ada_Generic_Package_Decl
                         | Ada_Generic_Package_Internal
                     then
                        declare
                           PD : constant Generic_Package_Internal :=
                             (if Spec.Kind = Ada_Generic_Package_Decl
                              then Spec.As_Generic_Package_Decl.F_Package_Decl
                              else Spec.As_Generic_Package_Internal);
                        begin
                           if not PD.F_Public_Part.Is_Null then
                              Total := Total + Count_Matching_Subps_In_List
                                (PD.F_Public_Part.F_Decls, Target_Low);
                           end if;
                           if not PD.F_Private_Part.Is_Null then
                              Total := Total + Count_Matching_Subps_In_List
                                (PD.F_Private_Part.F_Decls, Target_Low);
                           end if;
                        end;
                     end if;
                  end;
               exception
                  when Property_Error => null;
               end;
            end if;

            Total := Total + Count_Matching_Subps_In_List
              (Parent.As_Ada_Node_List, Target_Low, Stop_At => Canon_Decl);
         end;
      end if;

      return Total;
   exception
      when Property_Error =>
         return 0;
   end Compute_Overload_Index;

   ---------------------------------------------------------------------------
   --  Append dotted package name as Namespace_Segment entries
   ---------------------------------------------------------------------------

   procedure Append_Dotted_Namespaces
     (Name_Text : String;
      Segments  : in out Segment_Vectors.Vector)
   is
      Start : Positive := Name_Text'First;
      Dot   : Natural;
   begin
      if Name_Text'Length = 0 then
         return;
      end if;
      loop
         Dot := Ada.Strings.Fixed.Index
           (Name_Text (Start .. Name_Text'Last), ".");
         if Dot > 0 then
            if Dot > Start then
               Segments.Append
                 ((Name     => To_Unbounded_String
                                 (Name_Text (Start .. Dot - 1)),
                   Kind     => Namespace_Segment,
                   Overload => 0));
            end if;
            exit when Dot = Name_Text'Last;
            Start := Dot + 1;
         else
            Segments.Append
              ((Name     => To_Unbounded_String
                              (Name_Text (Start .. Name_Text'Last)),
                Kind     => Namespace_Segment,
                Overload => 0));
            exit;
         end if;
      end loop;
   end Append_Dotted_Namespaces;

   ---------------------------------------------------------------------------
   --  Build typed Scope_Segment chain from outermost scope to Canon_DN
   ---------------------------------------------------------------------------

   function Build_Scope_Segments
     (Canon_DN : Defining_Name;
      Decl     : Basic_Decl;
      Kind     : SCIP_Symbol_Kind) return Segment_Vectors.Vector
   is
      --  Collect ancestor scopes bottom-up, then reverse
      type Ancestor_Array is array (1 .. 64) of Scope_Segment;
      Ancestors : Ancestor_Array;
      Count     : Natural := 0;

      procedure Push_Ancestor (Seg : Scope_Segment) is
      begin
         if Count < Ancestors'Last then
            Count := Count + 1;
            Ancestors (Count) := Seg;
         end if;
      end Push_Ancestor;

      --  Push a dotted package name in reverse order (innermost first) so
      --  reversing Ancestors yields outermost first.
      procedure Push_Dotted_Reverse (Full_Name : String) is
         Temp : Segment_Vectors.Vector;
      begin
         Append_Dotted_Namespaces (Full_Name, Temp);
         for I in reverse 1 .. Natural (Temp.Length) loop
            Push_Ancestor (Temp (I));
         end loop;
      end Push_Dotted_Reverse;

      Cur : Ada_Node := Decl.Parent;
   begin
      while not Cur.Is_Null loop
         case Cur.Kind is
            when Ada_Package_Decl =>
               declare
                  PN : constant Defining_Name :=
                    Cur.As_Package_Decl.F_Package_Name;
               begin
                  if not PN.Is_Null then
                     Push_Dotted_Reverse (W (PN.Text));
                  end if;
               end;

            when Ada_Generic_Package_Decl =>
               declare
                  Inner : constant Generic_Package_Internal :=
                    Cur.As_Generic_Package_Decl.F_Package_Decl;
               begin
                  if not Inner.Is_Null
                    and then not Inner.F_Package_Name.Is_Null
                  then
                     Push_Dotted_Reverse (W (Inner.F_Package_Name.Text));
                  end if;
               end;

            when Ada_Package_Body =>
               declare
                  PN : constant Defining_Name :=
                    Cur.As_Package_Body.F_Package_Name;
               begin
                  if not PN.Is_Null then
                     Push_Dotted_Reverse (W (PN.Text));
                  end if;
               end;

            when Ada_Subp_Decl
               | Ada_Subp_Body
               | Ada_Expr_Function
               | Ada_Abstract_Subp_Decl
               | Ada_Null_Subp_Decl
               | Ada_Generic_Subp_Decl
               | Ada_Subp_Renaming_Decl
               | Ada_Entry_Decl
               | Ada_Entry_Body =>
               declare
                  BD    : constant Basic_Decl := Cur.As_Basic_Decl;
                  C_BD  : Basic_Decl := BD;
                  SubpN : Defining_Name;
               begin
                  begin
                     declare
                        C : constant Basic_Decl :=
                          BD.P_Canonical_Part;
                     begin
                        if not C.Is_Null then
                           C_BD := C;
                        end if;
                     end;
                  exception
                     when Property_Error => null;
                  end;
                  SubpN := C_BD.P_Defining_Name;
                  if not SubpN.Is_Null then
                     declare
                        Tok : constant Name := Leaf_Defining_Token (SubpN);
                     begin
                        if not Tok.Is_Null then
                           Push_Ancestor
                             ((Name     => To_Unbounded_String (W (Tok.Text)),
                               Kind     => Method_Segment,
                               Overload => Compute_Overload_Index (C_BD)));
                        end if;
                     end;
                  end if;
               exception
                  when Property_Error => null;
               end;

            when Ada_Type_Decl
               | Ada_Subtype_Decl
               | Ada_Task_Type_Decl
               | Ada_Protected_Type_Decl
               | Ada_Single_Task_Decl
               | Ada_Single_Protected_Decl =>
               declare
                  TN : constant Defining_Name :=
                    Cur.As_Basic_Decl.P_Defining_Name;
               begin
                  if not TN.Is_Null then
                     declare
                        Tok : constant Name := Leaf_Defining_Token (TN);
                     begin
                        if not Tok.Is_Null then
                           Push_Ancestor
                             ((Name     => To_Unbounded_String (W (Tok.Text)),
                               Kind     => Type_Segment,
                               Overload => 0));
                        end if;
                     end;
                  end if;
               exception
                  when Property_Error => null;
               end;

            when others =>
               null;
         end case;

         Cur := Cur.Parent;
      end loop;

      declare
         Result : Segment_Vectors.Vector;
      begin
         for I in reverse 1 .. Count loop
            Result.Append (Ancestors (I));
         end loop;

         --  Append the entity's own segment(s)
         if Kind = Namespace then
            Append_Dotted_Namespaces (W (Canon_DN.Text), Result);
         else
            declare
               Tok      : constant Name := Leaf_Defining_Token (Canon_DN);
               Seg_Name : constant String :=
                 (if not Tok.Is_Null then W (Tok.Text) else W (Canon_DN.Text));
               Seg_Kind : constant Segment_Kind := Kind_To_Segment_Kind (Kind);
               Ovr      : constant Natural :=
                 (if Seg_Kind = Method_Segment
                  then Compute_Overload_Index (Decl)
                  else 0);
            begin
               Result.Append
                 ((Name     => To_Unbounded_String (Seg_Name),
                   Kind     => Seg_Kind,
                   Overload => Ovr));
            end;
         end if;

         return Result;
      end;
   end Build_Scope_Segments;

   ---------------------------------------------------------------------------
   --  Subprogram signature formatting (absorbed from LAL.Signatures)
   ---------------------------------------------------------------------------

   function Format_Params (Spec : Subp_Spec'Class) return String is
      Buf : Unbounded_String;
   begin
      if not Spec.F_Subp_Params.Is_Null then
         Append (Buf, " (");
         declare
            Params : constant Param_Spec_List :=
              Spec.F_Subp_Params.F_Params;
            First  : Boolean := True;
         begin
            for I in 1 .. Params.Children_Count loop
               declare
                  P : constant Param_Spec := Params.Child (I).As_Param_Spec;
               begin
                  if not First then
                     Append (Buf, "; ");
                  end if;
                  First := False;
                  declare
                     Names      : constant Defining_Name_List := P.F_Ids;
                     Name_First : Boolean := True;
                  begin
                     for J in 1 .. Names.Children_Count loop
                        if not Name_First then
                           Append (Buf, ", ");
                        end if;
                        Name_First := False;
                        Append (Buf, W (Names.Child (J).Text));
                     end loop;
                  end;
                  Append (Buf, " : ");
                  if P.F_Mode /= Ada_Mode_Default then
                     Append (Buf, W (P.F_Mode.Text) & " ");
                  end if;
                  if not P.F_Type_Expr.Is_Null then
                     Append (Buf, W (P.F_Type_Expr.Text));
                  end if;
               end;
            end loop;
         end;
         Append (Buf, ")");
      end if;
      if not Spec.F_Subp_Returns.Is_Null then
         Append (Buf, " return ");
         Append (Buf, W (Spec.F_Subp_Returns.Text));
      end if;
      return To_String (Buf);
   end Format_Params;

   function Format_Generic_Formals
     (Decl : Generic_Subp_Decl'Class) return String
   is
      Buf     : Unbounded_String;
      Formals : constant Ada_Node := Decl.F_Formal_Part.As_Ada_Node;
      First   : Boolean := True;
   begin
      if Formals.Is_Null then
         return "";
      end if;
      Append (Buf, "generic");
      for I in 1 .. Formals.Children_Count loop
         declare
            Child : constant Ada_Node := Formals.Child (I);
         begin
            if not Child.Is_Null then
               if not First then
                  Append (Buf, ";");
               end if;
               First := False;
               Append (Buf, " ");
               Append (Buf, W (Child.Text));
            end if;
         end;
      end loop;
      Append (Buf, " ");
      return To_String (Buf);
   end Format_Generic_Formals;

   function Subp_Kind_Prefix (Spec : Subp_Spec'Class) return String is
   begin
      if not Spec.F_Subp_Returns.Is_Null then
         return "function ";
      else
         return "procedure ";
      end if;
   end Subp_Kind_Prefix;

   function Extract_Signature (Decl : Basic_Decl) return Unbounded_String is
      function From_Spec
        (Spec   : Subp_Spec;
         Prefix : String) return Unbounded_String
      is
      begin
         if Spec.Is_Null or else Spec.F_Subp_Name.Is_Null then
            return Null_Unbounded_String;
         end if;
         return To_Unbounded_String
           (Prefix & W (Spec.F_Subp_Name.Text) & Format_Params (Spec));
      end From_Spec;
   begin
      if Decl.Is_Null then
         return Null_Unbounded_String;
      end if;

      case Decl.Kind is
         when Ada_Subp_Decl =>
            declare
               S : constant Subp_Spec := Decl.As_Subp_Decl.F_Subp_Spec;
            begin
               return From_Spec (S, Subp_Kind_Prefix (S));
            end;

         when Ada_Subp_Body =>
            declare
               S : constant Subp_Spec := Decl.As_Subp_Body.F_Subp_Spec;
            begin
               return From_Spec (S, Subp_Kind_Prefix (S));
            end;

         when Ada_Expr_Function =>
            return From_Spec
              (Decl.As_Expr_Function.F_Subp_Spec, "function ");

         when Ada_Abstract_Subp_Decl =>
            declare
               S : constant Subp_Spec :=
                 Decl.As_Abstract_Subp_Decl.F_Subp_Spec;
            begin
               return From_Spec (S, Subp_Kind_Prefix (S));
            end;

         when Ada_Null_Subp_Decl =>
            declare
               S : constant Subp_Spec := Decl.As_Null_Subp_Decl.F_Subp_Spec;
            begin
               return From_Spec (S, Subp_Kind_Prefix (S));
            end;

         when Ada_Subp_Renaming_Decl =>
            declare
               S : constant Subp_Spec :=
                 Decl.As_Subp_Renaming_Decl.F_Subp_Spec;
            begin
               return From_Spec (S, Subp_Kind_Prefix (S));
            end;

         when Ada_Generic_Subp_Decl =>
            declare
               GD    : constant Generic_Subp_Decl :=
                 Decl.As_Generic_Subp_Decl;
               Inner : constant Generic_Subp_Internal := GD.F_Subp_Decl;
            begin
               if not Inner.Is_Null then
                  declare
                     S : constant Subp_Spec := Inner.F_Subp_Spec;
                  begin
                     return From_Spec
                       (S,
                        Format_Generic_Formals (GD) & Subp_Kind_Prefix (S));
                  end;
               end if;
               return Null_Unbounded_String;
            end;

         when others =>
            return Null_Unbounded_String;
      end case;
   exception
      when Property_Error =>
         return Null_Unbounded_String;
   end Extract_Signature;

   ---------------------------------------------------------------------------
   --  Leading comment extraction (absorbed from LAL.Docs)
   ---------------------------------------------------------------------------

   function Strip_Comment_Prefix (Line : String) return String is
      S : constant String :=
        Ada.Strings.Fixed.Trim (Line, Ada.Strings.Both);
   begin
      if S'Length >= 3 and then S (S'First .. S'First + 2) = "---" then
         return Ada.Strings.Fixed.Trim
           (S (S'First + 3 .. S'Last), Ada.Strings.Left);
      elsif S'Length >= 3 and then S (S'First .. S'First + 2) = "--!" then
         return Ada.Strings.Fixed.Trim
           (S (S'First + 3 .. S'Last), Ada.Strings.Left);
      elsif S'Length >= 2 and then S (S'First .. S'First + 1) = "--" then
         return Ada.Strings.Fixed.Trim
           (S (S'First + 2 .. S'Last), Ada.Strings.Left);
      end if;
      return S;
   end Strip_Comment_Prefix;

   function Extract_Leading_Comment
     (Node : Ada_Node'Class) return Unbounded_String
   is
      Tok   : Token_Reference := Token_Start (Node);
      Lines : Unbounded_Vectors.Vector;
   begin
      if Tok = No_Token then
         return Null_Unbounded_String;
      end if;

      Tok := Previous (Tok);

      while Tok /= No_Token and then Is_Trivia (Tok) loop
         declare
            TD : constant Token_Data_Type := Data (Tok);
            TK : constant Token_Kind := Kind (TD);
         begin
            if TK = Ada_Comment then
               Lines.Append
                 (To_Unbounded_String (Strip_Comment_Prefix (W (Text (Tok)))));
            elsif TK = Ada_Whitespace then
               declare
                  WS       : constant String := W (Text (Tok));
                  NL_Count : Natural := 0;
               begin
                  for C of WS loop
                     if C = ASCII.LF then
                        NL_Count := NL_Count + 1;
                     end if;
                  end loop;
                  if NL_Count > 1 then
                     exit;
                  end if;
               end;
            else
               exit;
            end if;
         end;
         Tok := Previous (Tok);
      end loop;

      if Lines.Is_Empty then
         return Null_Unbounded_String;
      end if;

      declare
         Result : Unbounded_String;
      begin
         for I in reverse 1 .. Natural (Lines.Length) loop
            if I < Natural (Lines.Length) then
               Append (Result, ASCII.LF);
            end if;
            Append (Result, Lines (I));
         end loop;
         return Result;
      end;
   end Extract_Leading_Comment;

   function Should_Attach_Doc (Decl : Basic_Decl) return Boolean is
   begin
      if Decl.Is_Null then
         return False;
      end if;
      case Decl.Kind is
         when Ada_Subp_Decl
            | Ada_Subp_Body
            | Ada_Expr_Function
            | Ada_Abstract_Subp_Decl
            | Ada_Null_Subp_Decl
            | Ada_Subp_Renaming_Decl
            | Ada_Type_Decl
            | Ada_Subtype_Decl
            | Ada_Object_Decl
            | Ada_Component_Decl
            | Ada_Package_Decl
            | Ada_Package_Body
            | Ada_Generic_Package_Decl
            | Ada_Generic_Subp_Decl
            | Ada_Number_Decl
            | Ada_Exception_Decl
            | Ada_Package_Renaming_Decl
            | Ada_Generic_Package_Instantiation
            | Ada_Generic_Subp_Instantiation
            | Ada_Entry_Decl
            | Ada_Task_Type_Decl
            | Ada_Protected_Type_Decl
            | Ada_Single_Task_Decl
            | Ada_Single_Protected_Decl =>
            return True;
         when others =>
            return False;
      end case;
   end Should_Attach_Doc;

   ---------------------------------------------------------------------------
   --  GNAT runtime path detection
   ---------------------------------------------------------------------------

   function Is_Standard_Unit (Unit : Analysis_Unit) return Boolean is
      FN : constant String :=
        (if Unit /= No_Analysis_Unit then Unit.Get_Filename else "");
   begin
      if FN'Length = 0
        or else FN = "__standard"
        or else FN = "<standard>"
      then
         return True;
      end if;
      declare
         Norm : constant String := SCIP_Ada.Project.Normalize_Path (FN);
      begin
         return Norm'Length >= 11
           and then Norm (Norm'Last - 10 .. Norm'Last) = "/__standard";
      end;
   end Is_Standard_Unit;

   ---------------------------------------------------------------------------
   --  Analyze_Project — main public entry point
   ---------------------------------------------------------------------------

   function Analyze_Project
     (Project_Path : String;
      Source_Files : SCIP_Ada.Project.String_Vectors.Vector;
      Project_Root : String;
      Verbose      : Boolean := False)
      return SCIP_Ada.LAL.Types.Semantic_Model
   is
      Model        : Semantic_Model;
      Project_Set  : String_Sets.Map;
      Runtime_Files : String_Sets.Map;
      Norm_Root    : constant String :=
        SCIP_Ada.Project.Normalize_Path (Project_Root);
      Ctx          : constant Analysis_Context :=
        Create_Analysis_Context
          (Project_Path, Source_Files, Verbose, Runtime_Files);
      Analyzed_Files : Natural := 0;
      Has_Definition : Boolean := False;

      --  Ensure an Entity_Info exists in Model.Entities for Canon_DN and
      --  return its canonical entity key (empty string if Canon_DN invalid).
      function Ensure_Entity (Canon_DN : Defining_Name) return String is
      begin
         if Canon_DN.Is_Null then
            return "";
         end if;

         declare
            U        : constant Analysis_Unit := Canon_DN.Unit;
            Raw_File : constant String :=
              (if U /= No_Analysis_Unit then U.Get_Filename else "");
            Tok      : constant Name := Leaf_Defining_Token (Canon_DN);
            Loc_Node : constant Ada_Node :=
              (if not Tok.Is_Null then Tok.As_Ada_Node
               else Canon_DN.As_Ada_Node);
            SR       : constant Source_Location_Range := Loc_Node.Sloc_Range;
            Line     : constant Positive :=
              (if SR.Start_Line >= 1 then Positive (SR.Start_Line) else 1);
            Col      : constant Positive :=
              (if SR.Start_Column >= 1 then Positive (SR.Start_Column) else 1);

            Is_Std   : constant Boolean := Is_Standard_Unit (U);
            Norm_File : constant String :=
              (if Is_Std then "__standard"
               else SCIP_Ada.Project.Normalize_Path (Raw_File));
            Rel_File  : constant String :=
              (if Is_Std then "__standard"
               elsif Project_Set.Contains (Norm_File) then
                 SCIP_Ada.Project.To_Project_Relative (Norm_Root, Norm_File)
               else Norm_File);
            Is_Ext    : constant Boolean :=
              Is_Std or else not Project_Set.Contains (Norm_File);
            Key       : constant String :=
              Make_Entity_Key (Rel_File, Line, Col);
         begin
            if Model.Entities.Contains (Key) then
               return Key;
            end if;

            declare
               Decl       : constant Basic_Decl := Canon_DN.P_Basic_Decl;
               Name_Str   : constant String :=
                 (if not Tok.Is_Null then W (Tok.Text)
                  else W (Canon_DN.Text));
               Kind       : SCIP_Symbol_Kind;
               Disp_Name  : Unbounded_String;
               Ent        : Entity_Info;
            begin
               if Name_Str'Length = 0 then
                  return "";
               end if;
               Classify_Decl (Decl, Name_Str, Kind, Disp_Name);

               Ent.Key          := To_Unbounded_String (Key);
               Ent.Name         := To_Unbounded_String (Name_Str);
               Ent.Segments     := Build_Scope_Segments (Canon_DN, Decl, Kind);
               Ent.Source_Path  := To_Unbounded_String (Rel_File);
               Ent.Line         := Line;
               Ent.Column       := Col;
               Ent.Kind         := Kind;
               Ent.Is_External  := Is_Ext;
               Ent.Is_Local     := (if Is_Ext then False
                                    else Is_Local_Decl (Decl));
               Ent.Display_Name := Disp_Name;

               if Is_Std then
                  Ent.External_Manager := To_Unbounded_String ("gnat");
                  Ent.External_Package := To_Unbounded_String ("standard");
               elsif Is_Ext and then Runtime_Files.Contains (Norm_File) then
                  Ent.External_Manager := To_Unbounded_String ("gnat");
                  Ent.External_Package := To_Unbounded_String ("ada_runtime");
               end if;

               Ent.Signature := Extract_Signature (Decl);
               if Should_Attach_Doc (Decl) then
                  Ent.Documentation := Extract_Leading_Comment (Decl);
               end if;

               Model.Entities.Insert (Key, Ent);
               return Key;
            end;
         end;
      exception
            when Property_Error =>
            return "";
      end Ensure_Entity;

      --  Append a relationship onto Entity Key if not already recorded.
      procedure Attach_Relationship
        (Entity_Key : String;
         Rel        : Relationship_Info)
      is
         use Entity_Maps;
         C : constant Cursor := Model.Entities.Find (Entity_Key);
      begin
         if C = No_Element then
            return;
         end if;
         declare
            Ent : Entity_Info := Element (C);
         begin
            for Existing of Ent.Relationships loop
               if Existing.Target_Key = Rel.Target_Key
                 and then Existing.Fallback_Target = Rel.Fallback_Target
                 and then Existing.Kind = Rel.Kind
               then
                  return;
               end if;
            end loop;
            Ent.Relationships.Append (Rel);
            Model.Entities.Replace_Element (C, Ent);
         end;
      end Attach_Relationship;

      --  Collect relationships for a declaration node (derived types,
      --  implemented interfaces, overriding subprograms).
      procedure Collect_Decl_Relationships
        (Decl       : Basic_Decl;
         Entity_Key : String)
      is
      begin
         if Decl.Is_Null or else Entity_Key'Length = 0 then
            return;
         end if;

         case Decl.Kind is
            when Ada_Type_Decl =>
               declare
                  TD  : constant Type_Decl := Decl.As_Type_Decl;
                  Def : constant Type_Def := TD.F_Type_Def;
               begin
                  if not Def.Is_Null
                    and then Def.Kind = Ada_Derived_Type_Def
                  then
                     declare
                        DTD    : constant Derived_Type_Def :=
                          Def.As_Derived_Type_Def;
                        Parent : constant Subtype_Indication :=
                          DTD.F_Subtype_Indication;
                     begin
                        if not Parent.Is_Null
                          and then not Parent.F_Name.Is_Null
                        then
                           declare
                              T_Key : Unbounded_String :=
                                Null_Unbounded_String;
                           begin
                              begin
                                 declare
                                    Target_DN : constant Defining_Name :=
                                      Canonicalize_Defining_Name
                                        (Parent.F_Name
                                           .P_Referenced_Defining_Name
                                             (Imprecise_Fallback => False));
                                    K : constant String :=
                                      Ensure_Entity (Target_DN);
                                 begin
                                    if K'Length > 0 then
                                       T_Key := To_Unbounded_String (K);
                                    end if;
                                 end;
                              exception
                                 when Property_Error => null;
                              end;

                              Attach_Relationship
                                (Entity_Key,
                                 (Target_Key         => T_Key,
                                  Fallback_Target    =>
                                    To_Unbounded_String
                                      (W (Parent.F_Name.Text)),
                                  Kind               => Extends,
                                  Is_Implementation  => False,
                                  Is_Type_Definition => True));
                           end;
                        end if;

                        for I in 1 .. DTD.F_Interfaces.Children_Count loop
                           declare
                              Iface : constant Ada_Node :=
                                DTD.F_Interfaces.Child (I);
                           begin
                              if not Iface.Is_Null then
                                 declare
                                    T_Key : Unbounded_String :=
                                      Null_Unbounded_String;
                                 begin
                                    begin
                                       declare
                                          Target_DN : constant Defining_Name :=
                                            Canonicalize_Defining_Name
                                              (Iface.As_Name
                                                 .P_Referenced_Defining_Name
                                                   (Imprecise_Fallback =>
                                                      False));
                                          K : constant String :=
                                            Ensure_Entity (Target_DN);
                                       begin
                                          if K'Length > 0 then
                                             T_Key := To_Unbounded_String (K);
                                          end if;
                                       end;
                                    exception
                                       when Property_Error => null;
                                    end;

                                    Attach_Relationship
                                      (Entity_Key,
                                       (Target_Key         => T_Key,
                                        Fallback_Target    =>
                                          To_Unbounded_String (W (Iface.Text)),
                                        Kind               => Implements,
                                        Is_Implementation  => False,
                                        Is_Type_Definition => True));
                                 end;
                              end if;
                           end;
                        end loop;
                     end;
                  end if;
               end;

            when Ada_Subp_Decl
               | Ada_Subp_Body
               | Ada_Expr_Function
               | Ada_Abstract_Subp_Decl
               | Ada_Null_Subp_Decl =>
               begin
                  declare
                     Self_Canon : Basic_Decl := Decl;
                     Bases      : constant Basic_Decl_Array :=
                       Decl.P_Base_Subp_Declarations;
                  begin
                     begin
                        declare
                           C : constant Basic_Decl :=
                             Decl.P_Canonical_Part
                               (Imprecise_Fallback => False);
                        begin
                           if not C.Is_Null then
                              Self_Canon := C;
                           end if;
                        end;
                     exception
                        when Property_Error => null;
                     end;

                     for B of Bases loop
                        declare
                           B_Canon : Basic_Decl := B;
                        begin
                           begin
                              declare
                                 C : constant Basic_Decl :=
                                   B.P_Canonical_Part
                                     (Imprecise_Fallback => False);
                              begin
                                 if not C.Is_Null then
                                    B_Canon := C;
                                 end if;
                              end;
                           exception
                              when Property_Error => null;
                           end;

                           if B_Canon /= Self_Canon then
                              declare
                                 Base_DN : constant Defining_Name :=
                                   Canonicalize_Defining_Name
                                     (B_Canon.P_Defining_Name);
                                 Base_Key : constant String :=
                                   Ensure_Entity (Base_DN);
                              begin
                                 if Base_Key'Length > 0
                                   and then Base_Key /= Entity_Key
                                 then
                                    Attach_Relationship
                                      (Entity_Key,
                                       (Target_Key         =>
                                          To_Unbounded_String (Base_Key),
                                        Fallback_Target    =>
                                          Null_Unbounded_String,
                                        Kind               => Overrides,
                                        Is_Implementation  => True,
                                        Is_Type_Definition => False));
                                 end if;
                              end;
                           end if;
                        end;
                     end loop;
                  end;
               exception
                  when Property_Error => null;
               end;

            when others =>
               null;
         end case;
      exception
         when Property_Error =>
            null;
      end Collect_Decl_Relationships;

      --  Check if Node is inside a With_Clause
      function Is_In_With_Clause (Node : Ada_Node'Class) return Boolean is
         Cur : Ada_Node := Node.Parent;
      begin
         while not Cur.Is_Null loop
            if Cur.Kind = Ada_With_Clause then
               return True;
            end if;
            if Cur.Kind = Ada_Compilation_Unit then
               return False;
            end if;
            Cur := Cur.Parent;
         end loop;
         return False;
      end Is_In_With_Clause;

      --  Check if a leaf Name node should be skipped for reference resolution
      function Should_Skip_Name_Ref (N : Name) return Boolean is
         P : constant Ada_Node := N.Parent;
      begin
         if P.Is_Null then
            return False;
         end if;

         --  Skip attribute designator (e.g. 'Image, 'Range, 'Class)
         if P.Kind = Ada_Attribute_Ref
           and then N.Kind = Ada_Identifier
           and then P.As_Attribute_Ref.F_Attribute = N.As_Identifier
         then
            return True;
         end if;

         --  Skip pragma name (pragma Inline (...)) — pragma args still resolve
         if P.Kind = Ada_Pragma_Node
           and then N.Kind = Ada_Identifier
           and then P.As_Pragma_Node.F_Id = N.As_Identifier
         then
            return True;
         end if;

         --  Skip aspect identifier (with Pre => ...)
         if P.Kind = Ada_Aspect_Assoc
           and then P.As_Aspect_Assoc.F_Id = N
         then
            return True;
         end if;

         return False;
      end Should_Skip_Name_Ref;

      --  Check if a String_Literal is used as an operator designator/call
      --  rather than an ordinary string value.
      function Is_Operator_Ref (N : Name) return Boolean is
         P : constant Ada_Node := N.Parent;
      begin
         if P.Is_Null then
            return False;
         end if;
         case P.Kind is
            when Ada_Dotted_Name =>
               return P.As_Dotted_Name.F_Suffix = N;
            when Ada_Call_Expr =>
               return P.As_Call_Expr.F_Name = N;
            when Ada_Subp_Renaming_Decl =>
               return True;
            when others =>
               return False;
         end case;
      end Is_Operator_Ref;

      --  Walk one Analysis_Unit AST and populate Entities and Occurrences.
      procedure Walk_Unit
        (Unit          : Analysis_Unit;
         Rel_Path      : String;
         Fail_Count    : in out Natural)
      is
         Seen_Locs : String_Sets.Map;

         --  A statement list can share its first call's start coordinates.
         function Same_Node (Left, Right : Ada_Node) return Boolean is
           (Libadalang.Analysis."="
              (Ada_Node'Class (Left), Ada_Node'Class (Right)));

         package Node_Sets is new Ada.Containers.Hashed_Sets
           (Element_Type        => Ada_Node,
            Hash                => Libadalang.Analysis.Hash,
            Equivalent_Elements => Same_Node);

         Uncertain_Contexts : Node_Sets.Set;

         procedure Record_Occurrence
           (Node       : Ada_Node'Class;
            Role       : Natural;
            Entity_Key : String)
         is
            SR   : constant Source_Location_Range := Node.Sloc_Range;
            Len  : constant Natural := Token_Length (Node);
         begin
            if Entity_Key'Length = 0
              or else SR.Start_Line < 1
              or else SR.Start_Column < 1
              or else Len = 0
            then
               return;
            end if;

            declare
               Line    : constant Positive := Positive (SR.Start_Line);
               Col     : constant Positive := Positive (SR.Start_Column);
               Loc_Key : constant String :=
                 Make_Entity_Key (Rel_Path, Line, Col) & ":" & Entity_Key;
            begin
               if Seen_Locs.Contains (Loc_Key) then
                  return;
               end if;
               Seen_Locs.Insert (Loc_Key, True);

               Model.Occurrences.Append
                 ((Source_Path => To_Unbounded_String (Rel_Path),
                   Line        => Line,
                   Column      => Col,
                   Name_Length => Len,
                   Role        => Role,
                   Entity_Key  => To_Unbounded_String (Entity_Key)));
            end;
         end Record_Occurrence;

         --  LAL may select a first solution for illegal ambiguous code.
         --  Only independent type evidence can rule out a competing profile;
         --  unsupported expressions remain possible, never incompatible.
         function Call_Is_Uncertain
           (N : Name; Selected : Defining_Name) return Boolean
         is
            Call_Name : Name := N;
            Call : Call_Expr := No_Call_Expr;
            Args : Ada_Node := No_Ada_Node;
            Arg_Count : Natural := 0;
            Op_Args : Expr_Array (1 .. 2) := (others => No_Expr);
            Is_Op_Call : Boolean := False;
            Op_Root : Expr := No_Expr;
            Receiver : Expr := No_Expr;
            Seen : String_Sets.Map;
            Unkeyed : Boolean := False;

            type Evidence_Kind is
              (Unknown_Type, Known_Type, Integer_Literal, Real_Literal,
               String_Value, Character_Value, Null_Value);
            type Type_Evidence is record
               Kind : Evidence_Kind := Unknown_Type;
               Typ : Base_Type_Decl := No_Base_Type_Decl;
            end record;
            type Evidence_Array is array (Positive range <>) of Type_Evidence;

            function Known (Typ : Base_Type_Decl) return Type_Evidence is
              (if Typ.Is_Null then (others => <>)
               else (Kind => Known_Type, Typ => Typ));

            function Evidence
              (Actual : Expr; Depth : Natural := 0) return Type_Evidence;

            function Could_Match
              (Actual : Type_Evidence; Formal : Base_Type_Decl) return Boolean
            is
            begin
               if Formal.Is_Null then
                  return True;
               end if;
               case Actual.Kind is
                  when Unknown_Type =>
                     return True;
                  when Known_Type =>
                     if Actual.Typ.Kind = Ada_Classwide_Type_Decl then
                        return Actual.Typ.P_Specific_Type.P_Matching_Type
                          (Formal);
                     end if;
                     return Actual.Typ.P_Matching_Type (Formal);
                  when Integer_Literal =>
                     return Formal.P_Is_Int_Type;
                  when Real_Literal =>
                     return Formal.P_Is_Real_Type;
                  when String_Value =>
                     return Formal.P_Is_Array_Type
                       and then Formal.P_Comp_Type.P_Is_Char_Type;
                  when Character_Value =>
                     return Formal.P_Is_Char_Type;
                  when Null_Value =>
                     return Formal.P_Is_Access_Type;
               end case;
            exception
               when Property_Error =>
                  return True;
            end Could_Match;

            function Candidate_Decl (Node : Ada_Node) return Basic_Decl is
              (if Node.Is_Null then No_Basic_Decl
               elsif Node.Kind = Ada_Defining_Name
               then Node.As_Defining_Name.P_Basic_Decl
               elsif Node.Kind in Ada_Basic_Decl then Node.As_Basic_Decl
               else No_Basic_Decl);

            function Visible_Candidates (Node : Name) return Ada_Node_Array is
               package Node_Vectors is new Ada.Containers.Vectors
                 (Index_Type => Positive, Element_Type => Ada_Node);
               Nodes : Node_Vectors.Vector;
            begin
               if Node.Kind not in Ada_Op then
                  return Node.P_Matching_Nodes;
               end if;
               --  Infix Op nodes have no P_Matching_Nodes entries. Completion
               --  exposes all visible explicit operator declarations here.
               declare
                  Items : constant Completion_Item_Iterator := Node.P_Complete;
                  Item : Completion_Item;
               begin
                  while Next (Items, Item) loop
                     declare
                        D : constant Basic_Decl := Basic_Decl (Decl (Item));
                     begin
                        if Is_Visible (Item) and then not D.Is_Null
                          and then Decl_Relative_Name_Lower (D) =
                            """" & W (Node.Text) & """"
                        then
                           Nodes.Append (D.As_Ada_Node);
                        end if;
                     end;
                  end loop;
               end;
               declare
                  Result : Ada_Node_Array (1 .. Natural (Nodes.Length));
               begin
                  for I in Result'Range loop
                     Result (I) := Nodes (I);
                  end loop;
                  return Result;
               end;
            end Visible_Candidates;

            function Entity_Key (DN : Defining_Name) return String is
               Canon : constant Defining_Name :=
                 Canonicalize_Defining_Name (DN);
            begin
               if Canon.Is_Null then
                  return "";
               end if;
               declare
                  SR : constant Source_Location_Range := Canon.Sloc_Range;
               begin
                  return Make_Entity_Key
                    (Canon.Unit.Get_Filename, Positive (SR.Start_Line),
                     Positive (SR.Start_Column));
               end;
            end Entity_Key;

            function Evidence
              (Actual : Expr; Depth : Natural := 0) return Type_Evidence
            is
               Result : Base_Type_Decl := No_Base_Type_Decl;
               Conflicting : Boolean := False;

               procedure Include_Result (Typ : Base_Type_Decl) is
               begin
                  if Typ.Is_Null then
                     Conflicting := True;
                  elsif Result.Is_Null then
                     Result := Typ;
                  elsif Result.P_Canonical_Type /= Typ.P_Canonical_Type then
                     Conflicting := True;
                  end if;
               end Include_Result;

               function Operator_Evidence
                 (Operator : Name; Proofs : Evidence_Array)
                  return Type_Evidence
               is
                  Anchor : Base_Type_Decl := No_Base_Type_Decl;
                  Builtin : Base_Type_Decl := No_Base_Type_Decl;
                  Candidates : constant Ada_Node_Array :=
                    Visible_Candidates (Operator);
               begin
                  for I in Proofs'Range loop
                     if Anchor.Is_Null
                       and then Proofs (I).Kind = Known_Type
                     then
                        Anchor := Proofs (I).Typ;
                     end if;
                  end loop;
                  --  Without an independently typed operand, the expected
                  --  type may select any implicit numeric/string operator.
                  if Anchor.Is_Null then
                     if Operator.Kind = Ada_Op_Concat
                       and then Candidates'Length = 0
                       and then
                         (for all Proof of Proofs =>
                            Proof.Kind in String_Value | Character_Value)
                     then
                        return (Kind => String_Value, others => <>);
                     end if;
                     return (others => <>);
                  end if;
                  case Operator.Kind is
                     when Ada_Op_Eq | Ada_Op_Neq | Ada_Op_Lt | Ada_Op_Lte
                        | Ada_Op_Gt | Ada_Op_Gte =>
                        Builtin := Actual.P_Bool_Type;
                     when Ada_Op_Concat =>
                        for Proof of Proofs loop
                           if Proof.Kind = Known_Type
                             and then Proof.Typ.P_Is_Array_Type
                           then
                              Builtin := Proof.Typ;
                           end if;
                        end loop;
                        if Builtin.Is_Null then
                           return (others => <>);
                        end if;
                     when Ada_Op_Plus | Ada_Op_Minus | Ada_Op_Mult
                        | Ada_Op_Div | Ada_Op_Mod | Ada_Op_Rem
                        | Ada_Op_Abs =>
                        if Anchor.P_Is_Fixed_Point then
                           return (others => <>);
                        elsif Anchor.P_Is_Int_Type
                          or else Anchor.P_Is_Float_Type
                        then
                           Builtin := Anchor;
                        end if;
                     when others =>
                        --  This bound cannot exclude any caller overload.
                        return (others => <>);
                  end case;
                  if not Builtin.Is_Null then
                     declare
                        Possible : Boolean := True;
                     begin
                        if Operator.Kind = Ada_Op_Concat then
                           declare
                              Component : constant Base_Type_Decl :=
                                Builtin.P_Comp_Type;
                           begin
                              Possible :=
                                (Could_Match (Proofs (1), Builtin)
                                 and then
                                   (Could_Match (Proofs (2), Builtin)
                                    or else
                                      Could_Match (Proofs (2), Component)))
                                or else
                                  (Could_Match (Proofs (1), Component)
                                   and then
                                     Could_Match (Proofs (2), Builtin));
                           end;
                        else
                           for Proof of Proofs loop
                              Possible := Possible
                                and then Could_Match (Proof, Anchor);
                           end loop;
                        end if;
                        if Possible then
                           Include_Result (Builtin);
                        end if;
                     end;
                  end if;
                  for Node of Candidates loop
                     declare
                        Decl : constant Basic_Decl := Candidate_Decl (Node);
                        Spec : constant Base_Subp_Spec :=
                          (if Decl.Is_Null then No_Base_Subp_Spec
                           else Decl.P_Subp_Spec_Or_Null);
                        Possible : Boolean := True;
                     begin
                        if Spec.Is_Null then
                           return (others => <>);
                        end if;
                        declare
                           Types : constant Base_Type_Decl_Array :=
                             Spec.P_Param_Types;
                        begin
                           if Types'Length /= Proofs'Length then
                              Possible := False;
                           else
                              for I in Types'Range loop
                                 Possible := Possible and then
                                   Could_Match (Proofs (I), Types (I));
                              end loop;
                           end if;
                        end;
                        if Possible then
                           Include_Result (Spec.P_Return_Type);
                        end if;
                     end;
                  end loop;
                  return
                    (if Conflicting then (others => <>) else Known (Result));
               end Operator_Evidence;
            begin
               if Actual.Is_Null or else Depth >= 16 then
                  return (others => <>);
               end if;
               case Actual.Kind is
                  when Ada_Int_Literal =>
                     return (Kind => Integer_Literal, others => <>);
                  when Ada_Real_Literal =>
                     return (Kind => Real_Literal, others => <>);
                  when Ada_String_Literal =>
                     return (Kind => String_Value, others => <>);
                  when Ada_Char_Literal =>
                     return (Kind => Character_Value, others => <>);
                  when Ada_Null_Literal =>
                     return (Kind => Null_Value, others => <>);
                  when Ada_Paren_Expr =>
                     return Evidence
                       (Actual.As_Paren_Expr.F_Expr, Depth + 1);
                  when Ada_Qual_Expr =>
                     return Known
                       (Actual.As_Qual_Expr.F_Prefix.P_Name_Designated_Type);
                  when Ada_Bin_Op | Ada_Relation_Op =>
                     return Operator_Evidence
                       (Actual.As_Bin_Op.F_Op.As_Name,
                        (1 => Evidence
                           (Actual.As_Bin_Op.F_Left, Depth + 1),
                         2 => Evidence
                           (Actual.As_Bin_Op.F_Right, Depth + 1)));
                  when Ada_Un_Op =>
                     return Operator_Evidence
                       (Actual.As_Un_Op.F_Op.As_Name,
                        (1 => Evidence
                           (Actual.As_Un_Op.F_Expr, Depth + 1)));
                  when Ada_Concat_Op =>
                     declare
                        Concat : constant Concat_Op := Actual.As_Concat_Op;
                        Proof : Type_Evidence := Evidence
                          (Concat.F_First_Operand, Depth + 1);
                     begin
                        for Part of Concat.F_Other_Operands loop
                           Proof := Operator_Evidence
                             (Part.F_Operator.As_Name,
                              (1 => Proof,
                               2 => Evidence (Part.F_Operand, Depth + 1)));
                        end loop;
                        return Proof;
                     end;
                  when Ada_Attribute_Ref =>
                     declare
                        Attr : constant String := To_Lower
                          (W (Actual.As_Attribute_Ref.F_Attribute.Text));
                     begin
                        if Attr = "image" then
                           return Known (Actual.P_Std_String_Type);
                        elsif Attr = "wide_image" then
                           return Known (Actual.P_Std_Wide_String_Type);
                        elsif Attr = "wide_wide_image" then
                           return Known (Actual.P_Std_Wide_Wide_String_Type);
                        end if;
                        return (others => <>);
                     end;
                  when Ada_Cond_Expr =>
                     declare
                        Branches : constant Expr_Array :=
                          Actual.As_Cond_Expr.P_Dependent_Exprs;
                        Proofs : array (Branches'Range) of Type_Evidence;
                        Anchor : Base_Type_Decl := No_Base_Type_Decl;
                     begin
                        for I in Branches'Range loop
                           Proofs (I) := Evidence (Branches (I), Depth + 1);
                           if Proofs (I).Kind = Known_Type then
                              Anchor := Proofs (I).Typ;
                           end if;
                        end loop;
                        if not Anchor.Is_Null then
                           for Proof of Proofs loop
                              if not Could_Match (Proof, Anchor) then
                                 return (others => <>);
                              end if;
                           end loop;
                        end if;
                        return Known (Anchor);
                     end;
                  when Ada_Call_Expr =>
                     declare
                        Prefix : constant Name :=
                          Actual.As_Call_Expr.F_Name;
                        Typ : constant Base_Type_Decl :=
                          Prefix.P_Name_Designated_Type;
                     begin
                        if not Typ.Is_Null then
                           return Known (Typ);
                        end if;
                        for Node of Prefix.P_Matching_Nodes loop
                           declare
                              Decl : constant Basic_Decl :=
                                Candidate_Decl (Node);
                              Spec : constant Base_Subp_Spec :=
                                (if Decl.Is_Null then No_Base_Subp_Spec
                                 else Decl.P_Subp_Spec_Or_Null);
                           begin
                              if Spec.Is_Null then
                                 return (others => <>);
                              end if;
                              Include_Result (Spec.P_Return_Type);
                           end;
                        end loop;
                        return
                          (if Conflicting then (others => <>)
                           else Known (Result));
                     end;
                  when Ada_Identifier | Ada_Dotted_Name =>
                     declare
                        Nodes : constant Ada_Node_Array :=
                          Actual.P_Matching_Nodes;
                     begin
                        if Nodes'Length = 1 then
                           declare
                              Decl : constant Basic_Decl :=
                                Candidate_Decl (Nodes (Nodes'First));
                              Typ : constant Type_Expr :=
                                (if Decl.Is_Null then No_Type_Expr
                                 else Decl.P_Type_Expression);
                           begin
                              if not Typ.Is_Null then
                                 return Known (Typ.P_Designated_Type_Decl);
                              elsif not Decl.Is_Null
                                and then Decl.Kind = Ada_Enum_Literal_Decl
                              then
                                 return Known (Actual.P_Expression_Type);
                              end if;
                           end;
                        end if;
                        return (others => <>);
                     end;
                  when others =>
                     return (others => <>);
               end case;
            exception
               when Property_Error =>
                  return (others => <>);
            end Evidence;

            function Expected_Context (Node : Expr) return Type_Evidence is
               Parent : Ada_Node := Node.Parent;
            begin
               if Parent.Is_Null then
                  return (others => <>);
               end if;
               case Parent.Kind is
                  when Ada_Object_Decl =>
                     if not Parent.As_Object_Decl.F_Type_Expr.Is_Null then
                        return Known
                          (Parent.As_Object_Decl.F_Type_Expr
                             .P_Designated_Type_Decl);
                     end if;
                  when Ada_Assign_Stmt =>
                     return Evidence
                       (Parent.As_Assign_Stmt.F_Dest.As_Expr);
                  when Ada_Qual_Expr =>
                     return Known
                       (Parent.As_Qual_Expr.F_Prefix.P_Name_Designated_Type);
                  when Ada_Return_Stmt =>
                     while not Parent.Is_Null loop
                        if Parent.Kind in Ada_Subp_Body | Ada_Expr_Function
                        then
                           return Known
                             (Parent.As_Basic_Decl.P_Subp_Spec_Or_Null
                                .P_Return_Type);
                        end if;
                        Parent := Parent.Parent;
                     end loop;
                  when others =>
                     null;
               end case;
               return (others => <>);
            exception
               when Property_Error =>
                  return (others => <>);
            end Expected_Context;
         begin
            while not Call_Name.Parent.Is_Null
              and then Call_Name.Parent.Kind = Ada_Dotted_Name
              and then Call_Name.Parent.As_Dotted_Name.F_Suffix = Call_Name
            loop
               Call_Name := Call_Name.Parent.As_Name;
            end loop;
            if N.Kind in Ada_Op and then not N.Parent.Is_Null
              and then N.Parent.Kind in
                Ada_Bin_Op | Ada_Relation_Op
            then
               Is_Op_Call := True;
               Op_Root := N.Parent.As_Expr;
               Arg_Count := 2;
               Op_Args (1) := N.Parent.As_Bin_Op.F_Left;
               Op_Args (2) := N.Parent.As_Bin_Op.F_Right;
            elsif N.Kind in Ada_Op and then not N.Parent.Is_Null
              and then N.Parent.Kind = Ada_Un_Op
            then
               Is_Op_Call := True;
               Op_Root := N.Parent.As_Expr;
               Arg_Count := 1;
               Op_Args (1) := N.Parent.As_Un_Op.F_Expr;
            elsif N.Kind = Ada_Op_Concat and then not N.Parent.Is_Null
              and then N.Parent.Kind = Ada_Concat_Operand
              and then not N.Parent.Parent.Is_Null
              and then not N.Parent.Parent.Parent.Is_Null
              and then N.Parent.Parent.Parent.Kind = Ada_Concat_Op
            then
               Op_Root := N.Parent.Parent.Parent.As_Expr;
               if Op_Root.As_Concat_Op.F_Other_Operands.Children_Count /= 1
               then
                  return True;
               end if;
               Is_Op_Call := True;
               Arg_Count := 2;
               Op_Args (1) := Op_Root.As_Concat_Op.F_First_Operand;
               Op_Args (2) := N.Parent.As_Concat_Operand.F_Operand;
            elsif not Call_Name.Parent.Is_Null
              and then Call_Name.Parent.Kind = Ada_Call_Expr
              and then Call_Name.Parent.As_Call_Expr.F_Name = Call_Name
            then
               Call := Call_Name.Parent.As_Call_Expr;
               Args := Call.F_Suffix;
               if Args.Is_Null or else Args.Kind /= Ada_Assoc_List then
                  return False;
               end if;
               Arg_Count := Args.Children_Count;
            elsif not Call_Name.P_Is_Call then
               return False;
            end if;
            if not Is_Op_Call and then Call_Name.Kind = Ada_Dotted_Name
              and then Call_Name.P_Is_Dot_Call
            then
               Receiver := Call_Name.As_Dotted_Name.F_Prefix.As_Expr;
               Arg_Count := Arg_Count + 1;
            end if;
            declare
               Candidates : constant Ada_Node_Array :=
                 Visible_Candidates (Call_Name);
               Expected : constant Type_Evidence :=
                 (if Is_Op_Call then Expected_Context (Op_Root)
                  elsif Call.Is_Null
                  then Expected_Context (Call_Name.As_Expr)
                  else Expected_Context (Call.As_Expr));
            begin
               if Candidates'Length = 1 then
                  return False;
               end if;
               for Candidate of Candidates loop
                  declare
                     Decl : constant Basic_Decl := Candidate_Decl (Candidate);
                     Spec : constant Base_Subp_Spec :=
                       (if Decl.Is_Null then No_Base_Subp_Spec
                        else Decl.P_Subp_Spec_Or_Null);
                     Possible : Boolean := True;
                  begin
                     if Decl.Is_Null or else Spec.Is_Null then
                        Unkeyed := True;
                     elsif not Decl.P_Is_Predefined_Operator then
                        Possible :=
                          Arg_Count >= Spec.P_Nb_Min_Params
                          and then Arg_Count <= Spec.P_Nb_Max_Params;
                     else
                        Possible := False;
                     end if;
                     if Possible and then not Spec.Is_Null then
                        declare
                           Types : constant Base_Type_Decl_Array :=
                             Spec.P_Param_Types;
                           Names : constant Defining_Name_Array :=
                             Spec.P_Formal_Params;
                           Return_Type : constant Base_Type_Decl :=
                             Spec.P_Return_Type;
                        begin
                           if not Return_Type.Is_Null
                             and then Expected.Kind = Known_Type
                           then
                              Possible := Could_Match
                                (Known (Return_Type), Expected.Typ);
                           end if;
                           for I in 1 .. Arg_Count loop
                              exit when not Possible;
                              declare
                                 Value : Expr := No_Expr;
                                 Designator : Ada_Node := No_Ada_Node;
                                 Param : Natural := I;
                                 Actual_Index : Natural := I;
                              begin
                                 if Is_Op_Call then
                                    Value := Op_Args (I);
                                 elsif not Receiver.Is_Null and then I = 1 then
                                    Value := Receiver;
                                 else
                                    if not Receiver.Is_Null then
                                       Actual_Index := I - 1;
                                    end if;
                                    declare
                                       Arg : constant Param_Assoc :=
                                         Args.Child (Actual_Index)
                                           .As_Param_Assoc;
                                    begin
                                       Value := Arg.F_R_Expr;
                                       Designator := Arg.F_Designator;
                                    end;
                                 end if;
                                 if not Designator.Is_Null then
                                    Param := 0;
                                    for J in Names'Range loop
                                       if Names (J).F_Name.P_Name_Matches
                                         (Designator.As_Name)
                                       then
                                          Param := J;
                                          exit;
                                       end if;
                                    end loop;
                                 end if;
                                 if Param = 0 then
                                    Possible := False;
                                 elsif Param in Types'Range then
                                    Possible := Could_Match
                                      (Evidence (Value), Types (Param));
                                 else
                                    Unkeyed := True;
                                 end if;
                              end;
                           end loop;
                        end;
                     end if;
                     if Possible and then not Decl.Is_Null then
                        declare
                           Key : constant String :=
                             Entity_Key (Decl.P_Defining_Name);
                        begin
                           if Key'Length = 0 then
                              Unkeyed := True;
                           else
                              Seen.Include (Key, True);
                           end if;
                        end;
                     end if;
                  end;
               end loop;
            end;
            return Unkeyed or else Natural (Seen.Length) /= 1
              or else not Seen.Contains (Entity_Key (Selected));
         exception
            when Property_Error =>
               return True;
         end Call_Is_Uncertain;

         --  Resolve a leaf Name node to its target Defining_Name and record
         --  a reference occurrence.
         procedure Resolve_Ref (N : Name) is
         begin
            if Should_Skip_Name_Ref (N) then
               return;
            end if;

            declare
               Target_DN : Defining_Name := No_Defining_Name;
            begin
               begin
                  Target_DN :=
                    N.P_Referenced_Defining_Name;
               exception
                  when Property_Error =>
                     if N.Kind not in Ada_Op then
                        Fail_Count := Fail_Count + 1;
                     end if;
                     return;
               end;

               if Target_DN.Is_Null then
                  if N.Kind not in Ada_Op then
                     Fail_Count := Fail_Count + 1;
                  end if;
                  return;
               end if;

               if N.Kind in Ada_Op
                 and then Target_DN.P_Basic_Decl.P_Is_Predefined_Operator
               then
                  return;
               end if;

               if Is_Subp_Kind (Target_DN.P_Basic_Decl.Kind) then
                  declare
                     Parent : Ada_Node := N.Parent;
                  begin
                     while not Parent.Is_Null loop
                        if Uncertain_Contexts.Contains (Parent) then
                           Fail_Count := Fail_Count + 1;
                           return;
                        end if;
                        Parent := Parent.Parent;
                     end loop;
                  end;
               end if;

               if Is_Subp_Kind (Target_DN.P_Basic_Decl.Kind)
                 and then Call_Is_Uncertain (N, Target_DN)
               then
                  Fail_Count := Fail_Count + 1;
                  declare
                     SR : constant Source_Location_Range := N.Sloc_Range;
                     Root : Ada_Node := N.As_Ada_Node;
                  begin
                     while not Root.Parent.Is_Null
                       and then Root.Parent.Kind = Ada_Dotted_Name
                     loop
                        Root := Root.Parent;
                     end loop;
                     if not Root.Parent.Is_Null
                       and then Root.Parent.Kind in
                         Ada_Call_Expr | Ada_Bin_Op | Ada_Relation_Op
                         | Ada_Concat_Op | Ada_Un_Op
                     then
                        Root := Root.Parent;
                     end if;
                     Uncertain_Contexts.Include (Root);
                     Ada.Text_IO.Put_Line
                       (Ada.Text_IO.Standard_Error,
                        "warning: " & Rel_Path & ":" &
                        Ada.Strings.Fixed.Trim
                          (Line_Number'Image (SR.Start_Line),
                           Ada.Strings.Both) &
                        ":" &
                        Ada.Strings.Fixed.Trim
                          (Column_Number'Image (SR.Start_Column),
                           Ada.Strings.Both) &
                        ": overload resolution not uniquely established for " &
                        W (N.Text) & "; reference omitted");
                  end;
                  return;
               end if;

               declare
                  Canon_DN   : constant Defining_Name :=
                    Canonicalize_Defining_Name (Target_DN);
                  Entity_Key : constant String := Ensure_Entity (Canon_DN);
               begin
                  if Entity_Key'Length = 0 then
                     return;
                  end if;

                  declare
                     Role : Natural := Role_Read_Access;
                  begin
                     if Is_In_With_Clause (N) then
                        Role := Role_Import;
                     elsif Model.Entities.Element (Entity_Key).Kind in
                       Variable | Field | Parameter_Kind
                     then
                        begin
                           if N.P_Is_Write_Reference
                                (Imprecise_Fallback => False)
                           then
                              Role := Role_Write_Access;
                           end if;
                        exception
                           when Property_Error =>
                              null;
                        end;
                     end if;

                     Record_Occurrence (N, Role, Entity_Key);
                  end;
               end;
            end;
         exception
            when Property_Error =>
               Fail_Count := Fail_Count + 1;
         end Resolve_Ref;

         --  Walk prefix names of a Dotted_Name inside a Defining_Name
         --  (e.g. "Utils" in "package Utils.Strings is") as references.
         procedure Resolve_Defining_Prefix (N : Name) is
         begin
            if N.Is_Null then
               return;
            end if;
            if N.Kind = Ada_Dotted_Name then
               declare
                  DN_Node : constant Dotted_Name := N.As_Dotted_Name;
               begin
                  Resolve_Defining_Prefix (DN_Node.F_Prefix);
                  if not DN_Node.F_Prefix.Is_Null
                    and then DN_Node.F_Prefix.Kind = Ada_Dotted_Name
                  then
                     Resolve_Ref
                       (DN_Node.F_Prefix.As_Dotted_Name.F_Suffix.As_Name);
                  elsif not DN_Node.F_Prefix.Is_Null
                    and then DN_Node.F_Prefix.Kind = Ada_Identifier
                  then
                     Resolve_Ref (DN_Node.F_Prefix);
                  end if;
               end;
            end if;
         end Resolve_Defining_Prefix;

         procedure Visit (Node : Ada_Node'Class) is
         begin
            if Node.Is_Null then
               return;
            end if;

            case Node.Kind is
               when Ada_Defining_Name =>
                  declare
                     DN       : constant Defining_Name :=
                       Node.As_Defining_Name;
                     Canon_DN : constant Defining_Name :=
                       Canonicalize_Defining_Name (DN);
                     Key      : constant String := Ensure_Entity (Canon_DN);
                     Tok      : constant Name := Leaf_Defining_Token (DN);
                     Decl     : Basic_Decl := No_Basic_Decl;
                  begin
                     begin
                        Decl := DN.P_Basic_Decl;
                     exception
                        when Property_Error =>
                           Fail_Count := Fail_Count + 1;
                     end;

                     if Key'Length > 0 and then not Tok.Is_Null then
                        Record_Occurrence (Tok, Role_Definition, Key);

                        --  Merge docs / signature / relationships from this
                        --  part (e.g. body or completion) onto the canonical
                        --  entity when not already present.
                        if not Decl.Is_Null then
                           declare
                              use Entity_Maps;
                              C : constant Cursor := Model.Entities.Find (Key);
                           begin
                              if C /= No_Element then
                                 declare
                                    Ent     : Entity_Info := Element (C);
                                    Changed : Boolean := False;
                                 begin
                                    if Length (Ent.Signature) = 0 then
                                       Ent.Signature :=
                                         Extract_Signature (Decl);
                                       if Length (Ent.Signature) > 0 then
                                          Changed := True;
                                       end if;
                                    end if;
                                    if Length (Ent.Documentation) = 0
                                      and then Should_Attach_Doc (Decl)
                                    then
                                       Ent.Documentation :=
                                         Extract_Leading_Comment (Decl);
                                       if Length (Ent.Documentation) > 0 then
                                          Changed := True;
                                       end if;
                                    end if;
                                    if Changed then
                                       Model.Entities.Replace_Element (C, Ent);
                                    end if;
                                 end;
                              end if;
                           end;

                           Collect_Decl_Relationships (Decl, Key);
                        end if;
                     end if;

                     --  If child unit defining name (e.g. "Utils.Strings"),
                     --  resolve its parent prefix ("Utils") as a reference.
                     if not DN.F_Name.Is_Null
                       and then DN.F_Name.Kind = Ada_Dotted_Name
                     then
                        Resolve_Defining_Prefix (DN.F_Name);
                     end if;
                  end;
                  --  Defining_Name children are already handled above
                  return;

               when Ada_Identifier | Ada_Op =>
                  declare
                     N : constant Name := Node.As_Name;
                  begin
                     Resolve_Ref (N);
                  end;
                  return;

               when Ada_String_Literal =>
                  declare
                     N : constant Name := Node.As_Name;
                  begin
                     if Is_Operator_Ref (N) then
                        Resolve_Ref (N);
                     end if;
                  end;
                  return;

               when Ada_Char_Literal =>
                  --  Resolve user-defined character enumeration literals while
                  --  skipping Standard.Character synthetic literals.
                  declare
                     N : constant Name := Node.As_Name;
                  begin
                     begin
                        declare
                           Target_DN : constant Defining_Name :=
                             N.P_Referenced_Defining_Name
                               (Imprecise_Fallback => False);
                        begin
                           if not Target_DN.Is_Null
                             and then not Is_Standard_Unit (Target_DN.Unit)
                             and then Target_DN.P_Basic_Decl.Kind /=
                               Ada_Synthetic_Char_Enum_Lit
                           then
                              Resolve_Ref (N);
                           end if;
                        end;
                     exception
                        when Property_Error =>
                           Fail_Count := Fail_Count + 1;
                     end;
                  end;
                  return;

               when others =>
                  null;
            end case;

            for I in 1 .. Node.Children_Count loop
               declare
                  Child : constant Ada_Node := Node.Child (I);
               begin
                  if not Child.Is_Null then
                     Visit (Child);
                  end if;
               end;
            end loop;
         end Visit;

      begin
         if not Unit.Root.Is_Null then
            Visit (Unit.Root);
         end if;
      end Walk_Unit;

   begin
      Model.Project_Root := To_Unbounded_String (Norm_Root);

      --  Register all project-local source files for fast membership checks
      for SF of Source_Files loop
         declare
            Full : constant String :=
              SCIP_Ada.Project.Normalize_Path (To_String (SF));
            Rel  : constant String :=
              SCIP_Ada.Project.To_Project_Relative (Norm_Root, Full);
         begin
            if not Project_Set.Contains (Full) then
               Project_Set.Insert (Full, True);
               Model.Source_Files.Append (To_Unbounded_String (Rel));
            end if;
         end;
      end loop;

      --  Sort Source_Files for deterministic output
      declare
         package Sort is new
           SCIP_Ada.LAL.Types.String_Vectors.Generic_Sorting ("<");
      begin
         Sort.Sort (Model.Source_Files);
      end;

      --  Analyze each source file in deterministic order
      for SF of Model.Source_Files loop
         declare
            Full       : constant String :=
              Norm_Root & "/" & To_String (SF);
            Rel        : constant String := To_String (SF);
            Unit       : Analysis_Unit;
            Fail_Count : Natural := 0;
         begin
            Unit := Ctx.Get_From_File (Full);
            if Unit /= No_Analysis_Unit and then Unit.Has_Diagnostics then
               for D of Unit.Diagnostics loop
                  Ada.Text_IO.Put_Line
                    (Ada.Text_IO.Standard_Error,
                     "warning: " & Unit.Format_GNU_Diagnostic (D));
               end loop;
            end if;
            if Unit = No_Analysis_Unit or else Unit.Root.Is_Null then
               Ada.Text_IO.Put_Line
                 (Ada.Text_IO.Standard_Error,
                  "warning: could not analyze " & Rel);
            else
               Analyzed_Files := Analyzed_Files + 1;
               if To_Lower (Unit.Get_Charset) /= "utf-8"
                 and then To_Lower (Unit.Get_Charset) /= "utf8"
               then
                  Model.Text_Encoding := 0;
               end if;
               Walk_Unit (Unit, Rel, Fail_Count);

               if Fail_Count > 0 then
                  Model.Unresolved_References :=
                    Model.Unresolved_References + Fail_Count;
                  Ada.Text_IO.Put_Line
                    (Ada.Text_IO.Standard_Error,
                     "warning: " & Rel & ":" &
                     Natural'Image (Fail_Count) &
                     " unresolved name(s); no guessed targets emitted");
               end if;
               if Verbose then
                  Ada.Text_IO.Put_Line
                    (Ada.Text_IO.Standard_Error,
                     "Analyzed: " & Rel);
               end if;
            end if;
         end;
      end loop;

      for Occ of Model.Occurrences loop
         if Occ.Role = Role_Definition
           and then not Model.Entities.Element
             (To_String (Occ.Entity_Key)).Is_External
         then
            Has_Definition := True;
            exit;
         end if;
      end loop;
      if Analyzed_Files = 0 or else not Has_Definition then
         raise Analysis_Error with
           "no analyzable Ada declarations; refusing an empty index";
      end if;
      return Model;
   end Analyze_Project;

end SCIP_Ada.LAL.Analyzer;
