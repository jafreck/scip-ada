with Ada.Strings.Fixed;

package body SCIP_Ada.LAL.Types is

   function Kind_Value (Kind : SCIP_Symbol_Kind) return Natural is
   begin
      --  Values from SCIP protobuf schema: SymbolInformation.Kind enum
      case Kind is
         when Unspecified    => return 0;
         when Class          => return 7;
         when Constant_Kind  => return 8;
         when Enum           => return 11;
         when EnumMember     => return 12;
         when Field          => return 15;
         when Function_Kind  => return 17;
         when Interface_Kind => return 21;
         when Method         => return 26;
         when Namespace      => return 30;
         when Parameter_Kind => return 37;
         when Struct         => return 49;
         when Type_Kind      => return 54;
         when TypeParameter  => return 58;
         when Variable       => return 61;
      end case;
   end Kind_Value;

   function Kind_To_Segment_Kind (Kind : SCIP_Symbol_Kind) return Segment_Kind
   is
   begin
      case Kind is
         when Namespace =>
            return Namespace_Segment;
         when Class | Struct | Enum | Type_Kind | Interface_Kind =>
            return Type_Segment;
         when Function_Kind | Method =>
            return Method_Segment;
         when TypeParameter =>
            return Type_Parameter_Segment;
         when Parameter_Kind =>
            return Parameter_Segment;
         when Unspecified | Constant_Kind | EnumMember | Field | Variable =>
            return Term_Segment;
      end case;
   end Kind_To_Segment_Kind;

   function Make_Entity_Key
     (Path : String;
      Line : Positive;
      Col  : Positive) return String
   is
      L : constant String :=
        Ada.Strings.Fixed.Trim (Positive'Image (Line), Ada.Strings.Left);
      C : constant String :=
        Ada.Strings.Fixed.Trim (Positive'Image (Col), Ada.Strings.Left);
   begin
      return Path & ":" & L & ":" & C;
   end Make_Entity_Key;

end SCIP_Ada.LAL.Types;
