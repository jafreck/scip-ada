with Ada.Strings.Fixed;

package body SCIP_Ada.SCIP.Symbols is

   use SCIP_Ada.LAL.Types;

   ---------------------------------------------------------------------------
   --  Escape_Space — double-space escape for manager/package/version fields
   ---------------------------------------------------------------------------

   function Escape_Space (Value : String) return String is
      Result : Unbounded_String;
   begin
      for C of Value loop
         if C = ' ' then
            Append (Result, "  ");
         else
            Append (Result, C);
         end if;
      end loop;
      return To_String (Result);
   end Escape_Space;

   ---------------------------------------------------------------------------
   --  Escape_Name — backtick-wrap descriptor names with special characters
   ---------------------------------------------------------------------------

   function Needs_Backtick_Escape (Name : String) return Boolean is
   begin
      if Name'Length = 0 then
         return True;
      end if;
      for C of Name loop
         if not (C in 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_') then
            return True;
         end if;
      end loop;
      return False;
   end Needs_Backtick_Escape;

   function Escape_Name (Name : String) return String is
      Result : Unbounded_String;
   begin
      if not Needs_Backtick_Escape (Name) then
         return Name;
      end if;
      Append (Result, '`');
      for C of Name loop
         if C = '`' then
            Append (Result, "``");
         else
            Append (Result, C);
         end if;
      end loop;
      Append (Result, '`');
      return To_String (Result);
   end Escape_Name;

   ---------------------------------------------------------------------------
   --  Make_Context
   ---------------------------------------------------------------------------

   function Make_Context
     (Manager      : String;
      Package_Name : String;
      Version      : String := ".") return Symbol_Context
   is
   begin
      return
        (Manager      => To_Unbounded_String (Manager),
         Package_Name => To_Unbounded_String (Package_Name),
         Version      => To_Unbounded_String (Version));
   end Make_Context;

   ---------------------------------------------------------------------------
   --  Kind_To_Descriptor_Kind & Segment_To_Descriptor_Kind
   ---------------------------------------------------------------------------

   function Segment_To_Descriptor_Kind
     (Kind : Segment_Kind) return Descriptor_Kind
   is
   begin
      case Kind is
         when Namespace_Segment      => return Namespace;
         when Type_Segment           => return Type_Descriptor;
         when Term_Segment           => return Term;
         when Method_Segment         => return Method;
         when Type_Parameter_Segment => return Type_Parameter;
         when Parameter_Segment      => return Parameter;
      end case;
   end Segment_To_Descriptor_Kind;

   function Kind_To_Descriptor_Kind
     (Kind : SCIP_Symbol_Kind) return Descriptor_Kind
   is
   begin
      return Segment_To_Descriptor_Kind (Kind_To_Segment_Kind (Kind));
   end Kind_To_Descriptor_Kind;

   ---------------------------------------------------------------------------
   --  Format_Descriptor
   ---------------------------------------------------------------------------

   function Format_Descriptor (D : Descriptor) return String is
      N : constant String := Escape_Name (To_String (D.Name));
   begin
      case D.Kind is
         when Namespace =>
            return N & "/";
         when Type_Descriptor =>
            return N & "#";
         when Term =>
            return N & ".";
         when Method =>
            if D.Overload > 0 then
               declare
                  Img : constant String :=
                    Ada.Strings.Fixed.Trim
                      (Natural'Image (D.Overload),
                       Ada.Strings.Left);
               begin
                  return N & "(+" & Img & ").";
               end;
            else
               return N & "().";
            end if;
         when Type_Parameter =>
            return "[" & N & "]";
         when Parameter =>
            return "(" & N & ")";
         when Meta =>
            return N & ":";
         when Macro =>
            return N & "!";
      end case;
   end Format_Descriptor;

   ---------------------------------------------------------------------------
   --  Build_Symbol
   ---------------------------------------------------------------------------

   function Build_Symbol
     (Context     : Symbol_Context;
      Descriptors : Descriptor_Vectors.Vector) return String
   is
      Result : Unbounded_String;
   begin
      Append (Result, Scheme);
      Append (Result, " ");
      Append (Result, Escape_Space (To_String (Context.Manager)));
      Append (Result, " ");
      Append (Result, Escape_Space (To_String (Context.Package_Name)));
      Append (Result, " ");
      Append (Result, Escape_Space (To_String (Context.Version)));
      Append (Result, " ");

      for D of Descriptors loop
         Append (Result, Format_Descriptor (D));
      end loop;

      return To_String (Result);
   end Build_Symbol;

   ---------------------------------------------------------------------------
   --  To_Symbol_String (from typed Scope_Segment chain)
   ---------------------------------------------------------------------------

   function To_Symbol_String
     (Segments : Segment_Vectors.Vector;
      Context  : Symbol_Context) return String
   is
      Chain : Descriptor_Vectors.Vector;
   begin
      for Seg of Segments loop
         Chain.Append
           ((Name     => Seg.Name,
             Kind     => Segment_To_Descriptor_Kind (Seg.Kind),
             Overload => Seg.Overload));
      end loop;
      return Build_Symbol (Context, Chain);
   end To_Symbol_String;

   ---------------------------------------------------------------------------
   --  To_Symbol_String (from dot-separated Qualified_Name + SCIP_Symbol_Kind)
   ---------------------------------------------------------------------------

   function To_Symbol_String
     (Qualified_Name : String;
      Kind           : SCIP_Symbol_Kind;
      Context        : Symbol_Context) return String
   is
      Chain : Descriptor_Vectors.Vector;
      Start : Positive := Qualified_Name'First;
      Dot   : Natural;
   begin
      if Qualified_Name'Length = 0 then
         return Build_Symbol (Context, Chain);
      end if;

      loop
         Dot := Ada.Strings.Fixed.Index
           (Qualified_Name (Start .. Qualified_Name'Last), ".");
         if Dot > 0 then
            if Dot > Start then
               Chain.Append
                 ((Name     =>
                     To_Unbounded_String (Qualified_Name (Start .. Dot - 1)),
                   Kind     => Namespace,
                   Overload => 0));
            end if;
            exit when Dot = Qualified_Name'Last;
            Start := Dot + 1;
         else
            Chain.Append
              ((Name     =>
                  To_Unbounded_String
                    (Qualified_Name (Start .. Qualified_Name'Last)),
                Kind     => Kind_To_Descriptor_Kind (Kind),
                Overload => 0));
            exit;
         end if;
      end loop;

      return Build_Symbol (Context, Chain);
   end To_Symbol_String;

   ---------------------------------------------------------------------------
   --  To_Local_Symbol
   ---------------------------------------------------------------------------

   function To_Local_Symbol (Local_Id : Positive) return String is
   begin
      return "local " &
        Ada.Strings.Fixed.Trim (Positive'Image (Local_Id), Ada.Strings.Left);
   end To_Local_Symbol;

   ---------------------------------------------------------------------------
   --  Make_Symbol
   ---------------------------------------------------------------------------

   function Make_Symbol
     (Package_Name : String;
      Entity_Name  : String;
      Descriptor   : String := "") return String
   is
      pragma Unreferenced (Descriptor);
      Ctx   : constant Symbol_Context := Make_Context (".", Package_Name);
      Chain : Descriptor_Vectors.Vector;
   begin
      Chain.Append
        ((Name     => To_Unbounded_String (Entity_Name),
          Kind     => Namespace,
          Overload => 0));
      return Build_Symbol (Ctx, Chain);
   end Make_Symbol;

end SCIP_Ada.SCIP.Symbols;
